///|
let chain =
  #|{"title":"Atlas","stages":[
  #|  {"id":"press","needs":["proof"]},
  #|  {"id":"copy","needs":[]},
  #|  {"id":"proof","needs":["copy","art"]},
  #|  {"id":"art","needs":[]}
  #|],"events":[
  #|  {"id":"c","stage":"copy","op":"submit","revision":1},
  #|  {"id":"c-ok","stage":"copy","op":"approve","revision":1,"by":"乔"},
  #|  {"id":"a","stage":"art","op":"submit","revision":1},
  #|  {"id":"a-ok","stage":"art","op":"approve","revision":1,"by":"Jo"},
  #|  {"id":"p","stage":"proof","op":"submit","revision":1,"inputs":{"art":1,"copy":1}},
  #|  {"id":"p-ok","stage":"proof","op":"approve","revision":1,"by":"Dee"},
  #|  {"id":"send","stage":"press","op":"submit","revision":1,"inputs":{"proof":1}},
  #|  {"id":"all-ok","stage":"press","op":"approve","revision":1,"by":"Sam"},
  #|  {"id":"crop","stage":"art","op":"submit","revision":2},
  #|  {"id":"crop-ok","stage":"art","op":"approve","revision":2,"by":"Jo"},
  #|  {"id":"crop","stage":"art","op":"submit","revision":2}
  #|]}

///|
test "a change invalidates only dependent work, even out of declaration order" {
  let original = @presscheck.check(chain, through="all-ok")
  assert_true(original.ready && original.events == 8)
  let after = @presscheck.check(chain, through="crop")
  assert_false(after.ready)
  assert_true(
    after.stages.map(s => s.status) == ["stale", "approved", "stale", "pending"],
  )
  assert_true(after.stages[0].invalidated_by == Some("crop"))
  assert_true(after.stages[1].reviewer == Some("乔"))
  assert_true(after.stages[2].waiting_for == ["art"])
  assert_true(after.stages[3].action == Some("review"))
}

///|
test "signing the new artwork cannot approve a proof based on the old art" {
  let after = @presscheck.check(chain)
  assert_false(after.ready)
  assert_true(after.stages[0].waiting_for == ["proof"])
  assert_true(after.stages[2].inputs["art"] == 1)
  assert_true(after.stages[2].action == Some("revise"))
  assert_true(after.stages[3].revision == Some(2))
  assert_true(after.stages[3].status == "approved")
  assert_true(after.events == 10 && after.retries == 1)
  assert_true(after.summary().contains("invalidated by crop"))
  assert_true(after.json().contains("乔"))
}

///|
fn history(entries : String) -> String {
  let header =
    #|{"title":"Test","stages":[{"id":"one","needs":[]},{"id":"two","needs":["one"]}],"events":[
  header + entries + "]}"
}

///|
fn rejects(data : String, contains : String) -> Unit raise {
  let _ = @presscheck.check(data) catch {
    @presscheck.Invalid(message) => {
      assert_true(message.contains(contains[:]), msg=message[:])
      return
    }
    other => raise other
  }
  fail("Expected a rejected history")
}

///|
test "an empty log suggests only the first actionable stage" {
  let result = @presscheck.check(history(""))
  assert_false(result.ready)
  assert_true(result.stages[0].action == Some("submit"))
  assert_true(result.stages[1].status == "blocked")
  assert_true(result.stages[1].action == None)
}

///|
test "returning an approved stage to the editor stops downstream review" {
  let entries =
    #|{"id":"s","stage":"one","op":"submit","revision":1},
    #|{"id":"a","stage":"one","op":"approve","revision":1,"by":"Jo"},
    #|{"id":"p","stage":"two","op":"submit","revision":1,"inputs":{"one":1}},
    #|{"id":"r","stage":"one","op":"request_changes","revision":1,"by":"Jo"}
  let held = @presscheck.check(history(entries))
  assert_true(held.stages[0].status == "changes_requested")
  assert_true(held.stages[1].invalidated_by == Some("r"))
  let late =
    #|,{"id":"late","stage":"two","op":"approve","revision":1,"by":"Al"}
  rejects(history(entries + late), "cannot review")
}

///|
test "reject a late approval even if its reviewer is still authorized" {
  rejects(
    history(
      (
        #|{"id":"a","stage":"one","op":"submit","revision":1},
        #|{"id":"b","stage":"one","op":"submit","revision":2},
        #|{"id":"x","stage":"one","op":"approve","revision":1,"by":"Jo"}
      ),
    ),
    "targets one r1",
  )
}

///|
test "missing, conflicting and unapproved inputs cannot start a proof" {
  let first =
    #|{"id":"s","stage":"one","op":"submit","revision":3},
  let signed = first +
    (
      #|{"id":"a","stage":"one","op":"approve","revision":3,"by":"Jo"},
    )
  let proof =
    #|{"id":"p","stage":"two","op":"submit","revision":1,"inputs":{"one":2}}
  let missing =
    #|{"id":"p","stage":"two","op":"submit","revision":1}
  rejects(history(first + proof), "needs approval")
  rejects(history(signed + proof), "must use one r3")
  rejects(history(signed + missing), "every direct input")
}

///|
test "a retry with changed content cannot rewrite history" {
  rejects(
    history(
      (
        #|{"id":"a","stage":"one","op":"submit","revision":1},
        #|{"id":"a","stage":"one","op":"submit","revision":2}
      ),
    ),
    "Conflicting",
  )
}

///|
test "invalid graphs are rejected before processing events" {
  let graphs = [
    ("[]", "No stages"),
    ("[{\"id\":\"x\",\"needs\":[\"y\"]}]", "unknown stage"),
    (
      "[{\"id\":\"x\",\"needs\":[\"y\"]},{\"id\":\"y\",\"needs\":[\"x\"]}]", "Cycle",
    ),
    ("[{\"id\":\"x\",\"needs\":[]},{\"id\":\"x\",\"needs\":[]}]", "Duplicate"),
    (
      "[{\"id\":\"x\",\"needs\":[]},{\"id\":\"y\",\"needs\":[\"x\",\"x\"]}]", "twice",
    ),
  ]
  for graph in graphs {
    let (stages, message) = graph
    rejects("{\"title\":\"A\",\"stages\":\{stages},\"events\":[]}", message)
  }
}

///|
test "typos and blank reviewer names cannot create approvals" {
  rejects(
    history(
      (
        #|{"id":"a","stage":"one","op":"submit","revision":1,"input":{}}
      ),
    ),
    "Unexpected fields",
  )
  rejects(
    history(
      (
        #|{"id":"a","stage":"one","op":"submit","revision":1},
        #|{"id":"b","stage":"one","op":"approve","revision":1,"by":"   "}
      ),
    ),
    "reviewer",
  )
}

///|
test "a proof must be rebuilt, then approved with the new input versions" {
  let events =
    #|{"id":"s","stage":"one","op":"submit","revision":1},
    #|{"id":"a","stage":"one","op":"approve","revision":1,"by":"Lee"},
    #|{"id":"p","stage":"two","op":"submit","revision":1,"inputs":{"one":1}},
    #|{"id":"q","stage":"two","op":"approve","revision":1,"by":"Ali"},
    #|{"id":"s2","stage":"one","op":"submit","revision":2},
    #|{"id":"a2","stage":"one","op":"approve","revision":2,"by":"Lee"},
    #|{"id":"p2","stage":"two","op":"submit","revision":2,"inputs":{"one":2}},
    #|{"id":"q2","stage":"two","op":"approve","revision":2,"by":"Ali"}
  let data = history(events)
  assert_false(@presscheck.check(data, through="a2").ready)
  let pending = @presscheck.check(data, through="p2").stages[1]
  assert_true(pending.invalidated_by == None && pending.reviewer == None)
  assert_true(pending.action == Some("review"))
  assert_true(@presscheck.check(data).ready)
}

///|
test "an unknown checkpoint must not fall back to the current decision" {
  let _ = @presscheck.check(chain, through="missing") catch {
    @presscheck.Invalid(message) => {
      assert_true(message.contains("Unknown checkpoint"))
      return
    }
    other => raise other
  }
  fail("Expected a missing checkpoint error")
}

///|
test "zero, repeated and decreasing revisions are rejected" {
  let first =
    #|{"id":"start","stage":"one","op":"submit","revision":3},
  for version in [0, 2, 3] {
    let next =
      $|{"id":"next","stage":"one","op":"submit","revision":\{version}}
    rejects(
      history(first + next),
      if version == 0 {
        "positive"
      } else {
        "increase"
      },
    )
  }
}

///|
test "a duplicate JSON field cannot hide another revision" {
  let bad =
    #|{"id":"item","stage":"one","op":"submit","revision":1,"revision":2}
  // Either revision alone is valid. A decoder that picks the first or last
  // field must still fail this test.
  for value in [1, 2] {
    let valid =
      $|{"id":"item","stage":"one","op":"submit","revision":\{value}}
    assert_true(
      @presscheck.check(history(valid)).stages[0].revision == Some(value),
    )
  }
  let _ = @presscheck.check(history(bad)) catch { _ => return }
  fail("Expected duplicate key rejection")
}
