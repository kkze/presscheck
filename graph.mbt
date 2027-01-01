///|
#derive(Eq)
priv enum Status {
  Empty
  Pending
  Approved
  Changes
  Stale
}

///|
priv struct Node {
  needs : Array[String]
  children : Array[String]
  mut revision : Int32
  mut status : Status
  mut reviewer : String?
  mut invalidated_by : String?
  mut inputs : Map[String, Int32]
}

///|
/// Validate the entire graph up front, even stages with no events yet.
fn build_graph(stages : Array[Stage]) -> Map[String, Node] raise HistoryError {
  let graph : Map[String, Node] = Map([])
  let remaining : Map[String, Int32] = Map([])
  let queue : Array[String] = []
  for stage in stages {
    let id = stage.id
    validate_text(id, "stage id")
    if graph.contains(id) {
      raise Invalid("Duplicate stage '\{id}'")
    }
    graph[id] = {
      needs: stage.needs,
      children: [],
      revision: 0,
      status: Empty,
      reviewer: None,
      invalidated_by: None,
      inputs: {},
    }
    remaining[id] = stage.needs.length()
    if stage.needs.is_empty() {
      queue.push(id)
    }
  }
  for stage in stages {
    let seen : Map[String, Bool] = Map([])
    for parent in stage.needs {
      guard graph.get(parent) is Some(upstream) else {
        raise Invalid("\{stage.id} needs unknown stage '\{parent}'")
      }
      if seen.contains(parent) {
        raise Invalid("\{stage.id} lists '\{parent}' twice")
      }
      seen[parent] = true
      upstream.children.push(stage.id)
    }
  }
  let mut i = 0
  while i < queue.length() {
    let id = queue[i]
    i = i + 1
    for child in graph[id].children {
      remaining[child] = remaining[child] - 1
      if remaining[child] == 0 {
        queue.push(child)
      }
    }
  }
  if i != stages.length() {
    raise Invalid("Cycle in stage dependencies")
  }
  graph
}

///|
/// Walk only descendants that have a live submission. An already stale
/// node has already invalidated its descendants. Keep its first cause.
fn invalidate(
  graph : Map[String, Node],
  node : Node,
  event_id : String,
) -> Unit {
  // No child can be current until its parent has been approved.
  if node.status != Approved || node.children.is_empty() {
    return
  }
  let queue = node.children.copy()
  let mut i = 0
  while i < queue.length() {
    let child = graph[queue[i]]
    i = i + 1
    match child.status {
      Empty | Stale => continue
      _ => {
        child.status = Stale
        child.invalidated_by = Some(event_id)
        queue.append(child.children)
      }
    }
  }
}
