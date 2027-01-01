///|
/// A release decision for the project, with evidence focused on one stage.
/// The target's current reviewer may have requested changes since approval.
#derive(@json.ToJson)
pub struct Explanation {
  title : String
  ready : Bool
  target : Decision
  sources : Array[Source]
}

///|
/// A submission used by the target. The event IDs identify the original
/// submission and sign-off, even if a newer revision is now approved.
#derive(@json.ToJson)
pub struct Source {
  stage : String
  revision : Int32
  submitted_at : String
  inputs : Map[String, Int32]
  approved_at : String?
  approved_by : String?
  current_revision : Int32
  current_status : String
}

///|
/// Follow the versions captured at submission, not today's upstream inputs.
/// Each stage is listed once, starting with the requested stage.
pub fn explain(
  text : String,
  stage : String,
  through? : String,
) -> Explanation raise {
  let history = parse_history(text)
  let report = replay(history, through, None)
  let positions : Map[String, Int32] = Map([])
  for i, item in report.stages {
    positions[item.stage] = i
  }
  guard positions.get(stage) is Some(position) else {
    raise Invalid("Unknown stage '\{stage}'")
  }
  let target = report.stages[position]
  let sources : Array[Source] = []
  let result : Explanation = {
    title: report.title,
    ready: report.ready,
    target,
    sources,
  }
  guard target.revision is Some(revision) else { return result }

  // Replay established that every input was approved before its consumer.
  // A backward pass can therefore discover needed versions as it goes.
  // Exact retries have identical payloads and cannot change these entries.
  let wanted : Map[String, Int32] = Map([])
  let submissions : Map[String, Event] = Map([])
  let approvals : Map[String, Event] = Map([])
  wanted[stage] = revision
  let prefix = report.events + report.retries
  for i in 0..<prefix {
    let event = history.events[prefix - 1 - i]
    if wanted.get(event.stage) != Some(event.revision) {
      continue
    }
    if event.op == "submit" {
      submissions[event.stage] = event
      if event.inputs is Some(inputs) {
        for parent, rev in inputs {
          wanted[parent] = rev
        }
      }
    } else if event.op == "approve" {
      approvals[event.stage] = event
    }
  }

  // Use the declared dependency order so reordering JSON keys has no effect.
  let queue = [stage]
  let mut index = 0
  while index < queue.length() {
    let id = queue[index]
    index += 1
    guard submissions.get(id) is Some(submission) else { continue }
    submissions.remove(id)
    let approval = approvals.get(id)
    let pos = positions[id]
    let now = report.stages[pos]
    let inputs : Map[String, Int32] = Map([])
    for parent in history.stages[pos].needs {
      inputs[parent] = wanted[parent]
      queue.push(parent)
    }
    sources.push({
      stage: id,
      revision: submission.revision,
      submitted_at: submission.id,
      inputs,
      approved_at: approval.map(e => e.id),
      approved_by: if approval is Some(e) {
        e.by
      } else {
        None
      },
      current_revision: now.revision.unwrap(),
      current_status: now.status,
    })
  }
  result
}

///|
/// Serialize the focused decision and its input history.
pub fn Explanation::json(self : Explanation) -> String {
  @json.to_json(self).stringify(indent=2)
}

///|
/// Show both the original sign-off and the current state of each input.
pub fn Explanation::summary(self : Explanation) -> String {
  let lines = [heading(self.title, self.ready), decision_line(self.target)]
  if self.sources.is_empty() {
    lines.push("No revision submitted yet.")
  } else {
    lines.push("Versions used")
    for source in self.sources {
      let details = [
        "\{source.stage} r\{source.revision}",
        "submitted \{source.submitted_at}",
      ]
      if !source.inputs.is_empty() {
        let versions : Array[String] = []
        for id, revision in source.inputs {
          versions.push("\{id} r\{revision}")
        }
        details.push("used " + versions.join(", "))
      }
      if source.approved_by is Some(name) && source.approved_at is Some(id) {
        details.push("approved by \{name} (\{id})")
      }
      if source.revision != source.current_revision ||
        source.current_status != "approved" {
        details.push("now r\{source.current_revision} \{source.current_status}")
      }
      lines.push("  " + details.join("  · "))
    }
  }
  lines.join("\n")
}
