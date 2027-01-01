///|
/// One current decision per stage in the project author's original order.
#derive(@json.ToJson)
pub struct Report {
  title : String
  ready : Bool
  events : Int32
  retries : Int32
  stages : Array[Decision]
}

///|
/// An action is present only if work can start now. A stale stage keeps
/// its reviewer's name for the audit trail, with the first invalidating event.
#derive(@json.ToJson)
pub struct Decision {
  stage : String
  revision : Int32?
  status : String
  reviewer : String?
  invalidated_by : String?
  inputs : Map[String, Int32]
  waiting_for : Array[String]
  action : String?
}

///|
fn describe_stage(graph : Map[String, Node], stage : String) -> Decision {
  let node = graph[stage]
  let waiting_for = node.needs.filter(id => graph[id].status != Approved)
  let status = match node.status {
    Empty => if waiting_for.is_empty() { "not_started" } else { "blocked" }
    Pending => "pending"
    Approved => "approved"
    Changes => "changes_requested"
    Stale => "stale"
  }
  let action = if !waiting_for.is_empty() {
    None
  } else {
    match node.status {
      Empty => Some("submit")
      Pending => Some("review")
      Changes | Stale => Some("revise")
      Approved => None
    }
  }
  {
    stage,
    revision: if node.revision == 0 {
      None
    } else {
      Some(node.revision)
    },
    status,
    reviewer: node.reviewer,
    invalidated_by: node.invalidated_by,
    inputs: node.inputs,
    waiting_for,
    action,
  }
}

///|
/// Serialize as a single JSON document for use by a build or publishing job.
pub fn Report::json(self : Report) -> String {
  @json.to_json(self).stringify(indent=2)
}

///|
fn heading(title : String, ready : Bool) -> String {
  let result = if ready { "READY" } else { "HOLD" }
  "\{title}  [\{result}]"
}

///|
fn decision_line(item : Decision) -> String {
  let rev = if item.revision is Some(n) { " r\{n}" } else { "" }
  let details : Array[String] = []
  if item.invalidated_by is Some(id) {
    details.push("invalidated by \{id}")
  }
  if !item.waiting_for.is_empty() {
    details.push("waiting for " + item.waiting_for.join(", "))
  }
  if item.action is Some(action) {
    details.push("next: \{action}")
  }
  if item.reviewer is Some(person) && item.status != "stale" {
    details.push("reviewed by \{person}")
  }
  let line = "\{item.stage}\{rev}  \{item.status}"
  if details.is_empty() {
    line
  } else {
    line + "  · " + details.join("  · ")
  }
}

///|
/// Plain text keeps the next task on the same line as the decision.
pub fn Report::summary(self : Report) -> String {
  let out = [heading(self.title, self.ready)]
  for item in self.stages {
    out.push(decision_line(item))
  }
  out.join("\n")
}
