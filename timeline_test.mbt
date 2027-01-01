///|
test "export keeps past snapshots and skips duplicate deliveries" {
  let (report, html) = @presscheck.timeline(chain)
  let plain = @presscheck.check(chain)
  assert_true(report.json() == plain.json())
  assert_true(html.contains("Ready for press"))
  assert_true(html.contains("Superseded by crop"))
  assert_true(html.contains("aria-controls=\"s9\" checked"))
  assert_false(html.contains("aria-controls=\"s10\""))
  assert_true(html.contains("Based on art r1, copy r1"))
}

///|
test "review names and ids are plain text in the export" {
  let data =
    #|{"title":"Paper & Ink","stages":[{"id":"<draft>","needs":[]}],"events":[
    #|{"id":"<start>","op":"submit","stage":"<draft>","revision":1},
    #|{"id":"sign","op":"approve","stage":"<draft>","revision":1,"by":"R&D <team>"}
    #|]}
  let (_, html) = @presscheck.timeline(data)
  assert_true(html.contains("Paper &amp; Ink"))
  assert_true(html.contains("&lt;draft&gt;"))
  assert_true(html.contains("&lt;start&gt;"))
  assert_true(html.contains("R&amp;D &lt;team&gt;"))
  assert_false(html.contains("<team>"))
  assert_false(html.contains("<script"))
}

///|
test "a checkpoint exports only the selected prefix" {
  let (report, html) = @presscheck.timeline(chain, through="all-ok")
  assert_true(report.ready && report.retries == 0)
  assert_false(html.contains("crop"))
  let (empty, page) = @presscheck.timeline(history(""))
  assert_false(empty.ready)
  assert_true(page.contains("No submissions yet"))
  assert_false(page.contains("type=\"radio\""))
}

///|
test "large logs keep the linear summary available" {
  let events = Array::makei(251, i => {
    let revision = i + 1
    "{\"id\":\"r\{revision}\",\"stage\":\"one\",\"op\":\"submit\",\"revision\":\{revision}}"
  })
  let data = history(events.join(","))
  assert_true(@presscheck.check(data).events == 251)
  let _ = @presscheck.timeline(data) catch {
    @presscheck.Invalid(message) => {
      assert_true(message.contains("HTML limit"))
      return
    }
    other => raise other
  }
  fail("Expected bounded HTML export")
}
