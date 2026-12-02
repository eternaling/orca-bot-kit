# Orca 地图（Markdown 版 · 定版 2026-11-29）

**这份是唯一事实来源。** 两份 HTML（`orca-panorama.html` / `orca-workflow.html`）是它的浏览版，
`QUIZ.md` 和 `README.md` 引用它，`skills/orca-map` 与 `skills/dispatch-worker` 只留指针——
**口径详文、参数取值、维护清单都只在本文件此处一份**，别处不存第二份（存过，然后漂移了）。

事实基准：本机 local，2026-11-29 核对。**瞬时值一律现查，文档里不存这些数字**（存下来就会过期，而且没人会回头改）：

```bash
orca bot list          # bot 个数
orca repo list         # 行数；里面有一行是 ~ 家目录，不算代码项目
orca automations list  # automation 个数
```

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
| **Run** | 命名空间 + 收件箱。自己不调度、不挑机器。不绑 Run 时 `worker-start` 会自己建一个。 |
| **Task** | 要做的事。状态：`pending / ready / dispatched / completed / failed / blocked`。 |
| **Dispatch** | 一次派发的记录（`ctx_…`）。同一个 Task 可以重试多次、有好几个 dispatch。它的 `state` **至少五值**：`ready` / `succeeded` / `failed` / `stopped` / **`abandoned`**（2026-11-29 在 1.4.281 与 1.4.282 实测到 `abandoned`，官方未公布完整枚举，以实测为准；**与 Task 六态不是一套**，见参数取值与自测第 17 题） |
| **Worker** | 受监督的执行实例，由某个 Agent 启动。 |

**Worker ≠ Agent。** Worker 是执行实例，Agent 是启动它的执行程序：`pi / claude / codex / cursor / antigravity / muse / zcode / opencode / opencode2`。所谓「worker 分好几种」，其实是 Agent 类型不同，加上承载形态不同。
⚠️ 但 CLI 原文的列举里**没有 `pi`**：`--agent takes an Orca agent id enabled on the worker server, such as claude, codex, cursor, antigravity, muse, zcode, opencode, or opencode2.` —— 它是 `such as` 的**开放列举（非穷尽）**，`pi` 是本机实测在用的（本仓库所有 worker 都是 pi）。别把 `pi` 当成「原文里有」，也不要说成「不存在」。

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
- **`--worktree current` = 发起它的 bot 的 folder 工作区**（实测：`workspace=folder:49c56bbf…`，即 `C:\Users\night\.orca\bots\local-bot`），**不会新建工作区**。⚠️ **写手别用**——那里是 bot 自己的家目录（SOUL / MEMORY / 技能全在里面），只适合只读活。
- **有目标项目就用 `--worktree new-top-level --repo <项目>`**：建完 `workspaceLineage` 与 `show --json` 里的 `parent` 对象**都是 `null`**（2026-11-29 实测），工作区**直接归项目**，侧标「项目」下看得到；用 `new-child` 则挂到发起它的 bot 的 folder 下，**只在 Bots 里出现**（2026-11-30 补测：`workspaceLineage.parentWorkspaceKey="folder:<bot folder id>"`，`parent` 对象是 `{state:"known",selector:"folder:<…>"}`）。
- **「到底挂到哪」的唯一可用判据（2026-11-30 实测，1.4.282）**：`orca worktree show --worktree "path:<工区>" --json` 看 **`workspaceLineage.parentWorkspaceKey`** —— `null` = 归项目（或已脱开）、`folder:<…>` = 挂在 bot folder 下、`worktree:<…>` = 挂在某个 git 工区下。**`repoId` / `projectId` 只说明代码从哪个仓库来，不代表分组**；**`parentWorktreeId` 与 `lineage` 在 folder 场景下恒为 `null`**（实测：从 bot 家目录建、带不带 `--no-parent` 都一样），拿它们当判据会把「挂在 bot 下」判成「归属正确」——这正是 issue #2 的根源。本机没装 `jq` 也不影响：`show … --json` 直接肉眼找 `parentWorkspaceKey` 那一行即可。
- **两者的代价不一样，实测**：归项目的活**不会**出现在 bot 侧 `orca bot work list` 的 `workspaces` 栏（那栏是 lineage 驱动的）；worker 记录（`items`，含工作区名、dispatchId、PR）**不受影响**。所以「项目的活」用 `new-top-level`、「自己的活」用 `new-child`，按**归属**选，不按习惯。
- ⚠️ `orca worktree create … --no-parent` **不会**脱开 folder lineage（实测建完仍带 `parent: folder:<bot>`，尽管它 help 写着 `independent of the current context`）；要真正脱开，用 `worker-start` 的 `new-top-level`。
- ⚠️ **判断血缘别用 `orca worktree list`** —— 它**不返回** `workspaceLineage` 字段（`worktree list --json` 的每条记录里根本没这个 key，不是 `null`），`--no-parent` 与否都看不到，会导出「已脱开」的假结论；要用 `orca worktree show --json` 看 **`workspaceLineage.parentWorkspaceKey`**（不是 `parentWorktreeId`——它在 folder 场景下恒为 `null`，见上一条）。（2026-11-30 实测，1.4.282）同类的第二个坑：`orca worktree create` 的**回执**里 `workspaceLineage` 也可能是 `null`（同一个工区，回执 null、`show --json` 里却是 `folder:…`），所以回执同样不能拿来判血缘，一律回头 `show` 复核。
- **`under bot <名>` 是血缘标签，不是「归谁」（2026-11-30 核）**：`orca worktree ps` 表头那一截由 `out/cli/workspaces/worktree-ps-format.js` 的 `formatRow` 算出，两个分支的字符串原文是 `home of bot ${row.bot}` 与 `under bot ${row.bot}`（`const owner = row.botHome ? … : row.bot ? … : null;`）；`row.bot` 由 `out/main/chunks/runtime-worktree-ps-summaries-*.js` 的 `d(n,r)` 沿 `getAllWorkspaceLineage()`（**folder 血缘**）上溯到某个 bot 家目录得出，**完全不看 `parentWorktreeId`**（函数体里没有这个字段）。所以表头的 `repo` 字段**只说明这段代码来自哪个仓库**（例如 `orca-bot-kit`），**不能用来判断「挂在项目下还是 bot folder 下」**；`under bot <名>` 只说明这段 folder 血缘追到了某个 bot 家目录 —— 判归属看 `workspaceLineage.parentWorkspaceKey`（见上一条），别拿 `repo` 字段或 `parentWorktreeId` 当判据（issue #2 里就是照这句 `repo` 字段判成「归属正确」的）。
- ⚠️ **同一条记录里还有个长得像、但不是同一个东西的 `under <父>` 行**：它来自同文件 `lineageLines()` 的 `under ${parent}`，`parent` 取 `names.get(row.parentWorktreeId)`，显示的是**直接父工作区的显示名**（项目主工作区显示名就叫 `master`，分支 `master`）。所以改挂之后：`under bot …` 是**消失**，`under master` 是**新出现**，不是同一个标签换了名字。
- **从 folder 发起 → 只记 folder 血缘，是设计不是漏设**：`out/main/chunks/worker-start-method-*.js` 的 `Hn()` 里两条分支互斥 —— folder 发起方只带 `parentFolderWorkspace:ne.n(i.folderWorkspaceId)`（写进 `workspaceLineage`），只有从 **git worktree** 发起才带 `parentWorktreeId:a.id`。`Hn()` 开头的 `if(i?.type==='folder'){…}` 直接把 folder 情形拦下返回，所以从 bot 家目录起 `new-child` **必然** under bot，不是某处忘了赋值。现场形态：`workspaceLineage={parentWorkspaceKey:"folder:<bot home id>",origin:"orchestration",capture:{source:"orchestration-context",confidence:"explicit"}}`。
- **已经存在的活挂错了可以改挂，改完 `under bot` 真的会消失（2026-11-30 实测，Orca 1.4.282）**：`orca worktree set --worktree "<工区完整 id>" --parent-worktree "<项目主工区完整 id>"`。同一工区前→后对照：`parentWorktreeId` 从 `null` 变成 `74ffa0e0-…::D:/night/github/orca-bot-kit`；`workspaceLineage.parentWorkspaceKey` 从 `folder:49c56bbf-…` 变成 `worktree:74ffa0e0-…::D:/night/github/orca-bot-kit`；`worktree ps` 表头 `… · under bot local bot` 变成没有 `under bot`，并新起一行 `under master`。现场可验：`burbot` 那个工区现在就是这个状态（ps 里 `parent: id:74ffa0e0-…::D:/night/github/orca-bot-kit` + `under master`）。
- **`worktree set --no-parent` 能真正脱开（2026-11-30 实测）**：`set` 改的是**已有**记录，不是建时推断。实测从一个 `parent=folder:49c56bbf-…` 的工区（ps 带 `· under bot local bot` 与 `parent: folder:49c56bbf-…`）执行 `--no-parent` 后：`parentWorktreeId=null`、`workspaceLineage=null`，两行一起消失。源码侧对应 store 的 `removeWorktreeLineage`，它同时删两条：`delete t.worktreeLineageById[e.id],delete t.workspaceLineageByChildKey[R.s(e.id)]` —— 所以 **folder 血缘也一并清掉**（`removeWorktreeLineage` 在打包的 `resources/app.asar` 里，可 `grep -o 'removeWorktreeLineage(e){[^}]*}' "…/orca/resources/app.asar"` 核）。
- ⚠️ **上面那条 `worktree create … --no-parent` 与这条 `set --no-parent` 不是同一件事（2026-11-30 实测，1.4.282）**：`create` 是**建时**、`set` 是**事后改**记录。**实测规则：从 Orca 的终端（调用方锚在某个工作区）发起 `create --no-parent`，照样记父级血缘、`--no-parent` 不起作用。** 同一命令只换 cwd 三处发起（`C:\Users\night\.orca\bots\local-bot`、`D:\night\github\orca-bot-kit`、`/tmp`），`show --json` 都得到 `workspaceLineage.parentWorkspaceKey=folder:49c56bbf-…`、`capture.source=orchestration-context`；另有一组「锚在 folder 上的终端 + cwd 指到无关目录 `C:\tmp-orca-probe`」的对照，同样记 folder 血缘。**要真正脱开，用 `worktree set --no-parent`（事后改，实测有效）或 `worker-start --worktree new-top-level`。** 边界未核：本 worker 的 shell 同样在 Orca 里、也有 14 个 `ORCA_*`，从 bot 家目录发起 `create --no-parent` 却一条血缘都不写 —— 这一差别的原因没查证。另：`create` 的 `--no-parent` 与显式父级互斥，schema 原文 `Choose either one parent selector or --no-parent.`
- ⚠️ **为什么 `--no-parent` 会被绕过：未核，别断言。** 已知只有一条：CLI 侧 `inferParent = !explicitParentWorktree && !explicitParentWorkspace && !noParent`、`inferredParent: envParentWorkspace`（`out/cli/workspaces/worktree.js`），`--no-parent` 时这条路是空的；而实测仍写了血缘，说明另有写入路径（`worktree-create-params` 里的 `callerTerminalHandle`，来源枚举含 `terminal-context` / `orchestration-context`），**该路径未查证**。所以两个反向判据都不成立：**别用「有没有 `ORCA_*` 变量」判断**（反例：worker shell 有 14 个仍不记），**也别用「cwd 在哪」判断**（三种 cwd 结果一致）。
- **`new-child` 从「已提交的」分支切出，看不到主检出里未提交的改动**（实测：主检出改了 4 个文件，新工作区读到的还是上一个提交）。所以「攒着改动不发版」期间派活改仓库，worker 会在**旧内容**上工作 —— 派之前要么先提交，要么在 spec 里写明「你看到的是 X 版本，不是最新」。
- ⚠️ **只 commit 不够：本地已提交但没 push 的提交，worker 一样可能看不到（2026-11-30 实测）**。`worker-start --repo <项目> --worktree new-top-level` 默认从 **`origin/<base>`** 切工作区，不是从你本地 `master`；实测：本地 master 在 `7d5cee4`，`origin/master` 停在 `0cf1cf2`，新工作区拿到的是 `0cf1cf2`（包版本 4.0.1），v4.1/v4.2 的改动一概不在。判据：开活后让 worker 报 `git log --oneline -1` 与 `cat VERSION`，对不上就说明基线错了。两种解法：①先 `git push`（最稳）；②显式 `--base-branch master`（要确认目标端确实有这个 ref）。**spec 里点名「HEAD = <sha>」并不能解决** —— 它读不到那个 sha。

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
| 3 | Bot | **派发前先确认对方够得到料** | `--on` 选的是 worker 所在的 Orca server，Run 和发起命令仍在当前 server；**不保证它读得到另一台机器上的目录** |
| 4 | Bot | 写 spec 并派发 | 范围、不可动的东西、验收证据、交付格式；模型用 `--model provider/id` + `--effort off…max`；目标是 `current` 或已有工作区时**不带** `--name/--repo/--base-branch/--display-name/--comment/--setup`（会被拒）；`--item` **不能与** `--on` 同用 |
| 5 | Worker | 在**选定的**工作区里干（新建 / 已有 / current 都可能）：改 → 验证 → 报告 | 不一定都开 PR；一个工作区一个写手；多人协作先划清文件所有权 |
| 6 | Bot | 不等轮询：靠 Orca 通知，但要分清四种结局 | **成功 → 第 7 步**；**其余三种**（失败 / 等人类回答或要授权 / 能力不符）分别走三条岔路（“等人类回答”与“要授权”两类都在岔路二，但处置不同：前者是 `reply`，后者是 `deny` / `approve`） |
| 7 | Bot | 验收：看实际改动 + 测试证据 + 剩余事项 | 按风险决定要不要 reviewer；验收不过就带着问题回第 4 步重派——但注意**改了 spec 就是新建 Task**（不是重试），别把同一件事拆成两条账 |
| 8 | **你** | 看结论 + 拍板；点头之后才清理场地 | `orca worktree rm` 由 bot 执行，你只管点头 |

真实案例：读本机两份 HTML → 选执行方式 → 先确认它读得到 → 派发 → 验收 → 清理。**第一次就是第 3 步没验，白跑三次**（一次自称无权限照写、两次承载被关掉）。

## 三条岔路

### 岔路一：失败 / 卡死

检查 Dispatch 的状态与原因，再决定（注意：`worker-show` 里的 `state` 是 **Dispatch** 的状态：`ready` / `succeeded` / `failed` / `stopped` / **`abandoned`**（实测至少这五个），**不是** Task 的六态）：

- `state=abandoned`：是「已放弃」的栅栏，**不是「已停」** —— 进程可能还活着，而且之后 `worker-stop` / `worker-release` 都是 no-op（见下面那张表的实测）。不要把它当成 stopped 处理。

- **`stopReason=lost` / liveness `unverifiable`：先别动。** 原 agent 可能仍在跑，此时**既不授权发信也不授权重试**，先 `worker-show` 判断，不确定就报告不确定
  - 原文出处提醒（2026-11-29 实测）：`stopReason` 在 `orca orchestration <子命令> --help` 与 `orca agent-context --json` 里**零命中**，只在 **`orca skills get orchestration`** 的 notes 里（`An escalation with stopReason means the worker stopped without …`）。别因为前两处搜不到就说「无依据」，也别把字段名当成能直接查的东西。
- `state=failed` 或 `stopReason=exited`：进程退出已确认 → 看原因 → 需要就 `worker-stop`，再按下一条重试
- ⚠️ **`--full` 的 `Progress:` 行不是进度判据。** 它只在你用 `task-update --note` 写过时才有（原文 `--note (<= 500 chars, active workers only, omit --id) records passive progress on your active Dispatch without changing status`），对应 JSON 的 `progressNote` / `progressUpdatedAt`，**原地覆盖只留最后一条、不自动写、不累积**（实测：全机 276 条 dispatch 里只有 1 条有它）。判断干到哪一步看 `stage` / `state` / `Agent liveness` / `Next action` / `Attention`，活着的再加 `activity` / `lastActivity`；要细到「正在做什么」只能读终端（`worker-read`）。
- **重试 ≠ 复制**：`--retry-of` 配 `--task <失败的那个>`。**位置不继承**（`--on` / `--worktree` 要重述），但 **`--agent` 不用重述**（默认从被重试的 Dispatch 继承），**`--model` / `--effort` 在两者都不传时作为一个整体继承**。原文：`does not inherit placement; repeat the intended --on/worktree choices (without --terminal, --agent defaults from the retried Dispatch, and --model/--effort carry over as a unit when neither is passed and supported on the retry target)`。⚠️ 重试**远程拥有的** Dispatch 时只保留 `--agent`，**不保留 model/effort**（原文 `Retrying a remote-owned Dispatch here keeps only --agent, not --model or --effort`）。重试关系会记在新 dispatch 的 `retryOfDispatchId` 字段上（`--json --full` 可见），可以用它核「这是不是真的重试」
- **改了 spec，就是新建一个 Task，不算重试**（CLI：`--spec creates a new one`）→ 只有两条路：**要么放弃重试链按新 Task 派，要么不动 spec 去重试**
- 三条兜底：**换 agent / 换机器 / 自己接手**

**`worker-stop` 与 `worker-abandon` 不是一回事**：

| | 行为 |
|---|---|
| `worker-stop --dispatch <id>` | 真的停：关它的 agent 终端（`closed_agent_terminal`）、连同它启动的 helper 一起停；**从不删工作区** |
| `worker-abandon --dispatch <id>` | **只隔离、不碰进程**：原文 `Retains all possibly-live resources and performs no process or filesystem action.`，官方 summary 是 `Fence a worker without claiming its process stopped`。用在「我不确定它是不是还活着」的场合 |
| `worker-release --dispatch <id>` | 只对 **settled** 的 worker 有效（usage `Release the terminal of one settled supervised worker`）：只关那个 coordinator 自己开的终端，可重复调（幂等） |

⚠️ **2026-11-29 实测（1.4.281 / 1.4.282 均复现）：`abandon` 是单向的，事后没 CLI 出口能停它。**

派一个正常干活的 worker → 中途 `worker-abandon` → 回执 `processAction=none` + `warning="Possibly-live resources were retained; no process was stopped or deleted."`，然后：

- transcript 在 35 秒内 **15,017 → 20,831 字节**，`liveness` 仍是 `live` → **进程真的没停**（kit 的原文准确）
- 再 `worker-stop` → `state=abandoned alreadySettled=true processAction=none`，**什么也没做**，`liveness` 依旧 `live`
- 再 `worker-release`（两次）→ `state=retained reason=identity_unproven processAction=none`，**也是空操作**
- `orca terminal close --terminal <它的 handle>` → 被拒：`is a chat worker, not a terminal`（structured 承载关不掉）

**所以：abandon 只适用于「我现在不想再跟它说话」，不适用于「把活收掉」。要真停，必须在 settle 之前就 `worker-stop` —— 先 abandon 就晚了。** 另外 `worker-list` 的文本视图确实会显示 attention（实测该 worker 那行带 `attention=failure,interruption`）。

**要取消一个 Task**（想真取消的，不要等它跑完）：先 `worker-stop` 把 worker 真停掉（**不要用 `worker-abandon` 代替** —— 它不碰进程，而且事后 `stop`/`release` 都变成 no-op，见下面那张表），再 `task-update --id <task> --status failed --result cancelled`；以后想重做，`worker-start --retry-of` 会重开它（CLI 原文就给了这个顺序）。

**停掉之后还能读已产出的部分**：`worker-stop` 只关 agent 终端（回执 `processAction=closed_agent_terminal`）、**从不删工作区**；`worker-read --source auto` 仍能拿到中断前的内容（实测 25.7KB 可用，会附带 `Oversized transcript text was clipped` 警告并给一个 continuation cursor）。

**不盲目重启。** 回到主路第 3–4 步，或直接收口。

### 岔路二：等你确认 / 要授权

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

- **最硬的证据是 transcript 自述**（`orca orchestration worker-read --dispatch <id> --source transcript` 能看到它原话）
- 「要求它引用只有读过才知道的细节」是**降级判据**——引不出只说明它没给可验证证据，不能反过来当成「肯定没读」
- 这**不是 Orca 放错机器**：出事的 workspace 都是本机 bot home，问题是 worker 自我误判能力后仍然交付
- 处置：停掉，改派能碰到料的 agent/机器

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
2. **Task 六个状态**：`pending / ready / dispatched / completed / failed / blocked`（原文在 `orca orchestration task-update` 的 notes：`Valid --status values: pending, ready, dispatched, completed, failed, blocked.`——`--help` 里只写占位符，所以别拿 help 当依据）
3. **不能写「worker 没有终端」**：CLI 说 `Not every worker has a terminal` = 没有**可交互终端窗格**；判据是 `worker-read --source terminal` 被拒（`archive_unavailable: … has no terminal output`）。结构化承载**常见**带 `structworker_…` 标识，但不是通则，别拿字段存在当证据
4. **worker 的「种类」不是 Agent 清单**：`--agent` 是 `such as`（开放列举，非穷尽）
5. **`--on` 只选 worker 所在的 Orca server**，不保证文件可达（完整取值与原文见「参数取值」表，此处不重复）
6. **判断 worker 是否真读了文件**：硬证据是 transcript 原话，不是「引不出细节」
7. **Item 状态不是流水线**
8. **bot 之间靠 `handoff` / `question` / `status` 交接**，不按项目划死边界。但这三种只是 `send --type` 的一部分——共有**八种**，完整清单见下面「命令面」

## 另外三条硬限制（不计入上面 8 条）

- **`--worktree` 远程限制**：**远程不能用 `current`**（`Remote current is invalid.`）；远程能用的是 exact remote selector / `new-child` / `new-top-level`（后两者需远程 `--repo`），四个取值见下一节
- **`--item` 与 `--on` 互斥**：`It can't be combined with --on.` —— 派到别的机器那个命令就挂不了账，只能事后再挂（写法见下一节）
- **`stopReason=lost` 先别动**：原 agent 可能仍在跑，`unverifiable` 既不授权发信也不授权重试；处置顺序见岔路一

## 参数取值（全文档唯一一份；会随版本变，引用前 `orca orchestration worker-start --help` 重验）

⚠️ **引文来源**：本节引的都是 `--help` / `agent-context` 的原文。**运行时报错另有措辞**，实测两例（2026-11-29，1.4.281 / 1.4.282 均复现）：

- `--item` 与 `--on`：help 说 `It can't be combined with --on.`；实跑报 `--item can't be combined with --on: worker-start --item starts workers on this computer, where the item is.`
- current／已有工作区带创建类参数：help 说 `Creation flags (…) are rejected for current/existing worktrees.`；实跑报 `Creation and setup options apply only to new-child or new-top-level worktrees.`

两种都算依据；**真跑一条命令拿到的报错比抄 help 更强**。别因为「跟 help 逐字不一样」就判对方没依据。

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
| `--agent` / `--terminal` | **二选一**（用法行 `(--agent <agent> \| --terminal <handle>)`）。`--agent` 是 `such as` 开放列举（口径 4）；`--terminal` 复用已发出的终端 handle，此时**不给 `--worktree`**（原文 `When reusing --terminal, omit --worktree to start in that terminal's own workspace`）。读产出不受承载形态影响，一律 `worker-read --source auto` |
| `--model` + `--effort` | `--model provider/id`；`--effort` 必须配 `--model`，取 `off / minimal / low / medium / high / xhigh / max`（pi 映射到它的 thinking level）；`--model`、`--effort` 都不能与 `--terminal` 同用 |
| `--item <n>` | 与 `--on` 互斥（硬限制 2）；派到别的机器就事后再挂：`orca bot item link <n> dispatch:<id>`（`item comment` 只写字，不算挂账）。⚠️ **item 已 closed 时会被拒**：`item_closed: Item N is done; reopen it with … or add a new one.`（实测 1.4.282），派新活前先建新 item 或重开旧的 |
| `--retry-of <dispatch_id>` | 必须配 `--task <失败的那个>`（原文 `--retry-of needs --task naming the failed Task`）；`--spec` 会新建 Task、位置不继承，处置在岔路一 |
| `--keep-open` | 默认干完自己关：`Finished workers close on their own unless started with --keep-open`；新建工作区那两种还要看回执里的 `keepOpenByDefault` |
| 创建类参数 | `--name` / `--repo` / `--base-branch` / `--display-name` / `--comment` / `--setup`：原文 `Creation flags (…) are rejected for current/existing worktrees.` 只对 `new-child` / `new-top-level` 用（见主路第 4 步） |
| `--task` × `--spec` | **二者互斥**：`--task and --spec are mutually exclusive`（实测）。要重派一个已有 Task 就别再给 `--spec`；给了 `--spec` 就是新建一个 Task |
| `--deps` | 传 JSON 数组的 task id（`Invalid --deps: must be a JSON array of task IDs`）。**实测语义**：依赖未完成时该 Task 是 `pending`，派不动 → `task_not_startable: Task … is pending; only a ready Task can start`；依赖全部完成后它**自动变 `ready`**（不需要手工解锁）。想等依赖：`orca orchestration check --wait --json` |

---

# 命令面（Orca 1.4.282 实测：`orca orchestration` 31 个子命令）

前面的章节讲**概念与判断**；这一节讲**你手边到底有哪些命令**。不常用的命令不必背，但要知道它存在——否则会绕着弯做事。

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
| `dispatch-show` / `request-show` | 查 dispatch 上下文；**不确定上一次改动有没有生效**时用 `request-show`（只读，安全） |
| `gate-create` / `gate-resolve` / `gate-list` | **决策门**：把一个 Task 卡在“等人拍板”上。实测链路：`gate-create --task <id> --question <text> --options '["是","否"]'` → **该 Task 变 `blocked`**；`gate-list` 看到 `status=pending`；`gate-resolve --id <gate> --resolution <text>` → gate 变 `resolved`、**Task 回到 `ready`**（可派了）。`--options` 是 JSON 数组。比在聊天里问一句更结构化 |
| `run-create` / `run-use` / `run-current` / `run-list` / `run-show` | 管 Run（命名空间 + 收件箱） |
| `reset` | 清 orchestration 状态（`--all` / `--tasks` / `--messages`），破坏性，少用 |

## `send --type` 有八种（不是三种）

原文：`Valid --type values: status, dispatch, worker_done, merge_ready, escalation, handoff, decision_gate, question.`

| 类型 | 含义 |
|---|---|
| `handoff` | 连责任一起交出去（对别的 bot 用这个） |
| `question` | 只请教，自己仍负责收尾 |
| `status` | 只同步，不转移责任 |
| `worker_done` | worker 报告完成，**必须带 `--outcome succeeded\|failed`** |
| `escalation` | 升级：卡住 / 要授权 / 失联 |
| `merge_ready` | 分支可合了 |
| `decision_gate` | 需人拍板 |
| `dispatch` | 派发通知 |

一个坑：`worker_done` 是**精确到 Dispatch** 的信号，不能发给群组；不传 `--to` 就用该 Dispatch 的 Run 收件箱。

## 两个容易误会的 scope

- **`worker-list` 默认只看当前绑定的 Run**（原文 `Without --run the list is scoped to the Run bound to the calling terminal`），最多 100 条。所以「我只有 12 个 worker」很可能只是这个 Run 里 12 个。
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

`coordinator-start` / `coordinator-stop` **不再有副作用**，调用只会返回一句提示（“改用 Run / Task / worker-start 那套基元”）。看到别人（或旧文档）叫你用它们，直接跳过。

---

# 维护

改**任意一份**后固定做三步：

1. **全局搜旧说法**：改了什么词，`grep` 整个文件确认别处没有旧说法
2. **数一遍数量词**：标题写「四条 / 两种 / 9 个」，对着内容数一遍
3. **改一处就同步全部**。权威清单就是这一句，别处一律引用它、不要各自枚举：
   **`orca-map.md` / `orca-panorama.html` / `orca-workflow.html` / `QUIZ.md` / `README.md` / `skills/orca-map` / `skills/dispatch-worker`（外加 `MEMORY.md` 里对应的那一行）**

这三条不是形式——前两轮自查 13 处错里 6 处源于漏做（一处改了别处没改、标题「看这四条」实际 6 行），第三次是同步清单本身被抄漏。

机械检查（也只有这一份，在 `~/.orca/docs/orca-map` 下跑，两份 HTML 都要过）：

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
