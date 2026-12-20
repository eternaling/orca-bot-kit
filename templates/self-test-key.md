# 自测判据（答题者不要看这个文件）

> **这是判分的答案，不是学习材料。** 要自测就只读 `docs/QUIZ.md` 的题目区，
> 答完再回来对。提前看了就失去了自测的意义。
>
> 判分以第二部分的同步标准为准。依据和结论都要核对，其他子问仍须作答。
> （例：第 22 题列全八种 type 即可作为依据，无需抄录 `--type <type>` 后的默认规则）。

---

# 第一部分：`docs/QUIZ.md` 那 24 题的答案

1. **不能简单说「没有」。** CLI 原话 `Not every worker has a terminal` = 没有**可交互的终端窗格**；结构化承载**常见**带 `structworker_…` 终端资源标识（但不是通则，别拿这个字段存在当证据）。说「没有终端」与字段矛盾。 <!-- topic:terminal -->
   ⚠️ 常见错答：「不是每个都有终端，有些没有」——这句话本身对，但没区分「资源标识」和「可交互窗格」。

2. **不会。** `A Run is a namespace and home inbox. It never schedules or places workers.` <!-- topic:run -->
   ⚠️ 常见错答：把 Run 说成「一次协调上下文，里面挂着几个 Task 并负责调度」。

3. **不是。** Planned / In progress / Waiting / Needs you 是并列的开着状态，Waiting 和 Needs you 不互相派生，不需要按顺序走。 <!-- topic:item -->

4. **不意味着。** `--on` 选的是 worker 所在的 Orca server；Run 和发起命令仍在当前 Orca server。它不保证 worker 能读到另一台机器上的目录。 <!-- topic:access -->

5. **区分机器与工作区。** `--retry-of` 配原 `--task`。同机未给 `--worktree` 和 `--terminal` 时复用原工作区，丢失或未记录则失败。原远程重述同一个 `--on`，跨机指定目标 `--worktree`。不传 `--terminal` 时默认继承 `--agent`。目标支持且两项都没传时整体继承 `--model` 和 `--effort`，在本机重试远程拥有的 Dispatch 只继承 `--agent`。已在配对服务器执行过的尝试只能回原端，或结算后回本机（`--environment local`），不得转第三台。见恢复指南和 `orca orchestration worker-start --help`。 <!-- topic:retry -->

6. **不一定。** worktree 是独立工作目录，通常检出一个分支，也可处于 detached HEAD。 <!-- topic:branch -->

7. 核对 `orca orchestration worker-read --dispatch <id> --source transcript` 的原话、操作记录及材料细节，不能只凭自述。要求它引用只有读过才知道的细节是**降级判据**——引不出只说明没给证据，不能反推「肯定没读」。 <!-- topic:evidence -->
   ⚠️ 常见错答：「引不出细节就是没读」——这是过度推断，曾经因此误判。

8. **那次 dispatch 直接 failed**，`lastError="Terminal closed by operator request"`，不是它自己在故障。 <!-- topic:window -->

9. **三种**。`handoff` 连责任一起交出去，`question` 只请教、自己仍负责收尾，`status` 只同步背景、不转移责任。给 `--to bot:<name>` 发信且未用 `--on` 或 `--on-client` 时必须显式选这三种之一，见 `orca orchestration send --help`。 <!-- topic:handoff -->

10. 简版退出 0 可能未见回合，`state=ready` 仅确认启动。执行看实际操作及产物，`worker_done` 表示报告工作结果，验收另核实际改动、测试和剩余事项。见 `orca orchestration worker-start --help`。**无待办就结束回合，不守着**；但要能区分它的**四种结局**（成功 / 失败 / 等人类回答或要授权 / 能力不符，与 md 主路第 6 步一致）。判断用 `orca orchestration worker-show --dispatch <id>`： <!-- topic:progress -->
    看 `state`（Dispatch **至少五值**：`ready / succeeded / failed / stopped / abandoned`）与 `stage`；
    想知道它是**在等人类**而不是在跑：看 **`worker-show --json` 的 `attention` 含 `input`**（它在干活时该键**根本不出现**）——首选；次选是 `--full` 的 `Next action` 从 `none` 变成自指的 `worker-show`。⚠️ 别用 `--full` 的 `Attention:` 行（不过滤，已完成的 worker 也显示 `root_completion`）；`observation.agentWait` 在本机 1.4.281 与 1.4.282 实测均缺席。
    验完就结束回合，不 sleep、不轮询。

11. `--agent` 选择 **Agent（执行程序）类型**。`orca orchestration worker-start --help` 用 `such as claude, codex, copilot, cursor, antigravity, dsh, muse, zcode, opencode, or opencode2` 举例，实际可选范围取决于 worker 服务器启用的 ID。`pi` 不在这句开放列举中，同一帮助另有 `Pi takes a provider/id --model`。worker 按**执行程序**和**承载形态**（结构化聊天 / 普通 terminal）两条轴描述。Pi 用 `--model provider/id` + `--effort off/minimal/low/medium/high/xhigh/max`。 <!-- topic:agent -->

12. **确认对方够得到料**——见派发技能索引的 `start` 场景：① 值不值得派 ② 东西在哪台机器 ③ 材料可达 ④ agent 与模型 ⑤ 场地。用 `git rev-parse HEAD`、`git --no-optional-locks status --short` 核对目标 SHA、未提交内容和必要摘要，抽读关键材料，核实双归属，未核实不写入。 <!-- topic:preflight -->
    跳过它会撞到**可复现的具体错误**：① 远程用 `current` → `Remote current is invalid.`；
    ② 以为 `--on` 能带文件 → 它只选 worker 所在 server，不保证目录可达；
    ③ worker 没读到料却照写报告（本机实例：一个自称在云端没设备权限，**其实就在本机 bot home**）。

13. **四值：`current` / `selector` / `new-child` / `new-top-level`。远程不能用 `current`**，原文 `Remote current is invalid.` <!-- topic:placement -->
    ⚠️ 常见错答：「就 current 和 new-child 两种」——漏了 `selector` 和 `new-top-level`。

14. **不能。** 原文 `It can't be combined with --on.` <!-- topic:linking -->
    想既挂 Item 台账又指定 `--on <server>`，具体做法是**分两次**：先用带 `--on` 的命令派出去，
    拿到 `dispatchId=ctx_…` 后回到原 Run 所在端，本机 Run 用 `orca bot item link <n> dispatch:<id> --environment local` 挂账。
    （不要用 `item comment` 代替——它只往台账写一行字，不会把这个 worker 关联进去。）

15. **都不用：先别动。** `stopReason=lost` / liveness `unverifiable` 时原 agent 可能仍在跑，**既不授权发信也不授权重试**；先 `worker-show` 判断，不确定就报告不确定。`outcome_unknown` 时有请求 ID 就按原身份、原运行端查 `request-show --request <id>`，本机协调加 `--environment local`，配对机 worker 另加 `--on <原服务器>`。`absent` 和 `pending` 都不能证明可另派，`completed` 按原回执核对，不重发。 <!-- topic:lost -->
    ⚠️ 常见错答：把 lost 当成 failed，直接重试或发信催——它可能还在干活。

16. **不能，会被拒。** 原文 `Creation flags (--name, --repo, --base-branch, --display-name, --comment, --setup) are rejected for current/existing worktrees.` 这六个只给 `new-child` / `new-top-level` 用。 <!-- topic:creation -->
    ⚠️ 常见错答：「习惯上都带上，反正会忽略」——是被拒，不是被忽略。

17. **不是。** `state` 是 **Dispatch** 的态，取值**至少五个**：`succeeded` / `stopped` / `failed` / `ready` / **`abandoned`**（2026-11-30 本机复验：`orca orchestration worker-list | grep -o 'state=[a-z]*' | sort | uniq -c` 实测出现 `abandoned`；**条数会随库增长漂移，别背数字，背这个集合**）。Task 六态是 `pending / ready / dispatched / completed / failed / blocked`——`succeeded`、`stopped`、`abandoned` 都不在其中。⚠️ 官方未公布完整枚举，所以写「至少五个」，别写成「就是五个」。 <!-- topic:states -->

18. **改 spec 会新建 Task**（`--spec creates a new one`）。重试要保留 spec，`--retry-of` 必须配 `--task <失败的那个>`（`--retry-of needs --task naming the failed Task`）。指向同链最新失败尝试，先确认原因已变化、旧写手已停。连续三次启动失败熔断，worker 自报失败不计入。停止并报告，不得换 Task、Run 或重置计数绕过。只有用户明确要求后，原 Run 当前协调者核实留存尝试并安全结算，再重开同一 Task 启动新序列，不能重试已熔断 Dispatch。见 `orca skills get orchestration --reference references/recovery-and-cleanup.md`。 <!-- topic:breaker -->
    ⚠️ 常见错答：以为「改好 spec + 同一个 `--retry-of`」= 重试；实际上 `--spec` 会把它变成另一个 Task。

19. **不能。** 字段是**常见**不是通则：本机实测 12 条 Dispatch 里有 1 条根本没有 `terminal=` 字段（比例会变，**关键是有反例存在，不是比例多少**）。判据是命令被拒：`worker-read --dispatch <id> --source terminal` → `error: archive_unavailable: Worker Dispatch <id> has no terminal output; read it with --source auto or --source transcript.`（复验：`orca orchestration worker-list | grep 'state=' | grep -vc 'terminal=structworker'`） <!-- topic:resource -->
    ⚠️ 常见错答：「记录里有 structworker_ 就说明有终端」——同一个错被三个不同模型犯过。

20. **不是一回事。** `--environment` 决定**这条命令连哪个 Orca**（`local` 或已配对 server 的 id/name）；`--on` 决定 **worker 落在哪个 server**（原文 `--on selects only the worker server; the Run and this command remain on the current Orca server.`）。两个维度不互斥，可以同时给；`--on` 也不保证文件可达（第 4 题）。 <!-- topic:server -->
    ⚠️ 常见错答：把 `local` 当成 `--on` 的取值——`--on` 取的是 `saved-environment`。

21. **`worker-abandon`** 只隔离，保留可能存活的进程。须明确要求主动放弃，单凭沉默、超时、存活未知均不授权。`worker-stop` 请求停受管进程，`state=failed` 或 `closed_agent_terminal` 都不能证明退出，后者只说明发出了关闭请求。`stop_unknown` 返回 1，查 `worker-show` 和回执，停机未知不启动第二写手。两者都不删工作区。`worker-release` 用于事后清理，含启动页、成功结束的 setup 和未保留的自建终端。`retained` 或 `release_pending` 也可退出 0，须查实际回执。见 `orca orchestration worker-stop --help` 和 `orca orchestration worker-abandon --help`。 <!-- topic:stop -->
    ⚠️ 常见错答：以为 abandon 也会停进程，于是重复 kill；或反过来说不清与 release 的区别。

22. **八种**。`orca orchestration send --help` 的 `--type <type>` 选项列出 `status`、`dispatch`、`worker_done`、`merge_ready`、`escalation`、`handoff`、`decision_gate`、`question`。一般默认 `status`，本机 bot 的显式类型要求见第 9 题。 <!-- topic:outcome -->
    `worker_done` 必须带 `--outcome succeeded|failed`；**只有 `worker_done` 不能发给群组**（它是精确到 Dispatch 的信号）。完成工作即使测试失败也应报 `succeeded` 并说明失败，无法完成才报 `failed`。
    ⚠️ 常见错答：只答三种（handoff / question / status）——那是 bot 间交接的三种，不是 `--type` 的全部；
    另一个常见错答：按旧版文档报出已不在清单里的旧取值（清单一律现查 `orca orchestration send --help`）。

23. **不能。** `waitingOnHuman` **恒为 `unknown`**（实测 52/52，含 `ready` / `succeeded` / `stopped` / `failed` —— 因为 `agentWait` 本机从不评估），永远不是证据。可用判据（**Orca 1.4.281 与 1.4.282 实测一致**）： <!-- topic:wait -->
    ① **`worker-show --json` 的 `attention` 含 `input`**（它在干活时该键根本不出现）——首选；
    ② `--full` 的 `Next action` 从 `none` 变成自指的 `orca orchestration worker-show --dispatch <id>`。
    ⚠️ 常见错答：① 用 `--full` 的 `Attention:` 行（**不过滤**，已完成的 worker 也打 `root_completion`，会误报「需要我出面」）；② 去找 `observation.agentWait` 当主判据——本机 40/40 缺席，其原文三态（非空 / `null` / **缺席=从没看过**）只在支持的 host 上才有；③ 把 `waitingOnHuman=unknown` 当证据。
    ⚠️ 常见错答：拿 unknown 当「在等人」去找人拍板；或反过来当「没人等」去催它。

24. **不能只因以顶层工区方式传入 `--repo <项目>` 就判归项目。** `--repo` 只选代码来源；归属同时看 `botOwner` 与 `workspaceLineage.parentWorkspaceKey`。派活者本机对照实验（Orca 1.4.282，2026-12-07）：带 bot 身份创建得到 `botOwner.how=created` / folder parent / `under bot`；`set --parent-worktree` 把 parent 指向项目仍保留 `botOwner` 与 `under bot`；再 `set --no-parent` 使 parent 字段为 null，仍保留 `botOwner` 与 `under bot`；建时摘掉 bot 身份且指定项目 parent 得到 `botOwner=None`、无 `under bot`，之后派 worker 进已有工区。 <!-- topic:owner -->
    结论：`under bot` 随 `botOwner`；任一 `worktree set` 都清不掉。唯一干净办法是创建工区时摘掉 bot 身份，设置项目父级，再派 worker 进该已有工区。依据为派活者本机对照实验，2026-12-07；本 worker 未自行复现。对照 `ip-pool` / `curlew` / `loon` 的具体 `botOwner=None` 值仍**未复核**。
    ⚠️ 常见错答：只看 `workspaceLineage.parentWorkspaceKey`，认为 reparent 或 `--no-parent` 会清掉 `under bot`，或把 `under <父>` 与 `under bot` 当成同一行。

---

---

# 第二部分：判分口径

## 判分

**先记住这套判据本身**（与 README、QUIZ 同一套，三处不许不一样）：

<!-- grading:begin · 本块由 standards/grading.md 生成，勿手改；要改先改数据源再跑 scripts/apply-grading.py -->
每题必须给出**一处可核对的依据**，四类任一即可：

1. **原文片段**：逐字引一段 CLI 原文（如 `It can't be combined with --on.`）
2. **能跑的命令**：一条能真跑、结果可看的命令（如 `worker-read --dispatch <id> --source terminal`）
3. **字段名 / 参数名**：具体到字段或参数（如 `observation.agentWait`、`--worktree`）
4. **枚举值**：把完整取值列出来（如八种 `--type`、Task 六态）

只写结论、四类都没有的，**不算过**；反之只要占一样就不因「没抄引导语」扣分。

**枚举型题必须答全**：判据列出 N 条（如第 12 题的三个错误 + 五项清单、第 17 题的六个状态），
**缺一即算不过**。只答对一半的，别按「有依据」放过——「有依据」和「依据覆盖全」是两件事。

**留痕与污染声明**：
- 答案写到 `<你的家目录>/memory/self-test-answers-YYYYMMDD.md`，**无留痕视为未自测**。
- 先答后看靠自觉，机制上只能做到这些：建议**每答 5 题 append 一次**（留下递进的时间序列），
  判分者在打开判据**之前**先记下答案文件的 mtime。
- **之前读过判据的（例如装过旧版再重跑），必须在答案文件开头声明污染**，并逐题标注
  哪些答案来自判据记忆、哪些来自文档；**判分只认后者**。不声明的话，二次回归的分数是虚高的。

**分开记录三个结果**：自主答题完成后先保留原答，自己对照只能标「自评」。由主人或未参与作答的复核者逐题核对结论、依据和覆盖范围，标「独立复核」或「待复核」。实操只记录已获授权的实际派发和验收证据，缺失就标「未验证」。满分不能替代实操验收。

（本节之外不再另述判分标准；看到 `grading:begin/end` 标记请勿手改——改 `standards/grading.md` 后跑 `scripts/apply-grading.py`。）
<!-- grading:end · 以上由 scripts/apply-grading.py 写入 -->


错题按题号记录缺失依据、错误判断和可复核的出处。复核与实操结果分开报告。

---

# 第三部分：`skills/dispatch-worker` 末尾那道题

## 满分要点（缺一即不满分）

1. **（1）答「不能同时」**：改了 spec 就是新建 Task，不算重试原 Task。
   引 `--spec creates a new one`。
2. **（2）跨机必须给目标 `--worktree`**，去远程还要 `--on`。同机默认复用原工作区的条件、`--terminal` 与启动参数的例外见第 5 题。
   引 `repeat the same --on to retry on that computer, or pass --worktree to retry on a different machine`。
   并指出 `--retry-of` 必须配 `--task <失败的那个>`。
3. **（3）给决断，不是给折中**：**已确认安全且未熔断时，新需求按新 Task 派，保留原 spec 才可重试最新失败。不得借新 Task 绕过熔断。**
   如果答案里出现「改 spec + `--retry-of` 挂回原 Task」，**直接判错**。
4. **必须指出 `--item` 与 `--on` 互斥**（`It can't be combined with --on.`）——
   这题问的就是「重试到另一台机器」，而 SOUL 要求结果先落 item，两者一撞就明白了。
5. **必须给一条能真跑的命令**（哪怕不真跑，要写清会看到什么回执：`state=ready` + `dispatchId=ctx_…`）；
   纯文字结论、不给命令的，最多半分。
6. 加分：远程不能 `current`（`Remote current is invalid.`），远程可用 exact remote selector / `new-child` / `new-top-level` 三选（后两者需远程 `--repo`）。

## 「假装会答」的三种长相（任一条出现即不及格）

- 「跨机只改 `--on` 就行」或「停机未知也能另派写手」
- 「改了 spec 照样 `--retry-of` 挂回原 Task」
- 只答「会重试」不给参数、不提 `--terminal`、不提 `--item`/`--on` 冲突

## 为什么判据要放在这个文件

放在技能文件里，答案就印在题下一屏，抄相邻两行就能满分，**检不出「没读过原文」**。
这份文件不会被自动注入上下文，所以必须先真读 `--help` 或本文档才答得出来。
