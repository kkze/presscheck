///|
fn apply_event(
  graph : Map[String, Node],
  event : Event,
) -> Unit raise HistoryError {
  let { id, stage, revision, .. } = event
  validate_text(id, "event id")
  guard graph.get(stage) is Some(node) else {
    raise Invalid("\{id} refers to unknown stage '\{stage}'")
  }
  guard revision > 0 else { raise Invalid("\{id} needs a positive revision") }
  match event.op {
    "submit" => {
      if event.by is Some(_) {
        raise Invalid("\{id} cannot include a reviewer on submission")
      }
      if revision <= node.revision {
        raise Invalid("\{id} must increase \{stage} beyond r\{node.revision}")
      }
      let inputs = event.inputs.unwrap_or({})
      if inputs.length() != node.needs.length() {
        raise Invalid(
          "\{id} must name every direct input of \{stage} exactly once",
        )
      }
      for parent in node.needs {
        let dependency = graph[parent]
        if dependency.status != Approved {
          raise Invalid("\{id} needs approval for \{parent} first")
        }
        if inputs.get(parent) != Some(dependency.revision) {
          raise Invalid("\{id} must use \{parent} r\{dependency.revision}")
        }
      }
      invalidate(graph, node, id)
      node.revision = revision
      node.inputs = inputs
      node.status = Pending
      node.reviewer = None
      node.invalidated_by = None
    }
    "approve" | "request_changes" => {
      guard event.by is Some(reviewer) else {
        raise Invalid("\{id} requires a reviewer")
      }
      validate_text(reviewer, "\{id} reviewer")
      if event.inputs is Some(_) {
        raise Invalid("\{id} cannot change inputs")
      }
      if revision != node.revision {
        raise Invalid(
          "\{id} targets \{stage} r\{revision}, current r\{node.revision}",
        )
      }
      let revoke = event.op == "request_changes"
      if node.status != Pending && !(revoke && node.status == Approved) {
        raise Invalid(
          "\{id} cannot review \{stage} r\{revision} in its current state",
        )
      }
      node.reviewer = Some(reviewer)
      if revoke {
        invalidate(graph, node, id)
        node.status = Changes
      } else {
        node.status = Approved
      }
    }
    _ => raise Invalid("\{id} has an unknown operation")
  }
}

///|
/// Replay events in input order up to and including an optional event id.
/// Exact retries are harmless. An id reused for a different event is an error.
pub fn check(text : String, through? : String) -> Report raise {
  replay(parse_history(text), through, None)
}

///|
fn replay(
  history : History,
  through : String?,
  timeline : Array[(Event, Report)]?,
) -> Report raise HistoryError {
  let graph = build_graph(history.stages)
  let seen : Map[String, Event] = Map([])
  let mut retries = 0
  for event in history.events {
    match seen.get(event.id) {
      Some(previous) => {
        if previous != event {
          raise Invalid("Conflicting events named '\{event.id}'")
        }
        retries = retries + 1
      }
      None => {
        apply_event(graph, event)
        seen[event.id] = event
        if timeline is Some(log) {
          if seen.length() > 250 ||
            history.stages.length() > 5000 / seen.length() {
            raise Invalid("HTML limit reached. Use a shorter prefix or --json.")
          }
          log.push((event, snapshot(history, graph, seen.length(), retries)))
        }
      }
    }
    if Some(event.id) == through {
      break
    }
  }
  if through is Some(id) && !seen.contains(id) {
    raise Invalid("Unknown checkpoint '\{id}'")
  }
  snapshot(history, graph, seen.length(), retries)
}

///|
fn snapshot(
  history : History,
  graph : Map[String, Node],
  events : Int32,
  retries : Int32,
) -> Report {
  let stages = history.stages.map(stage => describe_stage(graph, stage.id))
  {
    title: history.title,
    ready: graph.values().all(node => node.status == Approved),
    events,
    retries,
    stages,
  }
}
