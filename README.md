# Presscheck

封面改稿以后，排版师还可以沿用昨天签过字的校样吗？Presscheck 读取一份本地 JSON 审批记录，列出仍然有效的签字、失效原因和当前可以做的事。每个环节只依赖自己实际使用的稿件版本。

[下载离线演示](https://github.com/kkze/presscheck/releases/latest/download/Presscheck.html) · [English guide](#english) · [完整示例](examples/field-notes.json) · [更新记录](CHANGELOG.md) · [Linux 构建记录](https://github.com/kkze/presscheck/actions/workflows/native.yml) · [MIT 许可](LICENSE)

## 回放一次改稿

在项目根目录用 MoonBit 1.0.0-rc3 或兼容工具链构建。只有命令行程序需要原生文件读写，依赖全部来自 MoonBit 标准库。

```sh
moon check --target native
moon test --target native
moon build --target native --release
tool=./_build/native/release/build/cmd/presscheck/presscheck.exe
file=examples/field-notes.json
"$tool" --through ready "$file"
"$tool" --through spine-edit "$file"
"$tool" --through cover-3-ok "$file"
"$tool" "$file"
"$tool" --html "$file" > field-notes.html
```

|节点|可否付印|所需操作|
|---|---|---|
|`ready`|可以|正文、封面、校样、付印单都在用第 2 版。|
|`spine-edit`|暂停|封面改了书脊，等待审核。正文的签字保留，旧校样和付印单失效。|
|`cover-3-ok`|暂停|封面已签，仍要用第 2 版正文和第 3 版封面重新出样。|
|完整记录|可以|第 3 版校样和付印单已经依次通过。重复到达的改稿记录只算一次。|

退出码 0 表示可以放行，1 表示审批仍未完成，2 表示输入、历史记录或参数有误。两次审批暂停时退出 1 是预期结果。将文件路径改为 `-` 可从标准输入读取。加 `--json` 可给流水线消费。

打开 `field-notes.html`，依次选事件 8、9、10 和 14，观察每个环节的状态。页面支持键盘方向键，无需网络或脚本。HTML 会包含每一步的书名、审核人和版本，请只交给有权阅读这些记录的人。导出上限为 250 个不同事件，且事件数与环节数的乘积不超过 5,000。较大的历史记录可以改用纯文本或 JSON 输出。

## 追溯一张付印单

新版校样已经签字，上一张付印单当初用的又是哪一版？沿当前的校样往前查会看见第 3 版封面。旧单实际引用的是第 2 版校样，仍要查它提交时用的输入。

```sh
"$tool" --explain print --through proof-3-ok "$file"
"$tool" --explain print --json "$file"
```

第一条命令会暂停付印，退出码为 1。结果从所查环节开始，按直接依赖的声明顺序逐层列出。多条路径共用的稿件只列一次。

|环节|旧单所用版本|当时签字事件|查询时最新状态|
|---|---|---|---|
|付印单|2|`ready`|第 2 版已失效，需重新提交|
|校样|2|`proof-ok`|第 3 版已签字|
|正文|2|`copy-ok`|第 2 版的签字仍有效|
|封面|2|`cover-ok`|第 3 版已签字|

第二条命令回放完整记录。新付印单使用第 3 版校样，沿用第 2 版正文，退出码为 0。`--explain` 只改变展示范围，放行仍要求整份记录通过。还没提交的环节没有来源记录，未知环节返回 2。追溯可以配合 `--json` 使用，与 `--html` 互斥。

## 记录规则

- 每份文件包含一个书名 `title`、一张 `stages` 环节表和按发生顺序排列的 `events`。环节的 `id` 必须唯一，`needs` 列出直接前置环节。可以乱序声明，但不能成环、重复或指向不存在的环节。
- 事件包含唯一的 `id`、环节 `stage`、操作 `op`、正整数版本号 `revision`。同一 ID、内容相同的重试只计一次。相同 ID 的冲突内容会报错。
- `submit` 提交比旧稿版本更高的新稿。`inputs` 按名称列出每个直接前置环节的已通过版本，例如 `{"copy":2,"cover":3}`。无前置时可以省略。这样能挡住用错稿件的迟到提交。
- `approve` 由 `by` 指定审核人，只能审核当前待审版。`request_changes` 也要求审核人，可退回待审稿或撤回已签字的版本。退回后必须提交新版本。
- 上游改版或撤回时，沿依赖关系把受影响的旧稿标为 `stale`，保留首次触发失效的事件 ID。只给当前可执行的环节列出 `action`。全部环节都获批才可放行。

本工具只核对传入记录的内部一致性。它无法验证审核人的身份或稿件的实际内容，也不发送邮件、不修改文件、不连接云端。示例人名和书稿均为虚构。

## 来源与许可

本项目以 MoonBit 实现，按 [MIT 许可证](LICENSE)发布。依赖图、事件回放、报告生成与测试均为本项目编写。解析、文件读写和命令行参数处理使用 [MoonBit 标准库](https://github.com/moonbitlang/core)。示例使用虚构的书稿和审批记录。

## English

Presscheck checks whether the **current** revisions are cleared for release. The example lets you follow one cover edit through a print workflow. The unchanged manuscript keeps its approval. A proof built from the old cover remains stale even after the new cover is approved.

Build with the commands above. Pass a JSON file or `-` for stdin. Use `--through EVENT` for a historical checkpoint, or `--json` for a machine-readable report. Exit codes are 0 for ready, 1 for hold and 2 for invalid input or usage. Only the prefix through the first matching event is replayed. The entire file must still match the input schema.

Use `--html` to save a self-contained, script-free review. Select events 8, 9, 10 and 14 in the sample. The page includes the reviewer names. Share it only with the intended readers. HTML export supports up to 250 distinct events and 5,000 stage snapshots. The other output formats do not take snapshots.

Use [the sample history](examples/field-notes.json) as a template. Each stage declares its immediate dependencies. A submission must advance its stage's revision and name the exact approved revision of every input. Approvals and requests for changes must name a reviewer. Repeated delivery of the same event is harmless. An ID collision, a stale approval or a missing dependency stops the run.

The library exposes `check(text, through?)`, returning a report with per-stage state and next actions. It validates supplied records locally. Identity verification, file contents and sending notifications remain the responsibility of the surrounding workflow.

Use `--explain print --through proof-3-ok` to trace the order back to the actual proof and cover used. The order still points to proof r2, even though proof r3 is now approved. In MoonBit, `explain(text, stage, through?)` returns the current target and the original submissions, sign-offs and inputs in breadth-first order. Only the requested chain is shown. The release decision and exit code still apply to the whole project. Use `--json` for the same evidence in a machine-readable form.
