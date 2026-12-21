# Orca 地图（Markdown 版 · 定版 2026-11-29）

**这份是唯一事实来源。** `orca-map.html` 由此生成。手绘的 `orca-panorama.html` 和 `orca-workflow.html` 仅示意结构，
`QUIZ.md` 和 `README.md` 引用它，`skills/orca-map` 与 `skills/dispatch-worker` 只留指针——
**口径详文、参数取值、维护清单都只在本文件此处一份**，别处不存第二份（存过，然后漂移了）。

全面核对基准 Orca 1.4.282。CLI 对账 Orca 1.4.316 仅覆盖 21 条原文、所选上下文与示例选项名，历史实测各看原记录。**瞬时值一律现查，文档里不存这些数字**（存下来就会过期，而且没人会回头改）：

```bash
orca bot list          # bot 个数
orca repo list         # 行数；里面有一行是 ~ 家目录，不算代码项目
orca automations list  # automation 个数
```

数量用 `orca bot list --json`、`orca repo list --json` 的 `.result.bots`、`.result.repos` 核对，别数顶层键或截断结果。

---

# 第一部分：全景（有哪些东西）

## ① 身份与对话

| 东西 | 是什么 |
| --- | --- |
| **Bot** | 长期身份。如 jarvis / local / night 等（名单与个数一律现查 `orca bot list`），各有 SOUL + 记忆 + 职责。 |
| **Home Chat** | 每个 bot 一个常驻对话，别人派活落这里。 |
| **子聊天** | 隔离另一个话题，不是新建了 bot 或工作区。 |

**bot ↔ bot 是交接，不是划界：**

| 类型 | 含义 |
| --- | --- |
| `--type handoff` | 连责任一起交出去，对方负责交付和答复 |
| `--type question` | 只请教，自己仍负责收尾 |
| `--type status` | 只同步背景，不转移责任 |

## ② 协调与调度（一条调度链）

```
Run → Task → Dispatch → Worker
```

箭头只表示先后顺序，不是包含关系。

| 环节 | 是什么 |
| --- | --- |
| **Run** | 命名空间 + 收件箱。自己不调度、不挑机器。无绑定时 `worker-start --spec` 会建 Run（见 `orca orchestration worker-start --help`）。 |
| **Task** | 要做的事。状态：`pending / ready / dispatched / completed / failed / blocked`。 |
| **Dispatch** | 一次派发的记录（`ctx_…`）。同一个 Task 可以重试多次、有好几个 dispatch。它的 `state` **至少五值**：`ready` / `succeeded` / `failed` / `stopped` / **`abandoned`**（2026-11-29 在 1.4.281 与 1.4.282 实测到 `abandoned`，官方未公布完整枚举，以实测为准；**与 Task 六态不是一套**，见参数取值与自测第 17 题） |
| **Worker** | 受监督的执行实例，由某个 Agent 启动。 |

**Worker ≠ Agent。** Worker 是执行实例，Agent 是启动它的执行程序。描述 worker 时要说明执行程序和承载形态。

`orca orchestration worker-start --help`（1.4.316）原文为 `--agent takes an Orca agent id enabled on the worker server, such as claude, codex, copilot, cursor, antigravity, dsh, muse, zcode, opencode, or opencode2.`

`such as` 引出的是**开放示例**，可用 ID 取决于 worker 所在服务器启用了哪些 Agent。`pi` 没出现在这句里，同一份帮助另有 `Pi takes a provider/id --model`。

**承载形态至少两种：**

| 形态 | 表现 | 注意 |
| --- | --- | --- |
| 结构化（聊天）承载 | 不提供普通可交互的 terminal 窗格，在 Orca 里表现为**一个聊天窗口** | 关掉这个窗口 → 该次 dispatch 失败：`lastError="Terminal closed by operator request"` |
| 普通 terminal 承载 | 有可交互终端 | 也可以用 `--terminal` 直接复用已有终端 |

## ③ 文件与场地

| 东西 | 是什么 | 实例 |
| --- | --- | --- |
| **Repo** | 项目本体，主工作树就在原路径 | `D:/night/gitea/night-flow` |
| **工作区根目录** | 全局设置，新工作区默认建在这里 | `D:\night\orca\workspaces`（2026-11-26 从 C 盘改到 D 盘） |
| **Git worktree** | 独立工作目录；通常检出一个分支，也可处于 detached HEAD | `…/night-flow/wallet-subscription` |
| **Folder 工作区** | 不是 git 也能开 | `C:\Users\night\.orca\bots\local-bot` |

注意：

- 「一个分支一个目录」只描述 Git worktree；主工作树留在 repo 原路径，新工作区才在根目录下。
- worker **不是必须**新建工作区（可用 `--worktree current` / 已有工作区）。
- **`--worktree current` 复用协调者所在工作区**（`orca orchestration worker-start --help` 原文 `current means the coordinator worktree`）。从 bot folder 发起时可能落在 bot 家目录，含 SOUL、MEMORY 与技能，只做只读检查。写手先核实实际工作区。
- **归属看两件：`botOwner` 与 `workspaceLineage.parentWorkspaceKey`（Orca 1.4.282，2026-12-07）**。派活者本机对照实验：①带 bot 身份建工区，得到 `botOwner={botId:…,how:"created"}`、`parentKey=folder:…`、`ps` 显示 `under bot`；②`set --parent-worktree <项目主工区>` 后父级变成项目主工区，但 `botOwner` 不变，`ps` 仍是 `under bot`；③再 `set --no-parent` 后 parent key 与 `parentWorktreeId` 变 `null`，`botOwner` 仍在，`ps` 仍是 `under bot`；④建时摘掉 bot 身份、显式指定项目父级，得到 `botOwner=None`，`ps` 没有 `under bot`，随后 worker 派进这个已有工区。来源：派活者本机对照实验，Orca 1.4.282，2026-12-07（本 worker 未自行复现）。结论：`under bot` 随 `botOwner`；任何 `worktree set` 都清不掉它，唯一干净办法是创建时摘掉 bot 身份，再派 worker 进已存在工区。`--repo` 只决定代码来源，不决定归属。对照样本 `ip-pool` / `curlew` / `loon` 的 `botOwner=None` **未复核**。
- 项目工作区先核对以上两个字段。`new-top-level` 只说明创建方式，不能保证归属。历史上从 bot folder 调 `create --no-parent` 仍观察到 folder 父级，别用参数推断实况。
- ⚠️ **判断血缘别用 `orca worktree list`** —— 它**不返回** `workspaceLineage` 字段（`worktree list --json` 的每条记录里根本没这个 key，不是 `null`），`--no-parent` 与否都看不到，会导出「已脱开」的假结论；要用 `orca worktree show --json` 看 **`workspaceLineage.parentWorkspaceKey`**（不是 `parentWorktreeId`——它在 folder 场景下恒为 `null`，见上一条）。（2026-11-30 实测，1.4.282）同类的第二个坑：`orca worktree create` 的**回执**里 `workspaceLineage` 也可能是 `null`（同一个工区，回执 null、`show --json` 里却是 `folder:…`），所以回执同样不能拿来判血缘，一律回头 `show` 复核。
- `under <父>` 显示直接父级，`under bot <名>` 显示 owner。`worktree set --parent-worktree` 改父级，`set --no-parent` 清父级。两者都不能清除已写入的 `botOwner`。`create --no-parent` 是建时参数。
- ⚠️ **为什么 `--no-parent` 会被绕过：未核，别断言。** 已知只有一条：CLI 侧 `inferParent = !explicitParentWorktree && !explicitParentWorkspace && !noParent`、`inferredParent: envParentWorkspace`（`out/cli/workspaces/worktree.js`），`--no-parent` 时这条路是空的；而实测仍写了血缘，说明另有写入路径（`worktree-create-params` 里的 `callerTerminalHandle`，来源枚举含 `terminal-context` / `orchestration-context`），**该路径未查证**。所以两个反向判据都不成立：**别用「有没有 `ORCA_*` 变量」判断**（反例：worker shell 有 14 个仍不记），**也别用「cwd 在哪」判断**（三种 cwd 结果一致）。
- **先查代码和材料**。在实际目标工作区执行 `git rev-parse HEAD`、`git --no-optional-locks status --short`，与请求的 SHA、未提交文件及必要的内容摘要核对，抽读关键材料。新工作区看不到主检出的未提交内容，`new-top-level` 曾从落后的 `origin/<base>` 创建（1.4.282）。只在 spec 声明基线或只提交到本机都无法保证目标端可见。需要本地改动时选有这些改动的已有工作区，或经授权提供对应材料。无权预查远端时仅允许先做只读确认，核对前不写入，不自行推送。

**派前练习 · 同名的预览页**。本机 Run 要让配对机比对两份 HTML，其中一份刚在本机改过，尚未提交。`--on` 只选 worker 服务器，不传文件。把本机路径写进 spec，远端收到的也只是路径。远程不能用 `current`，先选已核实的远端工作区。

在目标机对照上面的 Git 输出，再用实际执行身份抽读两份文件。比如在 Linux 上用 `grep -n '<title>' /srv/site/old.html /srv/site/new.html`，再核对新版才有的表头和对应行。若两端 HEAD 相同，远端却是旧表头，能开始比对吗？先报告差异，改用能读到改动的工作区，或经授权补齐材料后重新抽读。反过来，表头相符但 SHA 不符，也要先查清基线。

## ④ 跟踪

| 东西 | 是什么 |
| --- | --- |
| **Item 台账** | 跨回合跟踪。开着时是这几个状态之一：Planned（还没动）/ In progress（在干）/ Waiting（等外部）/ Needs you（等你决定）——**不是一条必须按顺序走的流水线** |
| **Automation** | 按时间或事件触发一次后续。能监听什么取决于 `trigger-options`（很多要接 GitHub 等连接器） |

Item 和 Automation 都是**辅助跟踪手段**，不是活着的必经层级，也不是开 worker 的前提。

## ⑤ 术语一句话对照

| 词 | 一句话 |
| --- | --- |
| Run | 命名空间 + 收件箱。自己不管调度、不挑机器。 |
| Task | 要做的事。六个状态见上。 |
| Dispatch | 一次派发的记录（`ctx_…`）。 |
| Worker | 受监督的执行实例。按执行程序（Agent）和承载形态两条轴描述。 |
| Agent | 启动 worker 用的执行程序类型。 |
| Worktree | 文件位置。新建工作目录 / 已有工作区 / 当前工作区都行。 |
| Item | 跨回合台账，给人看的进度和责任；不强制、不等于任务本身。 |
| Automation | 到点或遇到事件时启动一次。 |

---

# 第二部分：流转（活怎么走）

## 主路 8 步

| 步 | 谁 | 做什么 | 关键点 |
| --- | --- | --- | --- |
| 1 | **你** | 说需求 + 完成标准 + 依赖的本机条件 | 要读本机文件、要联网、要某个 CLI 权限，先说 |
| 2 | Bot | 选执行方式：自己干 / 开 worker / 交给另一个 bot | 小而可当场验证 → 自己做；要隔离、跑久、并行、独立评审 → 开 worker。不是硬门槛 |
| 3 | Bot | **核对目标、基线、双归属与材料可达**（见「文件与场地」） | `--on` 选的是 worker 所在的 Orca server，Run 和发起命令仍在当前 server；**不保证它读得到另一台机器上的目录** |
| 4 | Bot | 写 spec 并派发 | 范围、不可动的东西、验收证据、交付格式；Pi 模型用 `--model provider/id` + `--effort off…max`；目标是 `current` 或已有工作区时**不带** `--name/--repo/--base-branch/--display-name/--comment/--setup`（会被拒）；`--item` **不能与** `--on` 同用 |
| 5 | Worker | 在**选定的**工作区里干（新建 / 已有 / current 都可能）：改 → 验证 → 报告 | 不一定都开 PR；一个工作区一个写手；多人协作先划清文件所有权 |
| 6 | Bot | 不等轮询：靠 Orca 通知，但要分清四种结局 | **成功 → 第 7 步**；**其余三种**（失败 / 等人类回答或要授权 / 能力不符）分别走三条岔路（“等人类回答”与“要授权”两类都在岔路二，但处置不同：前者是 `reply`，后者是 `deny` / `approve`） |
| 7 | Bot | 验收：看实际改动 + 测试证据 + 剩余事项 | 按风险决定要不要 reviewer；验收不过先查缺口和旧写手状态，按岔路一决定能否再派。改 spec 会新建 Task，不能用它绕过熔断 |
| 8 | **你** | 看结论 + 拍板；点头之后才清理场地 | `orca worktree rm` 由 bot 执行，你只管点头 |

真实案例：读本机两份 HTML → 选执行方式 → 先确认它读得到 → 派发 → 验收 → 清理。**第一次就是第 3 步没验，白跑三次**（一次自称无权限照写、两次承载被关掉）。

**换个观察角度**。比对两页时，`orca orchestration worker-show --dispatch <id> --json` 显示 `state=ready`，只确认启动。随后若收到「以哪页为准？」的提问，或「第二页打不开，两页一致」的完工报告，分别该查哪条记录？第 6 步的四种情况是处理工作时的判断，不能从 Dispatch 状态表逐项换算。用 `python -I -X utf8 read-map.py receipt` 看对照练习。

### 怎样读启动和交付回执

先读 `orca orchestration worker-start --help` 末段和 `orca orchestration send --help` 的 Notes。记录 Task、Dispatch、目标与回执中的 `next`。简版退出 0 也可能还没观察到回合，`--json --full` 仅在 ready 时退出 0。启动失败或 `outcome_unknown` 返回 1，查 `failedStage`、`effects`、`residualResources` 和恢复指令。请求结果不明先核实原调用身份、原运行端和 worker 所在端，保留原请求 ID。以本机协调为例，本机请求用 `orca orchestration request-show --environment local --request <id>`，配对机 worker 的回执在原服务器，用 `orca orchestration request-show --environment local --request <id> --on <原服务器>`。原命令若连的是其他 Orca，沿用其 `--environment`。据 `orca orchestration request-show --help`，`absent` 只说明该端当前身份下没有记录，`pending` 仍可能在执行，两者都不能据以另派。`completed` 表示原操作已落地，按原回执核对结果。缺 ID 或无法核实则停报，只有恢复指令要求时才用原 ID 和原参数 `--retry-request`，不要自己换 ID 重发。

下面按风险从上到下匹配。首列是**离线样本的观测摘要**，其中中文条件来自验收者或历史记录，不能当作 CLI 字段。只合并同一 Dispatch 同一观察时点的信号。状态或结果互斥、隔离未解除、已停止或无法确定归属时先停止并报告。其余多个信号先处理阻塞项，缺证据时停止并报告。样本用 `python scripts/test-receipts.py` 复核。

| 观测摘要 | 当前动作 | 证据与边界 |
|---|---|---|
| `stop_unknown` | 报告停机未决 | 即使有 `closed_agent_terminal` 也不能认定退出，查回执，不重复关闭 |
| `stopReason=lost` | 核查旧写手 | 查 `worker-show`，不催、不重派 |
| `liveness=unverifiable` | 核查旧写手 | 不自行 stop、abandon、retry 或 release |
| `outcome_unknown` | 查原请求 | 先确认原动作和残留资源，不重复派发 |
| `同链启动失败=3` | 停止自动重试 | 报告熔断，不换 Run 或 Task |
| `原远端已执行` + `目标第三机` | 拒绝跨到第三机 | 只考虑原远端或结算后的本机 |
| `重试非最新失败` | 拒绝过期尝试 | 核对同链最新失败的 Dispatch |
| `state=failed` | 查失败原因 | 不推定退出，检查终端和工作区 |
| `outcome=failed` | 报告未完成 | worker 无法完成，不能计入启动失败次数 |
| `outcome=succeeded` + `测试失败` | 记录失败证据 | 已完成调查，修复尚未验收通过 |
| `outcome=succeeded` + `验收证据齐全且符合要求` | 验收通过 | 记录验收人、依据及未覆盖范围，清理仍需授权 |
| `outcome=succeeded` | 独立验收 | 对照目标核对产物、测试和剩余事项 |
| `state=ready` + `已核实操作` | 已见执行 | 以目标工作区内容、实际操作记录和输出交叉验证 |
| `state=ready` | 仅确认启动 | 保存 dispatchId，按 next 行动或结束回合等通知 |
| `简版退出=0` | 启动待确认 | 回合可能尚未被观察到 |

未观察到回合、启动就绪、实际执行、任务完成和验收通过分别记录。`worker_done --outcome succeeded` 表示完成了受派工作，即便测试失败也应在正文报告。`failed` 用于无法完成。`status` 不用于催办，答复已有问题用 `reply --id`。

**对照练习 · 两页的价格是否一致**。用 `orca orchestration worker-show --dispatch <id> --json` 查这次派发的 `state`。下面是彼此独立的情境。即使派发状态相同，哪条证据会改变你的决定？

- **成功交付**。报告列出两页同一商品的不同价格，`outcome=succeeded`。回到指定版本重跑比对，复核差异、测试和遗漏。查出差异也能完成调查，能否验收取决于委托范围。
- **失败**。窗口关闭后 `state=failed`。查 `worker-show --dispatch <id> --json --full` 的错误、存活信息和停机回执。未确认退出先报告，不补派写手。即使已退出也要按 `recover` 核对原因和重试条件。
- **等输入或授权**。`attention` 含 `input` 时查原消息。「以哪页为准？」有依据就用 `reply --id <消息 ID> --body <答复>` 回答，再核对待答项。若是读目录的权限请求，停下报告。从 escalation 取对应的派发和授权 ID，拒绝时用 `deny --dispatch <id> --prompt <approval_id> --reason <理由>`。仅在用户允许且提示可代理时才可用 `approve`，拿不准交本人决定（见 `orca orchestration approve --help` 和 `wait`）。
- **能力不符**。同样报 `outcome=succeeded`，但只贴了第一页。用 `orca orchestration worker-read --dispatch <id> --source transcript` 对照读取记录和第二页独有的行。留痕截断先标未验。若确认第二页读取失败且无其他获准来源，退回「两页一致」的结论，先解决访问问题。改派前按 `recover` 核实旧写手已停、熔断和重试位置。

## 三条岔路

### 岔路一：失败 / 卡死

检查 Dispatch 的状态与原因，再决定（注意：`worker-show` 里的 `state` 是 **Dispatch** 的状态：`ready` / `succeeded` / `failed` / `stopped` / **`abandoned`**（实测至少这五个），**不是** Task 的六态）：

- `state=abandoned` 只表示派发已隔离，进程可能仍在运行。旧版实测见下。

- **`stopReason=lost` / liveness `unverifiable`：先别动。** 原 agent 可能仍在跑，此时**既不授权发信也不授权重试**，先 `worker-show` 判断，不确定就报告不确定
  - 原文出处提醒（2026-11-29 实测）：`stopReason` 在 `orca orchestration <子命令> --help` 与 `orca agent-context --json` 里**零命中**，只在 **`orca skills get orchestration`** 的 notes 里（`An escalation with stopReason means the worker stopped without …`）。别因为前两处搜不到就说「无依据」，也别把字段名当成能直接查的东西。
- `state=failed` 只表示派发失败，旧终端仍可能存活。`stopReason=exited` 才是这两者中确认进程退出的信号。先查 `orca orchestration worker-show --dispatch <id> --json --full` 和停机回执。**停机未知时报告阻塞，不重试、不另开 Task 或自己接手当第二写手。** 依据见 `orca skills get orchestration` 和 `orca skills get orchestration --reference references/recovery-and-cleanup.md`。
- ⚠️ **`--full` 的 `Progress:` 行不是进度判据。** 它只在你用 `task-update --note` 写过时才有（原文 `--note (<= 500 chars, active workers only, omit --id) records passive progress on your active Dispatch without changing status`），对应 JSON 的 `progressNote` / `progressUpdatedAt`，**原地覆盖只留最后一条、不自动写、不累积**（实测：全机 276 条 dispatch 里只有 1 条有它）。判断干到哪一步看 `stage` / `state` / `Agent liveness` / `Next action` / `Attention`，活着的再加 `activity` / `lastActivity`；要细到「正在做什么」只能读终端（`worker-read`）。
- **重试原 Task**。先确认旧写手退出、原因已变化、回执允许重试，再用原 `--task` 配 `--retry-of <最新失败的 dispatch_id>`。`orca orchestration worker-start --help`（1.4.316）指出同机省略 `--worktree` 和 `--terminal` 时复用原工作区，丢失或未记录则失败。原远程重述相同 `--on`，跨机指定目标 `--worktree`，去远程不能用 `current`。原文 `repeat the same --on to retry on that computer, or pass --worktree to retry on a different machine`。
- **可选机器受恢复指南约束**。已在配对服务器执行过的尝试只可在原远端重试，或结算后回本机（`--environment local`），不能转第三台。去原远端给 `--on <server>`。指南的 `Placement is not inherited` 指引显式选机器，工作区省略行为按上述 help。
- **熔断**。同一 `--retry-of` 链连续三次启动失败后停止自动重试并报告。worker 自报失败不增加计数。不得换 Task、换 Run 或重置计数绕过。只有用户明确要求重试或重新分配时，所属 Run 的当前协调者才可用 `worker-list --run <id> --include-remote`、`worker-show` 和 `worker-read` 检查所有留存尝试。按 `orca orchestration worker-list --help`，默认最多 100 条本地记录，`--include-remote` 依赖主机支持。按 `nextCursor` 原样传 `--cursor` 直到取完，远端用 `--on <原服务器>` 单独核实并使用该端自己的游标。缺页、游标循环、远端未核实或仍有未决尝试就停报。确认已结算且旧写手安全后，在原 Run 用 `task-update --id <task> --status ready --run <id>` 重开同一 Task，再用 `worker-start --task <task> --run <id>` 加明确的场地和执行程序启动新序列，不对熔断的 Dispatch 再给 `--retry-of`。依据为 `orca skills get orchestration --reference references/recovery-and-cleanup.md` 的 “User-directed recovery after the breaker”。
- 不传 `--terminal` 时，`--agent` 默认沿用原值。目标支持且两项都省略时，`--model` 和 `--effort` 成对继承。在本机重试远程拥有的 Dispatch 只保留 `--agent`（原文 `Retrying a remote-owned Dispatch here keeps only --agent, not --model or --effort`）。用 `--json --full` 核对新 Dispatch 的 `retryOfDispatchId`。
- **改了 spec，就是新建一个 Task，不算重试**（CLI：`--spec creates a new one`）。新需求另立 Task 前同样要排除旧写手和熔断风险。
- 确认旧写手已停、失败原因已处理后，再考虑换 agent、换机器或自己接手。

**`worker-stop` 与 `worker-abandon` 不是一回事**：

| | 行为 |
|---|---|
| `worker-stop --dispatch <id>` | 请求隔离并停受管 agent 及 helper，保留的 helper 和外接终端可能仍在运行，不删工作区。`processAction=closed_agent_terminal` 只表示发出关闭请求，勿再执行 `terminal close`。`stop_unknown` 返回 1，即使同时出现该动作也未证实退出。见 `orca orchestration worker-stop --help` |
| `worker-abandon --dispatch <id>` | **只隔离、不碰进程**：原文 `Retains all possibly-live resources and performs no process or filesystem action.`，官方 summary 是 `Fence a worker without claiming its process stopped`。仅在明确要求主动放弃时使用，等待在途 stop 完成。沉默、超时或存活未知都不授权放弃 |
| `worker-release --dispatch <id>` | 只对 **settled** 的 worker 有效（usage `Release the terminal of one settled supervised worker`）：清理对应受管终端及相关资源，可重复调（幂等） |

⚠️ **2026-11-29 的 1.4.281 / 1.4.282 实测中，abandon 后未能再停掉该 worker。**

派一个正常干活的 worker → 中途 `worker-abandon` → 回执 `processAction=none` + `warning="Possibly-live resources were retained; no process was stopped or deleted."`，然后：

- transcript 在 35 秒内 **15,017 → 20,831 字节**，`liveness` 仍是 `live` → **进程真的没停**（kit 的原文准确）
- 再 `worker-stop` → `state=abandoned alreadySettled=true processAction=none`，**什么也没做**，`liveness` 依旧 `live`
- 再 `worker-release`（两次）→ `state=retained reason=identity_unproven processAction=none`，**也是空操作**
- `orca terminal close --terminal <它的 handle>` → 被拒：`is a chat worker, not a terminal`（structured 承载关不掉）

据 `orca orchestration worker-release --help`，还会关闭这次启动打开的标签页、成功完成的 setup 终端及 agent 创建且未加 `--keep-open` 的终端。运行中的 setup 继续运行，失败的 setup 留下。复用、预先存在、用户保留或身份未证实的终端不会关闭。只挂上下文的 Dispatch 没有自有终端。看实际回执，`retained`、`release_pending`、`already_released` 均可退出 0，分别表示保留、释放待定、之前已释放，`release_unknown` 退出 1。不能凭退出码判定已经关闭。

**需要停机时不要先 abandon。** 已失败的启动也可能留有活终端。仅对可回收、确认要替换的受管资源用 `worker-release`。遇到 `release_pending` 或 `release_unknown` 按回执精确恢复，不自行 `terminal close`，保留用户接管或身份未证实的终端。 旧版实测中 `worker-list` 仍显示 `attention=failure,interruption`。

**明确要求取消时**，对未结算的派发请求 `worker-stop`。若返回 `stop_unknown`，查 `worker-show` 和回执，报告未决状态，不盲目重复关闭或另派。确认已停后再 `task-update --id <task> --status failed --result cancelled`。`orca orchestration task-update --help` 也允许主动放弃后这样记账，但账面取消不能证明进程已停。

**停掉之后还能读已产出的部分**：`worker-stop` 不删工作区；`worker-read --source auto` 仍能拿到中断前的内容（实测 25.7KB 可用，会附带 `Oversized transcript text was clipped` 警告并给一个 continuation cursor）。

**不盲目重启。** 回到主路第 3–4 步，或直接收口。

### 岔路二：等你确认 / 要授权

遇到安全钩子或权限拦截先停下报告，不绕过。详见「验收与收尾」。

worker 停下等人类回答时是 **healthy，不是失败**。该回答就回答（`orca orchestration reply --id <msg_id> --body <text>`），该你拍板就变成 Item 的 Needs you。回答后它继续；否则挂在你身上。

⚠️ **同一个问题可能重复投递**（实测 1.4.282：一个 worker 的 `ask --wait` 投了**两条同文本** question，只答第一条不够）—— 答完必须复核 `attention` 是否还含 `input`，还在就再答一次（每条 `--id` 不同）。

**怎么判它在等你**（2026-11-29 在 **Orca 1.4.282** 实测；1.4.281 同结果；换版本要重核）：

| 判据 | 它在等你时 | 它在干活时 | 可用性 |
| --- | --- | --- | --- |
| `worker-show --json` 的 **`attention`** | `["input"]` | **该键根本不出现** | ✅ **首选**（已按「要人动手」过滤） |
| `--full` 的 **`Next action`** | 自指的 `orca orchestration worker-show --dispatch <id>` | `none` | ✅ 可用 |
| `--full` 的 **`Attention:` 行** | `input` | 常是 `root_completion` | ⚠️ **不可靠**：不过滤，**已完成的 worker 也会显示** |
| `--json --full` 的 `projection.attention.categories` | `["input"]` | `["root_completion"]` 等 | ⚠️ 全集，要自己看 `requiresAction` |
| `observation.agentWait` | **本机从不出现** | 同左 | ❌ 本机 40/40 缺席 |
| `waitingOnHuman` | `unknown` | `unknown` | ❌ 恒 `unknown`，永远不是证据 |

`agentWait` 的原文三态仍然成立（如果某台 host 真给了这个字段）：非空=在等、`null`=看过没等、**缺席=从没看过**（`An absent field means it never looked … and never means the worker is not waiting.`）。但本机只出现「缺席」，所以 `--full` 固定打 `Interactive wait: unknown (not evaluated)`。

`waitingOnHuman=unknown` 的原因就是上面那条：`agentWait` 从没被评估 ⇒ 永远 unknown（实测 52/52，含 `ready`/`succeeded`/`stopped`/`failed`），**跟记录结局无关**，别写成「这类记录碰巧都是 unknown」。

⚠️ `--json` 与 `--json --full` 是**两套 schema**：前者平铺（`dispatchId` / `attention` / `next` …），后者嵌套（`dispatch` / `worker` / `projection` / `observation` …）。别拿一套的字段路径套另一套。

还有一类不是「等人」而是「要授权」：worker 弹权限请求时用 `deny --dispatch <id> --prompt <approval_id> --reason <text>` 拒掉——**worker 带着理由继续走**（原文 `the worker carries on`），不是卡死，别去 stop。三条限制：① `--prompt` 的 approval id **来自报这个 prompt 的 escalation**；② Orca 只挑该 prompt 自带的 refuse-once 选项，**没得拒就拒绝执行**；③ 反方向还有 `orca orchestration approve`（`deny --help` 里点名），但它**不在 `agent-context` 的命令清单里**，只看 `agent-context` 会系统性地漏掉它。

### 岔路三：能力不符

它没读到原文却照样写报告。

- **用 transcript 核对原话，再核对实际读取记录和材料细节**（`orca orchestration worker-read --dispatch <id> --source transcript` 能看到它原话）
- 「要求它引用只有读过才知道的细节」是**降级判据**——引不出只说明它没给可验证证据，不能反过来当成「肯定没读」
- 这**不是 Orca 放错机器**：出事的 workspace 都是本机 bot home，问题是 worker 自我误判能力后仍然交付
- 处置：先按岔路一确认旧写手已停、排除熔断并核实重试位置，再考虑改派能碰到料的 agent/机器

## 派前核对与 spec

小事能当场核验就自己做。一个工作区只放一个写手。用 `orca host list` 核实配对服务器，抽读目标机绝对路径下的材料，检查工具、权限及服务器启用的 agent、模型和 effort。长报告约定可读文件路径与留痕，缺权限先解决或提供获准的必要片段。

```text
<任务一句话>

背景：<已确认的事实，不必重查的写明「不必重查」>
要你做的：<分条>
硬性要求：<反编造：每条结论必须引用只有读过才知道的细节，引不出就标「未核对」>
约束：<只读/可改范围/不许碰什么>
完成证据：<结论写哪里；最终回复里必须给出什么>
```

- 一条活两份报告对比时，**路径必须不同**，否则后写的覆盖先写的
- 临时报告一律放 `Temp`，不往 bot 家目录丢
- `--spec-file <path>` 传 spec，不要用 heredoc
- **别强求它写本机绝对路径**：有的模型会卡在「我写不了别的机器的路径、只肯写自己 workspace」上原地打转。折中：结论写进**最终回复**，文件报告当可选项。
- **留一行让它报「你没列出的问题」**：`发现我没列出的不一致，单独列一节报，不许悄悄改也不许悄悄放过`。实测这条让两轮 worker 自己多报了 3 个既有 bug（安装脚本缺 BOM、生成器不认转义竖线、写死瞬时值），而这些正是 spec 没覆盖到的地方。
- **写清基线**：目标 SHA、未提交差异范围与必要的内容摘要。新工区不会带上这些未提交内容，核对不符先停。

**项目派发示例（Git Bash）**

**已获授权从 bot chat 建项目工区时用两步流程**：bot chat 下直接创建，即使带 `--repo` 也可能留下 `botOwner`；`--repo` 只决定代码来源，事后改父级也清不掉 botOwner。不要把 `new-top-level --repo` 当作归属保证；先摘掉 bot 身份创建工区，再把 worker 派进已存在工区（如下）：

```bash
env -u ORCA_AGENT_SESSION_ID -u ORCA_AGENT_SESSION_SPAWN_TOKEN \
    -u ORCA_STRUCTURED_SESSION -u ORCA_BOT_TOOLS_TOKEN \
  orca worktree create --environment local --name <名> --repo <项目> --base-branch <基线> --branch <分支> \
    --parent-worktree 'worktree:<项目主工区完整 id>' --setup skip
orca worktree show --environment local --worktree 'path:<新工区>' --json
git -C '<新工区>' rev-parse HEAD
git -C '<新工区>' --no-optional-locks status --short
```

**先核验再派**。项目工区须 `botOwner=null` 且 `workspaceLineage.parentWorkspaceKey` 匹配期望的项目主工区。核对目标 SHA、未提交内容及关键材料能否实际读取，任一不符就停。远端无法预查时只允许先做只读确认。

```bash
orca orchestration worker-start --environment local --json --full --worktree 'path:<新工区>' --item <n> \
  --agent pi --spec-file <spec路径> --task-title "<标题>"
```

上述坑和命令依据派活者本机对照实验（Orca 1.4.282，2026-12-07；本 worker 未自行复现）。

本机三个命令用 `--environment local` 固定目标，避免继承 `ORCA_ENVIRONMENT` 或 `ORCA_PAIRING_CODE`。本机 Run 调度配对机时仍保留该参数。**远端改用已核验的远端选择器和 `--on`，删掉 `--item`**（互斥），事后回到原 Run 所在端挂账。编号按机器区分（`orca bot item link --help`），本机 Run 用 `orca bot item link <n> dispatch:<id> --environment local`（不是 `item comment`——comment 只写字，不会把 worker 关联进台账）。

## 验收与收尾

停之前先查已有报告和 transcript。缺证据先标未验，改派必须另按岔路一核实停机和熔断。

⚠️ **`worker-read` 是「有界」读取，别把「没读到」当成「它没写」**（2026-11-30 实测）：
- 默认只给一段；超出的用 `--limit <n>` / `--cursor <cursor>` 翻页（`--json` 里 `transcript.limited` + `nextCursor` 告你还有没有）。
- 而且**每条消息的正文会被截断**：实测一条最终报告只读到 1214 字符，末尾直接是 `… (truncated)`，分页也补不回来。
- `--source terminal` 对结构化 worker 是死的：实测报 `archive_unavailable: … keeps its transcript only; terminal output was released.`
- 要拿全文两条路：① pi 系 worker 的会话留痕在 `~/.pi/agent/sessions/--<工区路径转义>--/*.jsonl`（按 `--name` 找目录名最快）；② spec 里就要求「长报告写成文件 + 在回复里给路径」，验收读文件。在 spec 里事先约定可读的留痕和报告，仅读取获准的材料。

**验收清单**

- 区分实际执行、`worker_done` 完成和验收通过。`succeeded` 也可能有测试失败，复核**实际改动 + 测试证据 + 剩余事项**。
- **复核 = 复现，不是读报告。** 挑最关键的一两条结论，**自己重跑同一条命令**（它报 6/6，你就再跑一遍 6/6）。它真交了多少证据，你得能自己跑出同样的数。
- **「生成 / 渲染」类结论必须做前后对照**：修复前那份与修复后那份各跑一次。只看「现在是对的」证明不了「刚才错在哪」。旧版实测：`check.sh` 六项全绿，而 `build-html.js` 把表格里两行渲染成了三列、`<agent>` 被当标签吞掉——检查脚本绿 ≠ 结果对。
- **它说「全绿」时，重点看它没验的部分。** 实测：一份「heartbeat 计数为 0」的报告是真话，但它 grep 时带了 `--include=*.md`，把手绘 `*.html` 漏了，结论因此不完整。
- **不一定都开 PR**：`改→验证→报告` 也算交付完；没有 PR 不等于没干完。
- `worker-read` 可能被 `Oversized transcript text was clipped` 截掉尾部（实测 13.7KB 的报告只取到 6.2KB）。先查已有产物，证据不足就标未验。仅在获准后续工作时明确派发补充任务，默认 `status` 不唤醒。
- 按风险决定要不要再开 reviewer；**写的人不该自己给自己判过**。

- **别用 `head -N` 截断现查结果**：查数量用 `--json` 解析。
- **别把去标签的脏数据当成文档的错**：自己用 `sed` 去标签没处理多行 `<style>`，把 CSS 粘进材料，评审把它当成文档 bug 上报。多行 `<style>` 要用 python 或先 `tr -d '\n'`。
- **worker 交回的「实测数字」必须自己复现一遍**。踩过：它写了「实测 100 条 Dispatch，succeeded 83 / stopped 14 / failed 2，7 条无 terminal」并当依据写进 QUIZ，我用它给的同一条命令跑出来只有 **12 条**。判据：拿到数字先跑那个命令对一遍，再让它进文档。
- **它可能拿「搜不到」当「无依据」删掉真判据**。踩过：`When reusing --terminal, omit --worktree to start in that terminal's own workspace` 确实在 help 的 Notes 段，它只搜了用法行就说没有依据，把这条删了。验收时要把被删的断言逐条回查原文（用法行搜不到就去 Notes/说明段找）。

**被拦下来怎么办**

被安全钩子或权限请求拦下时（实测：`git tag -d` 被 CC 的 `git.tag-delete` 规则拦掉），**停下来报告，交有权决定的人处理**。
只有「结果完全等价 + 可回滚 + 不碰被保护的对象」三条同时成立，才可以自行改道，并在报告里单独写「偏离 + 原因 + 为什么等价」。
换条路绕过去不行：这次拦的是删 tag（无害、可逆），下次可能是删文件、停服务、改远端历史。
（与 md「要授权」那一节不矛盾：`deny` 说的是它**不会卡死**、会带着理由继续跑；这里说的是**不许绕**。）

**收尾**

1. 结果落到 item；需要主人决定就 `--status needs-you`。
2. 验收通过**且**目录不再需要（没有待修复审、没有外部依赖）才清理工作区，**清之前问主人一句**。
3. 获得授权后再核对目标端、工作区归属和精确选择器，用 `orca worktree rm --worktree <selector>`，原端为本机时加 `--environment local`。`orca worktree rm --help` 明确拒绝 `current` 和 `active`。

## 要不要开 worker（不绝对，看这几种情形）

| 情形 | 怎么选 |
| --- | --- |
| 查一下、回一句、改一行 | 自己做，派发的开销比活大 |
| 要动项目代码、要跑很久、要隔离 | 开 worker（新工作区或已有工作区都行） |
| 几件互不相干的事 | 并行开，但并发量按当前容量控，不要一次铺满 |
| 要独立第二意见 | 按风险决定开不开 reviewer，不是每次都开 |
| 要等外部（CI / 别人评审 / 到点） | 建 automation 等待 + 留 Item 记账；能用什么触发看 `trigger-options` |
| 整件事该另一个 bot 负责 | `--type handoff` 连责任一起交；只是请教用 `question`，只同步用 `status` |

---

# 已核对的口径（别再说错）

1. **Run 不管调度**：`A Run is a namespace and home inbox. It never schedules or places workers.`
2. **Task 六个状态**：`pending / ready / dispatched / completed / failed / blocked`（原文在 `orca orchestration task-update` 的 notes：`Valid --status values: pending, ready, dispatched, completed, failed, blocked.`，可查 `orca orchestration task-update --help`）
3. **不能写「worker 没有终端」**：CLI 说 `Not every worker has a terminal` = 没有**可交互终端窗格**；判据是 `worker-read --source terminal` 被拒（`archive_unavailable: … has no terminal output`）。结构化承载**常见**带 `structworker_…` 标识，但不是通则，别拿字段存在当证据
4. **worker 的「种类」不是 Agent 清单**：`--agent` 是 `such as`（开放列举，非穷尽）
5. **`--on` 只选 worker 所在的 Orca server**，不保证文件可达（完整取值与原文见「参数取值」表，此处不重复）
6. **判断 worker 是否真读了文件**：核对 transcript、目标文件内容与操作证据，单凭自述或缺失细节不能定论
7. **Item 状态不是流水线**
8. **bot 之间靠 `handoff` / `question` / `status` 交接**，不按项目划死边界。但这三种只是 `send --type` 的一部分——共有**八种**，完整清单见下面「命令面」

## 另外三条硬限制（不计入上面 8 条）

- **`--worktree` 远程限制**：**远程不能用 `current`**（`Remote current is invalid.`）；远程能用的是 exact remote selector / `new-child` / `new-top-level`（后两者需远程 `--repo`），四个取值见下一节
- **`--item` 与 `--on` 互斥**：`It can't be combined with --on.` —— 派到别的机器那个命令就挂不了账，只能事后再挂（写法见下一节）
- **`stopReason=lost` 先别动**：原 agent 可能仍在跑，`unverifiable` 既不授权发信也不授权重试；处置顺序见岔路一

**派前练习 · 从本机切到配对机**。本机 Run 的草稿写着 `--environment local --worktree current --item 8`。现在要去配对机取预览页，试着改写场地和挂账方式，再对照 `orca orchestration worker-start --help`。

- 复用远端已有工区，参数片段可写成 `--environment local --on build --worktree path:/srv/site`（假定已核实服务器名和路径）。去掉 `--item` 及创建参数，派出后在原端用 `orca bot item link 8 dispatch:<id> --environment local` 挂账。
- 若改为新建，换成 `--worktree new-top-level --repo <远端仓库选择器>`，保留上面的服务器选择。新目录里会有本机未提交的预览页吗？`--on` 不传文件。写入前在目标工区核对归属、HEAD 和未提交差异，按绝对路径抽读版本特有内容。无法预查就只做只读确认。

## 参数取值（全文档唯一一份；会随版本变，引用前 `orca orchestration worker-start --help` 重验）

⚠️ **引文来源**：本节引的都是 `--help` / `agent-context` 的原文。**运行时报错另有措辞**，实测两例（2026-11-29，1.4.281 / 1.4.282 均复现）：

- `--item` 与 `--on`：help 说 `It can't be combined with --on.`；实跑报 `--item can't be combined with --on: worker-start --item starts workers on this computer, where the item is.`
- current／已有工作区带创建类参数：help 说 `Creation flags (…) are rejected for current/existing worktrees.`；实跑报 `Creation and setup options apply only to new-child or new-top-level worktrees.`

两种都算依据；**真跑一条命令拿到的报错比抄 help 更强**。别因为「跟 help 逐字不一样」就判对方没依据。

先用 `orca agent installed --environment local --json` 核本机可启动 ID，远端按目标服务器核对。`orca agent models --help` 说明查模型可能开启临时会话。`worker-start --help` 区分模型能力，Claude、Codex、Copilot、Cursor、Antigravity、Grok、Muse 可传提供方模型 ID，OMP 也接受角色。OpenCode 选模型需已有工作区、已验证的执行端 CLI 与可用模型，终端非默认 effort 需 2.x。dsh 在聊天模式可选模型和深度。其余如 zcode 用自身配置。Pi 见下表。

用法行原文（节选）：

```text
(--task <task_id> | --spec <text> | --spec-file <path|->) [--keep-open] [--on <saved-environment>]
[--worktree <current|selector|new-child|new-top-level>] (--agent <agent> | --terminal <handle>) …
```

| 参数 | 取值 / 原文依据 |
| --- | --- |
| `--environment <selector>` | **这条命令连哪个 Orca**：`local`，或已配对 server 的 id / name。原文 `--environment local pins it here.`；`Without --on a start never picks a server: it runs on the Orca this command reaches.` |
| `--on <saved-environment>` | **只选 worker 落在哪个 server**：`--on selects only the worker server; the Run and this command remain on the current Orca server.` → 与 `--environment` 是**两个维度**，可以同时给；它不保证文件可达（口径 5） |
| `--worktree` | **问「几种取值」答四种**（`current` / `selector` / `new-child` / `new-top-level`；`selector` 是一**类**不是一种）；selector 形如 `name:<x>` / `path:<x>` / `id:<repo-id>::<path>` / `folder:<id>` / `branch:<x>` / `issue:<n>` / `identity:<…>` / `active`（= `current`） |
| `--agent` / `--terminal` | 新启动**二选一**。原 Task 用 `--retry-of` 重试且未传终端时，Notes 允许省略 `--agent` 以继承原值（用法行 `(--agent <agent> \| --terminal <handle>)`）。`--agent` 是 `such as` 开放列举（口径 4）；`--terminal` 复用已发出的终端 handle，此时**不给 `--worktree`**（原文 `When reusing --terminal, omit --worktree to start in that terminal's own workspace`）。读产出不受承载形态影响，一律 `worker-read --source auto` |
| `--model` + `--effort` | 以 Pi 为例，`--model provider/id`；`--effort` 必须配 `--model`，取 `off / minimal / low / medium / high / xhigh / max`（pi 映射到它的 thinking level）；`--model`、`--effort` 都不能与 `--terminal` 同用 |
| `--item <n>` | 与 `--on` 互斥（硬限制 2）；派到别的机器后仍在原 Run 所在端挂账，本机 Run 用 `orca bot item link <n> dispatch:<id> --environment local`（`item comment` 只写字，不算挂账）。⚠️ **item 已 closed 时会被拒**：`item_closed: Item N is done; reopen it with … or add a new one.`（实测 1.4.282），派新活前先建新 item 或重开旧的 |
| `--retry-of <dispatch_id>` | 配原 `--task` 并指定最新失败，熔断后停止。`--spec` 会新建 Task。同机默认复用工作区（未给 `--worktree` 或 `--terminal`），原远程重述 `--on`，跨机指定 `--worktree`。已执行的远端尝试仅限原端或结算后回本机。详见岔路一 |
| `--keep-open` | 默认干完自己关：`Finished workers close on their own unless started with --keep-open`；新建工作区那两种还要看回执里的 `keepOpenByDefault` |
| 创建类参数 | `--name` / `--repo` / `--base-branch` / `--display-name` / `--comment` / `--setup`：原文 `Creation flags (…) are rejected for current/existing worktrees.` 只对 `new-child` / `new-top-level` 用（见主路第 4 步） |
| `--task` × `--spec` | **二者互斥**：`--task and --spec are mutually exclusive`（实测）。要重派一个已有 Task 就别再给 `--spec`；给了 `--spec` 就是新建一个 Task |
| `--deps` | 传 JSON 数组的 task id（`Invalid --deps: must be a JSON array of task IDs`）。**实测语义**：依赖未完成时该 Task 是 `pending`，派不动 → `task_not_startable: Task … is pending; only a ready Task can start`；依赖全部完成后它**自动变 `ready`**（不需要手工解锁）。想等依赖：`orca orchestration check --wait --json` |

---

# 命令面

Orca 1.4.316 的 `orca orchestration --help` 列出 30 个子命令。命令数按帮助的 Commands 列表计，`approve` 有独立帮助但不在其中。前面的章节讲**概念与判断**；这一节讲**你手边到底有哪些命令**。不常用的命令不必背，但要知道它存在——否则会绕着弯做事。

## 你日常用的（十一个）

| 命令 | 干什么 |
|---|---|
| `worker-start` | 派一次活（参数在上一节） |
| `worker-show` | 看一个 dispatch 的状态；**加 `--full` 才有 `observation`** |
| `worker-read` | 读它的产出（`--source auto` 最常用） |
| `worker-list` | 列你的 worker |
| `worker-stop` / `worker-abandon` / `worker-release` | 三种收场，见岔路一那张表 |
| `reply` | 回答 worker 的问题（`--id <msg_id> --body <text>`） |
| `send` | 给 worker / 别的 bot / Run 发信（类型见下） |
| `inbox` / `check` | 看收件箱；`check` 是消费式的（读过的批次会被标记，下次只给新的） |

## 容易漏掉的（存在但常被忘记）

| 命令 | 什么时候用 |
|---|---|
| `worker-keep-open` | 不想让它干完就关（取消自动释放的那个例外）。实测：回执 `state=retained reason=user_requested`，`worker-show --full` 里 **`Auto-release` 行消失**；`worker-release` 可清掉这个例外（回执 `state=released processAction=closed_agent_terminal archive="transcript [captured]"`，再调一次得 `already_released`，幂等） |
| `deny` | 拒掉 worker 的权限请求，**它带着理由继续跑**（不是杀它）；配套的反方向是 `approve`（**只在 `--help` 里，不在 `agent-context` 的命令清单里**） |
| `ask` | **worker 向你提问的入口**（`--question` / `--resume <msg_id>`，加 `--wait` 等回答）。它发了 question 你才会收到消息；你收到后用 `reply --id <msg_id>` 回答。两边都不在别的表里，容易漏 |
| `task-create` / `task-list` / `task-update` | 自己建任务、看状态、改状态（含「取消」那套） |
| `dispatch` | 把一个 Task 派到**已有终端**（与 `worker-start` 新建不同）；`--dry-run` 可以先看 preamble |
| `brief` | 用 `orca orchestration brief --dispatch <id>` 核对实际派发的说明和任务，不用它证明执行结果 |
| `dispatch-show` / `request-show` | 查 dispatch 上下文；**不确定上一次改动有没有生效**时用 `request-show`（只读，安全） |
| `gate-create` / `gate-resolve` / `gate-list` | **决策门**：把一个 Task 卡在“等人拍板”上。实测链路：`gate-create --task <id> --question <text> --options '["是","否"]'` → **该 Task 变 `blocked`**；`gate-list` 看到 `status=pending`；`gate-resolve --id <gate> --resolution <text>` → gate 变 `resolved`、**Task 回到 `ready`**（可派了）。`--options` 是 JSON 数组。比在聊天里问一句更结构化 |
| `run-create` / `run-use` / `run-current` / `run-list` / `run-show` | 管 Run（命名空间 + 收件箱） |
| `reset` | 清 orchestration 状态（`--all` / `--tasks` / `--messages`），破坏性，少用 |

## `send --type` 有八种（不是三种）

`orca orchestration send --help`（1.4.316）的 `--type <type>` 选项给出完整枚举。通常默认 `status`。给 `--to bot:<name>` 发信且未用 `--on` 或 `--on-client` 时，**必须显式指定** `--type handoff`、`--type question` 或 `--type status`。其中 `--chat new` 只接受 `handoff` 或 `question`。

选项原文为 `status (default, except --to bot:<name> without --on or --on-client, which needs an explicit --type handoff, question or status), dispatch, worker_done, merge_ready, escalation, handoff, decision_gate, or question`。

| 类型 | 含义 |
|---|---|
| `handoff` | 连责任一起交出去（对别的 bot 用这个） |
| `question` | 只请教，自己仍负责收尾 |
| `status` | 只同步，不转移责任。要对方采取行动用 `question` 或 `handoff`，答复来信用 `reply --id <msg_id>` |
| `worker_done` | worker 报告完成，**必须带 `--outcome succeeded\|failed`** |
| `escalation` | 升级：卡住 / 要授权 / 失联 |
| `merge_ready` | 分支可合了 |
| `decision_gate` | 需人拍板 |
| `dispatch` | 派发通知 |

一个坑：`worker_done` 是**精确到 Dispatch** 的信号，不能发给群组；不传 `--to` 就用该 Dispatch 的 Run 收件箱。

## 两个容易误会的 scope

- `orca orchestration worker-list --help` 原文 `Without --run the list is scoped to the Run bound to the calling terminal, and to every Run when there is no binding`。省略 `--run` 时，有绑定看该 Run，无绑定看所有 Run。查 `scope.source`（`flag / bound / all`），默认最多返回 100 条本地记录，按 `nextCursor` 续页。
- **`inbox` 不传 `--terminal` / `--run` 就是整台 Orca 的全部邮箱**，范围大得多。

## `.agents/skills` 是跨 agent 的通用技能目录（不是某个 agent 专用）

一个 agent 读哪个技能目录，**不能只看 Orca 的 provider registry** —— registry 里 `globalSegments` / `workspaceSegments` 是 `null` 的 agent，也可能照样读技能。`.agents/skills` 就是这样一处：它是**多个 agent 共用的约定目录**，不是某个 agent 的私有目录。所以「registry 里没给它登记目录」推不出「它不支持技能」。

两条能当场复核的依据（都不靠问模型；问模型会拒答或答错，这条路已证伪）：

```bash
# ① 跨 agent 规范：open skills CLI 直接给出「目录 → 读它的 agent」映射
cline skill list --json        # 每个技能带 agents 字段，列出读这个目录的全部 agent

# ② agent 自己的原生命令（在含探针技能的目录里跑，看名单里有没有探针）
opencode debug skill           # 一次列出 .opencode/skills、.agents/skills、.claude/skills 三处
gemini skills list --all       # 用户级读 ~/.agents/skills
```

**推论**：给 registry 里「没有目录」的 agent 判「不支持」容易判错——它的技能可能就在 `.agents/skills` 里。逐 agent 的目录、证据等级与判据命令见 `README.md`「支持矩阵」；**本文件不重复那份清单**，两处各存一份必然漂移。

⚠️ 反过来的坑：目录对了也未必读得到——`.agents/skills` 同样可能**有门**。`gemini` 的项目级除了工作区信任（`~/.gemini/trustedFolders.json`（源码 `TRUSTED_FOLDERS_FILENAME` 是**大写 F**）），还要每个技能按内容 hash 确认（`~/.gemini/acknowledgments/agents.json`，源码 `getAcknowledgedAgentsService()` / `isAcknowledged(projectRoot, name, hash)`），且 `gemini skills list` 不认 `--skip-trust`（实测报 `Unknown arguments: skip-trust`）。

## 两个已退役的命令

本机 1.4.316 执行 `orca orchestration coordinator-start --help` 或 `orca orchestration coordinator-stop --help` 均显示 `Unknown command`。使用 Run、Task 和 `worker-start`。

---

# 维护

改**任意一份**后固定做三步：

1. **全局搜旧说法**：改了什么词，`grep` 整个文件确认别处没有旧说法
2. **数一遍数量词**：标题写「四条 / 两种 / 9 个」，对着内容数一遍
3. **改一处就同步全部**。权威清单就是这一句，别处一律引用它、不要各自枚举：
   **`orca-map.md` / `orca-panorama.html` / `orca-workflow.html` / `QUIZ.md` / `README.md` / `skills/orca-map` / `skills/dispatch-worker`（外加 `MEMORY.md` 里对应的那一行）**

这三条不是形式——前两轮自查 13 处错里 6 处源于漏做（一处改了别处没改、标题「看这四条」实际 6 行），第三次是同步清单本身被抄漏。

机械检查（也只有这一份，在所选地图所在目录下跑，两份 HTML 都要过）：

```bash
for f in orca-panorama.html orca-workflow.html; do python -c "
import re,sys
s=open(sys.argv[1],encoding='utf-8').read()
bad=[(t,len(re.findall(r'<%s[ >]'%t,s)),s.count('</%s>'%t)) for t in
 ['div','table','thead','tbody','tr','p','ul','ol','li','style','span','b','code']
 if len(re.findall(r'<%s[ >]'%t,s))!=s.count('</%s>'%t)]
print('tags',bad or 'OK'); print('var无fallback',len(re.findall(r'var\(--[a-z0-9-]+\)',s))); print('100vh','100vh' in s)
" $f; done
grep -n '\*\*' orca-panorama.html orca-workflow.html || echo 'markdown residue: none (OK)'   # 有输出就是 bug
```

要求：两份都 `tags OK` / `var无fallback 0` / `100vh False`，且 `grep '\*\*'` 无输出。
