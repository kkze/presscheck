///|
// Two outputs share an illustration. One is rebuilt and signed before
// the final order is replaced. Delivery retries straddle the checkpoint.
let spreads =
  #|{"title":"Spreads","stages":[
  #|  {"id":"order","needs":["left","right"]},
  #|  {"id":"right","needs":["map"]},
  #|  {"id":"map","needs":[]},
  #|  {"id":"left","needs":["map"]},
  #|  {"id":"index","needs":[]}
  #|],"events":[
  #|  {"id":"map-1","stage":"map","op":"submit","revision":1},
  #|  {"id":"signed","stage":"map","op":"approve","revision":1,"by":"梅"},
  #|  {"id":"l","stage":"left","op":"submit","revision":1,"inputs":{"map":1}},
  #|  {"id":"l-ok","stage":"left","op":"approve","revision":1,"by":"Al"},
  #|  {"id":"r","stage":"right","op":"submit","revision":4,"inputs":{"map":1}},
  #|  {"id":"r-ok","stage":"right","op":"approve","revision":4,"by":"Jo"},
  #|  {"id":"r-ok","stage":"right","op":"approve","revision":4,"by":"Jo"},
  #|  {"id":"send","stage":"order","op":"submit","revision":6,"inputs":{"right":4,"left":1}},
  #|  {"id":"go","stage":"order","op":"approve","revision":6,"by":"Sam"},
  #|  {"id":"edit","stage":"map","op":"submit","revision":2},
  #|  {"id":"new","stage":"map","op":"approve","revision":2,"by":"Pat"},
  #|  {"id":"update","stage":"left","op":"submit","revision":3,"inputs":{"map":2}},
  #|  {"id":"l-again","stage":"left","op":"approve","revision":3,"by":"Deb"},
  #|  {"id":"send","stage":"order","op":"submit","revision":6,"inputs":{"right":4,"left":1}}
  #|]}

///|
test "an older order traces the original version through replaced and shared inputs" {
  let result = @presscheck.explain(spreads, "order")
  assert_false(result.ready)
  assert_true(result.target.invalidated_by == Some("edit"))
  assert_true(
    result.sources.map(row => row.stage) == ["order", "left", "right", "map"],
  )
  let left = result.sources[1]
  assert_true(left.revision == 1 && left.current_revision == 3)
  assert_true(left.inputs["map"] == 1 && left.approved_by == Some("Al"))
  let map = result.sources[3]
  assert_true(map.submitted_at == "map-1" && map.current_revision == 2)
  assert_true(
    map.approved_at == Some("signed") && map.approved_by == Some("梅"),
  )
  assert_true(result.summary().contains("used left r1, right r4"))
  assert_true(result.json().contains("signed"))
}

///|
test "a checkpoint after a retry cannot see a later approval" {
  let before = @presscheck.explain(spreads, "order", through="send")
  assert_true(before.target.status == "pending")
  assert_true(before.sources[0].approved_at == None)
  assert_true(before.sources[3].current_revision == 1)
  let after = @presscheck.explain(spreads, "order", through="go")
  assert_true(after.sources[0].approved_at == Some("go"))
  // The unrelated index has not been submitted, so the book is on hold.
  assert_true(after.target.status == "approved" && !after.ready)
}

///|
test "an approved replacement follows its own inputs" {
  let result = @presscheck.explain(spreads, "left")
  assert_true(result.sources.map(row => row.revision) == [3, 2])
  assert_true(result.sources[1].approved_by == Some("Pat"))
}

///|
test "a change request leaves the earlier signature in the evidence" {
  let entries =
    #|{"id":"s","stage":"one","op":"submit","revision":1},
    #|{"id":"a","stage":"one","op":"approve","revision":1,"by":"Jo"},
    #|{"id":"r","stage":"one","op":"request_changes","revision":1,"by":"Al"}
  let result = @presscheck.explain(history(entries), "one")
  assert_true(result.target.reviewer == Some("Al"))
  assert_true(result.sources[0].approved_by == Some("Jo"))
  assert_true(result.sources[0].current_status == "changes_requested")
  assert_true(result.summary().contains("now r1 changes_requested"))
}

///|
test "an unsubmitted stage is distinct from an unknown stage" {
  let result = @presscheck.explain(history(""), "two")
  assert_true(result.sources.is_empty() && result.target.status == "blocked")
  assert_true(result.summary().contains("No revision submitted"))
  let _ = @presscheck.explain(spreads, "missing") catch {
    @presscheck.Invalid(message) => {
      assert_true(message.contains("Unknown stage"))
      return
    }
    err => raise err
  }
  fail("Expected an invalid stage")
}

///|
test "the full history and a focused explanation agree on release" {
  let result = @presscheck.explain(chain, "press", through="all-ok")
  assert_true(result.ready && result.target.status == "approved")
  assert_true(result.sources[0].approved_by == Some("Sam"))
  assert_true(result.sources[2].approved_by == Some("乔"))
}
