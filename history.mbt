///|
#derive(@json.FromJson, @json.ToJson)
priv struct History {
  title : String
  stages : Array[Stage]
  events : Array[Event]
}

///|
#derive(@json.FromJson, @json.ToJson)
priv struct Stage {
  id : String
  needs : Array[String]
}

///|
#derive(@json.FromJson, @json.ToJson, Eq)
priv struct Event {
  id : String
  stage : String
  op : String
  revision : Int32
  inputs : Map[String, Int32]?
  by : String?
}

///|
/// An invalid history never produces a partial release decision.
pub(all) suberror HistoryError {
  Invalid(String)
}

///|
fn validate_text(value : String, field : String) -> Unit raise HistoryError {
  if value.trim().is_empty() || value.iter().any(c => c < ' ' || c == '\u007f') {
    raise Invalid("\{field} must be nonblank text without control characters")
  }
}

///|
fn parse_history(text : String) -> History raise {
  let raw = @json.parse(text[:], reject_duplicate_keys=true)
  let history : History = @json.from_json(raw)
  // A typo in a dependency or reviewer field must not disappear silently.
  guard raw == @json.to_json(history) else {
    raise Invalid("Unexpected fields or nulls. Omit absent optional fields.")
  }
  validate_text(history.title, "title")
  guard !history.stages.is_empty() else { raise Invalid("No stages defined") }
  history
}
