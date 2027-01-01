# Changes

## 0.2.0

An editor can now ask which inputs a particular order used. Run `presscheck --explain print --through proof-3-ok examples/field-notes.json` to see the old signatures alongside the current revisions. Use `--json` to attach structured evidence to a handoff. [Design and example](https://github.com/kkze/presscheck/issues/3)

The [Linux build](https://github.com/kkze/presscheck/pull/2) checks the package, runs the tests and builds the native executable. It exercises all three exit codes against the bundled book history.

## [0.1.0](https://github.com/kkze/presscheck/releases/tag/v0.1.0)

The initial release validates and replays approval histories, keeps sign-offs tied to the revisions they cover and produces plain text, JSON and standalone HTML reports.
