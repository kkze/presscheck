///|
/// Build a script-free report. The radio buttons select snapshots produced
/// by the same replay as the CLI. No policy logic runs in the browser.
pub fn timeline(text : String, through? : String) -> (Report, String) raise {
  let log : Array[(Event, Report)] = []
  let report = replay(parse_history(text), through, Some(log))
  let title = html_text(report.title)
  let out = StringBuilder()
  out.write_string(
    (
      $|<!doctype html>
      $|<html lang="en"><head><meta charset="utf-8">
      $|<meta name="viewport" content="width=device-width,initial-scale=1">
      $|<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'">
      $|<title>\{title} — Editorial history</title>
      $|<style>\{style}</style></head><body>
      $|<header><span>PRESSCHECK</span><span>Editorial history</span></header>
      $|<h1>\{title}</h1>
      $|<p class="count">Events recorded &nbsp; \{report.events} &nbsp; / &nbsp; Duplicates ignored &nbsp; \{report.retries}</p>
    ),
  )
  if log.is_empty() {
    out.write_string(sheet(report, "No submissions yet"))
  } else {
    out.write_string(
      "<main style=\"--rows:\{log.length()}\"><h2>Review an event</h2>",
    )
    for step in 0..<log.length() {
      let i = log.length() - 1 - step
      let (event, state) = log[i]
      let mark = if step == 0 { " checked" } else { "" }
      let action = match event.op {
        "submit" => "submitted"
        "approve" => "approved"
        _ => "changes requested"
      }
      let name = "\{html_text(event.stage)} r\{event.revision}"
      let label = "\{name} · \{action}"
      out.write_string(
        (
          $|<input id="e\{i}" type="radio" name="checkpoint" aria-controls="s\{i}"\{mark}>
          $|<label for="e\{i}"><span>\{i + 1}</span><b>\{name}</b> <small>\{action}</small></label>
          $|<article id="s\{i}" aria-labelledby="heading\{i}">
          $|<h3 id="heading\{i}">Event \{i + 1} &nbsp; / &nbsp; \{html_text(event.id)}</h3>
          $|\{sheet(state, label)}</article>
        ),
      )
    }
    out.write_string("</main>")
  }
  out.write_string("</body></html>")
  (report, out.to_string())
}

///|
/// Only generated numeric indices and fixed tokens go in attributes.
/// Book titles, ids and names are escaped at their text insertion sites.
fn html_text(s : String) -> String {
  s
  .replace_all(old="&", new="&amp;")
  .replace_all(old="<", new="&lt;")
  .replace_all(old=">", new="&gt;")
}

///|
fn sheet(report : Report, label : String) -> String {
  let (class_name, verdict) = if report.ready {
    ("ready", "Ready for press")
  } else {
    ("hold", "On hold")
  }
  let out = StringBuilder()
  out.write_string(
    (
      $|<div class="summary \{class_name}"><strong>\{verdict}</strong><p>\{label}</p></div>
      $|<ol>
    ),
  )
  for item in report.stages {
    let rev = if item.revision is Some(n) { "r\{n}" } else { "—" }
    let name = html_text(item.stage)
    let status = item.status.replace_all(old="_", new=" ")
    let notes : Array[String] = []
    if item.invalidated_by is Some(id) {
      notes.push("Superseded by " + html_text(id))
    } else if item.reviewer is Some(person) {
      notes.push("Reviewed by " + html_text(person))
    }
    if !item.inputs.is_empty() {
      let used : Array[String] = []
      for stage, v in item.inputs {
        used.push("\{html_text(stage)} r\{v}")
      }
      notes.push("Based on " + used.join(", "))
    }
    if !item.waiting_for.is_empty() {
      notes.push("Waiting for " + html_text(item.waiting_for.join(", ")))
    }
    if item.action is Some(action) {
      let next = match action {
        "review" => "Review this version"
        "submit" => "Submit the first version"
        _ => "Submit a new revision"
      }
      notes.push("<b>" + next + "</b>")
    }
    let note = notes.join("<br>")
    out.write_string(
      (
        $|<li><div class="stage">\{name} <small>\{rev}</small></div>
        $|<div class="decision \{item.status}">\{status}</div><div class="detail">\{note}</div></li>
      ),
    )
  }
  out.write_string("</ol>")
  out.to_string()
}
