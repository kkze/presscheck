///|
fn command() -> @argparse.Command {
  @argparse.Command(
    "presscheck",
    about="Check whether all current revisions have editorial approval.",
    flags=[
      @argparse.FlagArg(
        "json",
        long="json",
        about="Print a machine-readable report",
        conflicts_with=["html"],
      ),
      @argparse.FlagArg(
        "html",
        long="html",
        about="Print a standalone, interactive approval history",
        conflicts_with=["json", "explain"],
      ),
    ],
    options=[
      @argparse.OptionArg(
        "through",
        long="through",
        about="Stop after the first occurrence of this event ID",
      ),
      @argparse.OptionArg(
        "explain",
        long="explain",
        about="Trace one stage's submitted versions and original approvals",
        conflicts_with=["html"],
      ),
    ],
    positionals=[
      @argparse.PositionArg(
        "history",
        about="Path to a JSON history, or - for stdin",
        num_args=@argparse.ValueRange::single(),
      ),
    ],
  )
}

///|
async fn run(args : ArrayView[String]) -> Int32 {
  let matches = match command().parse_outcome(argv=args) {
    Parsed(matches) => matches
    Help(text) | Version(text) => {
      @stdio.stdout.text.write(text)
      return 0
    }
    Failed(err) => {
      @stdio.stderr.text.write("presscheck: \{err}\n")
      return 2
    }
  }
  let path = matches.values["history"][0]
  let through = matches.values.get("through").map(args => args[0])
  let text = if path == "-" {
    @stdio.stdin.text.read_all()
  } else {
    @fs.read_text(path)
  }
  let json = matches.flags.get("json") == Some(true)
  let (ready, output) = if matches.flags.get("html") == Some(true) {
    let (report, html) = @press.timeline(text, through?)
    (report.ready, html)
  } else if matches.values.get("explain") is Some(values) {
    let trace = @press.explain(text, values[0], through?)
    (trace.ready, if json { trace.json() } else { trace.summary() })
  } else {
    let report = @press.check(text, through?)
    (report.ready, if json { report.json() } else { report.summary() })
  }
  @stdio.stdout.text.write(output + "\n")
  if ready {
    0
  } else {
    1
  }
}

///|
async fn main {
  let code = run(@env.args()[1:]) catch {
    @press.Invalid(message) => {
      @stdio.stderr.text.write("presscheck: \{message}\n")
      2
    }
    err => {
      @stdio.stderr.text.write("presscheck: \{err}\n")
      2
    }
  }
  if code != 0 {
    @env.exit(code)
  }
}
