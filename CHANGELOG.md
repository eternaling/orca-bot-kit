# Changelog

记「改了什么说法、为什么」。措辞微调不用记，**结论变了必须记**。

版本号见根目录 `VERSION`。**规矩：尽量少动第一位，多用后两位。** 大部分变更谈 MINOR / PATCH；`X.0.0` 只给“用起来就不一样了”的变更。

| 位 | 什么情况升 | 例子 |
|---|---|---|
| **MAJOR** `X.0.0` | **用法/文件清单/安装方式不兼容**，或整份文档结构重写——**旧版的「怎么装、怎么用」不再成立** | 安装从三样变四样、docs 从四份变五份、目录结构大改 |
| **MINOR** `X.Y.0` | **判据被推翻或重写**、新增判据、新增命令覆盖、新增题目——内容变了，但**装法与用法不变** | 「`lost` 就该重试」→「`lost` 先别动」；`agentWait` → `attention`；补「命令面」21 个命令；QUIZ 20→23 题 |
| **PATCH** `X.Y.Z` | 错字、措辞、同步修正、出处补齐、规则本身的文字调整——**结论不变** | 补 CHANGELOG；补 Task 六态原文出处 |

> **判据被推翻不再是 MAJOR 的理由**（自 v4.0.1 起）。理由：知识包的判据天天可能被实测推翻，按旧规则一天就能跑到 5.0.0，版本号会失去信息量；而读的人真正会去看的是 **CHANGELOG 的小标题与条目**，不是那个数字。v4.0.0 是旧规则下的最后一次（本应是 3.1.0，已发布不改）。

发版时按[维护说明](README.md#维护)先同步版本节、`VERSION` 和 README 两处包号，再运行 `node scripts/build-html.js`、`bash scripts/check.sh`、相关回归与本机 `bash scripts/drift.sh`。核实最终提交和待发布标签后再发布。未发布条目只记录所在树的改动。

**事实基准会过期**：文档里的判据最后一次逐条核过的是 **Orca 1.4.282**（当前对账版本见 `orca-baseline.txt`；1.4.281 → 1.4.282 只对账、判据未变）。Orca 升级后，
涉及 CLI 行为的判据要重新核一遍再决定升哪一位——升级本身不算版本变更，判据变了才算。

---

## v5.0.1 · 2026-12-22 · 兼容 Windows 项目技能根链接

- Windows 安装、更新与 `-Check` 识别直接指向本 bot 真实 `skills` 的项目根 junction，解决逐项入口被合并后误报重解析点的问题。只通过真实路径写入和回退，继续拒绝用户级根链接、错链和嵌套跳转。
- 补充隔离回归，覆盖缺件补齐、重复安装、升级、备份和失败回退，验证原链接及无关技能保持不变。
- CLI 对账从 Orca 1.4.316 更新到 1.4.318。21 条原文、所选限定语与示例选项名均匹配。编排帮助、`agent-context --json` 与地图列出的 30 个子命令一致。
- 本机核对 44 个 Provider、启动 ID、社区 CLI 键和补充扫描根，安装策略不变。用 `--dry-run` 复核 CodeBuddy 默认、自定义与项目路径，未验证新会话加载。全面核对基准仍为 Orca 1.4.282。

## v5.0.0 · 2026-12-21 · 按场景查地图，迁移文档清单和 omp 入口

上一个正式标签是 v4.5.0。4.6.0 是未单独打标签的开发版本，改动并入本版。这里的日期记录版本整理时间，发布状态以仓库标签及其提交为准。

**两处不兼容改动决定升主版本。**

- 文档目录从五份文档扩为五份文档加 `read-map.py`。旧手装清单缺提取工具，新版 `-Check` 会报缺失。两个技能按场景索引同一份地图，缺 Python 时仍能直接读全文。
- omp 从可选用户级 `~/.omp/agent/skills/` 改为项目级 `<bot>/.omp/skills/`。旧入口不会自动迁移、清理或纳入新版核验。链接可能随源更新，独立副本可能过期，加载优先级未验证。

**从两个旧版本升级**请按[备份、核验与回退步骤](README.md#更新已经装过的-bot)操作。核实目标提交，备份共享地图与各 bot 的内容、入口、配置。Windows 更新需 PowerShell 5.1 或 7、Git Bash、Python 3 和 Node.js。用目标包的 `update.ps1` 先 `-Check`，仅预期差异才 `-NoPull`，最后再 `-Check`。沿用相同的绝对 `-DocsDir`，pi 未授权或使用自定义配置时全程加 `-SkipPiTrust`。安装回退不撤销 Git 拉取。

**其他变化**包括工作区归属双重核对、第 24 题、回执与重试判断、独立验收案例、严格配置预检和安装失败回退。2026-12-21 补充了派发回执判断与远程工作区核验练习。全面核对基准仍为 Orca 1.4.282，CLI 对账版本为 1.4.316。

## v4.6.0 · 2026-11-30 · 补一道「示例与规则矛盾」的机器屏障 + 第 24 题（场地归属）

> 开发记录，未单独发布，已并入 v5.0.0。以下按原日期保留当时的版本、检查数量与发布状态。

### 2026-12-21 · Orca 1.4.316 对账（未发布）

- 对照 1.4.315 留存的 21 条 CLI 原文、所选限定语和示例选项名，未发现变化。编排帮助、`agent-context` 和地图均列出 30 个子命令，`approve` 仍有独立帮助，两个退役命令仍返回 `Unknown command`。
- 核对本机 44 个 Provider、启动 ID、社区 CLI 键和补充扫描根，安装策略无需调整。Windows 下用 `--dry-run` 复核 CodeBuddy 默认、自定义与项目路径，未验证新会话加载。
- 仅更新 CLI 对账版本及对应说明、生成页。全面核对基准保持 1.4.282，包版本保持 4.6.0。

### 2026-12-21 · 安装、验收与维护说明（未发布）

- 重排 README 入口，保留按需读取标题，折叠矩阵、手装和维护细节。区分本树四批改动与已发布内容，旧版升级从可信目标包执行，注明默认地图共享范围。
- 明确 pi 项目信任的授权范围、非默认配置与跳过项，移除强制信任排障建议。手装先核对路径、入口并备份，自测独占暂存，区分内容、入口、会话与知识抽查。
- 先同步版本再生成与检查，说明漂移覆盖和可选旧快照条件。仅调整文档，不改包号、安装器或判据。

### 2026-12-20 · 复审后修正（未发布）

- pi 信任表逐键读取并保留原文，按 JavaScript 小写规则统一判断本 bot、祖先和冲突。修复 Windows PowerShell 5.1 与 PowerShell 7 在 Unicode 拒绝、补登记及核验上的差异，新增等价与不等价样本。
- 修复 Windows 跨盘安装误过 pi 拒绝记录。安装、更新和核验统一按 bot 所在卷解释单根路径，按归一后的目录判断登记、拒绝和冲突。盘符相对等歧义键在写入前停报，补充单盘可运行的双版回归。
- 安装、更新预检与核验按字节严格读取配置，拦截 UTF-16、非法 UTF-8 和宽松 JSON。按 pi 1.9.0 核对布尔值、空值和父目录决定，保留明确拒绝。修正 Windows PowerShell 5.1 独立 `-File` 启动时仓库路径为空的问题。双版隔离测试比对失败前后文件树。
- 在原七项中区分启动参数和 `--spec` 正文，补齐地图和生成网页的整套正反例，修正题号区间与小数误判。事后挂账按原 Run 所在端定位。

### 2026-12-20 · 独立审计后修正（未发布）

- 按 1.4.315 帮助固定本机项目示例，区分原调用端和配对机回执，补齐分页、释放范围、清理选择器与矛盾回执的处理。同步自测和按需入口。
- 严格核验安装文本的 UTF-8 编码。跨包只读核验拒绝安装脚本差异，补充旧版迁移、全局链接和两个手装入口的边界。
- 在原七项内核验交付依赖，修正判据续行泄漏、缩进题号、合法批次和启动参数检查。同步 Windows CI 编码、Muse 扫描根和 CLI 对账限定语，增加正反样本。

### 2026-12-20 · Orca 1.4.315 对账与 CodeBuddy 路径（未发布）

- 相比 1.4.314，21 条 CLI 原文、所选限定语和示例选项名仍匹配。复核编排帮助、重试条件及发信类型，全面核对基准仍为 1.4.282。
- CodeBuddy registry 新增 `homeEnv` 值 `CODEBUDDY_CONFIG_DIR`。Windows 本机 `orca skills install --dry-run` 证实它只覆盖用户级技能根。本包保持项目入口，未扩大写入范围，加载仍未核。

### 2026-12-20 · 第四批实战评估与案例复测（未发布）

- 分开保存场景、复核依据和模拟观察。共用回执表与选段工具，按行为和证据记录高风险误判、复发与未验证项。题号漏检和安装假成功有历史出处，停机未知后重复派发仅作风险模拟。
- 提供脱敏录入、候选分析、人工审核与回归复测。离线测试覆盖反证冲突和审核边界，保留原有七项检查和安装清单。

### 2026-12-19 · 第三批版本适配（未发布）

- 旧检查放过了 41 行旧表和缺少未绑定分支的 worker-list 说明。核对本机 1.4.314，44 个技能 Provider 较旧表多 gemini、minimax-code、reasonix。分开记录启动 ID、社区 CLI 键与本包目录策略，纠正 amp 分档、omp / dsh / qwen-code 项目扫描根及 opencode 证据冲突。保留旧全局入口，升级时人工核对重复。
- 保留 21 条精确对账，加查限定语并定位受影响场景与题目。修正 current、worker-list 范围和模型选项边界，自动核对版本、示例与生成表，补离线变异。全面核对基准不变。

### 2026-12-19 · 第二批按需读取（未发布）

- 两个技能按场景指向地图，派发与验收详文归入地图。安装与核验包含相邻的提取工具，旧环境仍可直接读原文。增加离线选段、回退和读取量对照。

### 2026-12-19 · 第一批修正（未发布）

- 核实启动、实际执行、完成与验收证据，补原远端重试限制、三次启动失败熔断与未知状态处置。用离线回执回放地图决策。
- 缺 Python 或 Node 时禁止升级，安装技能跟随自定义文档目录，双版本 PowerShell 隔离回归接入 CI。
- 修正判分编号掩盖漏题的问题，精确比对题区与判据编号、主题。分列自主答题、独立复核和实操。变异样本按 26 个反例、4 个缺口、1 个正例验收。

### 2026-12-19 · Orca 1.4.314 CLI 对账

- `worker-start --agent` 的开放示例增加 `copilot` 和 `dsh`。`send --type` 仍为八种，改查 `orca orchestration send --help` 选项整行，含本机 bot 需显式指定类型的规则。21 条原文全部命中后更新 `orca-baseline.txt`，全面核对基准保留 1.4.282。

### Issue #6/#9 发布前修正（v4.6.0 未发布，不改 VERSION）

- 修正 QUIZ「编号连续 1–23」为 1–24；`check.sh` 第 2 项现校验明确的题号区间上限，变异样本覆盖 1–23，批次区间不误报。
- README 改为默认装齐并验收后、答题前手动把 key 移至家目录 `.orca/self-test-key.offline.md`；提供 Git Bash / PowerShell 挪出与挪回命令，说明 `-SkipSelfTestKey` 仅用于更新、机制上靠自觉；补充 reviews 可选验收项、四样与 1/5–4/5 映射、schannel/OpenSSL clone 兜底和 `gh` 依赖。
- `install.ps1` 设置 .NET UTF-8 输出编码；已存在提示限定为链接未改，并按本次真实覆盖文件数输出内容重写计数。
- `check.sh` 缺 Python 时各 Python 子项打印 SKIP（不是通过），最终标出未验项；保留非 Python 检查。
- `check.sh` 第 7 项同时守护 `dispatch-worker` 的 `new-top-level` 与 `botOwner` 提醒；技能新增摘掉 bot 身份建工区、再派进已有工区的流程。归属判断看 `botOwner` 与 `workspaceLineage.parentWorkspaceKey`。
- `docs/orca-map.md`、README、QUIZ 第 24 题及判据册同步了派活者本机对照实验（Orca 1.4.282，2026-12-07）：四种情形为带 bot 身份建、改父级、`--no-parent`、建时摘身份。前 3 种 `botOwner.how=created` 保留且 `under bot` 不消失；第 4 种 `botOwner=None` 且无该标签。`ip-pool` / `curlew` / `loon` 的具体 botOwner 值仍**未复核**。
- 本轮同时**修正** v4.2.0 的旧结论「改挂即去掉 `under bot`」：那个 `burbot` 样本已不存在、不可复核；新对照实验表明只改血缘不清 botOwner。
- 新增两条变异用例；总数 23 → 25，必须被抓到的样本 18 → 20，已知缺口仍为 5。

本轮**补全并推翻了**此前「只看 `workspaceLineage.parentWorkspaceKey` 就能判归属」的判据：`botOwner` 是第二个必要维度，故按 CHANGELOG 顶部规则属于 MINOR（判据被推翻/补全）。VERSION 保持 4.6.0：该版本尚未发布，修正并入现有 v4.6.0 节，不递增号。

起因是一次真实派活：照 `skills/dispatch-worker/SKILL.md` 的示例抄，项目活被挂到了 bot folder 下（issue #2）。当时文档里「规则说项目活要 `new-top-level`」「示例写 `--worktree new-child --repo`」，而**没有任何检查能拦住这种矛盾**——这份包最怕的「示例与规则两套说法」只能靠人眼发现。

### 1. `check.sh` 新增第 7 项：示例与规则一致（禁止组合）

`--worktree new-child` 与 `--repo` **同行出现即报错**（扫描 `README.md` / `AGENTS.md` / `docs/*.md` / `docs/*.html` / `skills/*/SKILL.md`）。排除 `CHANGELOG.md`（历史记录，当时是对的）与 `docs/reviews/`（历史评审）。

正文里解释「这个组合为什么不行」（不写 `--worktree` 前缀）不算违规——所以写清错误用法仍能写。

### 2. 变异样本 21：`forbid-newchild-repo`

把 `docs/orca-workflow.html` 里正确的 `--worktree new-top-level` 改回 `new-child`，`check.sh` 必须报错。用例数 20 → 21（可守 15 → 16）。

### 3. QUIZ 第 24 题：归属判据从单看血缘补全为双字段

第 24 题现考：父级改到项目后能否据此认定归项目、归属要看哪两项，以及 reparent / `--no-parent` 对 `under bot` 有何影响。派活者本机对照实验（Orca 1.4.282，2026-12-07）：①带 bot 身份创建得到 `botOwner.how=created`、folder parent、`under bot`；②改父级后 parent 指向项目但 botOwner 与 `under bot` 保持；③`--no-parent` 后 parent fields 为 null，botOwner 与 `under bot` 仍保持；④建时摘掉 bot 身份并设项目 parent，`botOwner=None`、无 `under bot`，然后派入已有工区。本 worker 未自行复现。对照 `ip-pool` / `curlew` / `loon` 的具体取值未复核。

### 3b. 题数「引用」也纳自洽检查（2026-11-30 对抗审计补的）

第二轮实测发现：只把 `README.md`「自测几题 | **24 题**（编号 1–24）」改成 23，`check.sh` 仍 rc=0 —— **题数只在 QUIZ 与判据册之间核，文档里的引用没人守**。而仓库历史上正是这类漂移翻过车。

现在第 2 项会把 `README` / `AGENTS` / `ROADMAP` / `docs/QUIZ.md` / `docs/README.md` / `skills/*/SKILL.md` / `install.ps1` / 判据册里所有「N 题 / N 道自测题 / N 问」都跟实际题数比。不算的三类：`第 N 题`（题号）、`每答 N 题`（分批做法）、`审 N 题`（历史轶事）。变异样本 23 `quiz-count-ref` 守这条。

### 4. 顺带修掉两处残留（原 #2 未覆盖到的地方）

- `docs/orca-map.md` 的 `under bot` 那条末句仍在说「归哪个项目只看表头的 `repo` 字段」，与新判据矛盾——已改。
- `docs/orca-workflow.html` 示意图里的派发示例仍是 `new-child` + `--repo`——已改。

### 5. `skills/dispatch-worker/SKILL.md` 补一条验收陷阱

`worker-read` 是有界读取，且**每条消息正文会被截断**（实测一条最终报告只读到 1214 字符，末尾就是 `… (truncated)`）；`--source terminal` 对结构化 worker 报 `archive_unavailable`。所以「报告里没有」很可能是「我没读到」——要全文得查 `~/.pi/agent/sessions/--<工区转义>--/*.jsonl`，或在 spec 里就要求写文件。

## v4.5.0 · 2026-11-30 · 补上机器自洽的最后几块：CI、README 版本守护、失败可追、自测边界

v4.4.0 发布后评估出来的四项，逐一补上。判据本身没变，改的是**「错了会不会被发现」**。

### 1. 加 CI：`.github/workflows/check.yml`

`check.sh` 与 `test-check.sh` 在 push / PR 时自动跑（linux + windows 两份）。

⚠️ **故意不跑 `drift.sh`**：它要调本机的 `orca --version` / `orca agent-context`，runner 上没有 Orca，跑了只会给出假结论。drift 仍只在装了 Orca 的机器上手动跑，发版前必做。

### 2. `check.sh` 第 3 项现在也核 README 的两处版本号（**带变异样本**）

原来只核 `VERSION` 与 `CHANGELOG` 首节，所以 README 页头写 `4.2.0` 而 `VERSION` 是 `4.3.0` 时照样全绿——今天漏过两次。

- 新增 `scripts/mutations/readme-version.py`（改 README 页头不同步）
- 在 `test-check.sh` 登记为第 20 个用例，跑出 `[OK] readme-version ← 正确报错`

按冻结条款办：**加检查项同时交变异样本**，不是顺手加。

### 3. `install.ps1` 失败时不再默默半途而废

不回滚（那要事务，代价大于收益），但**必须说清现状**：`trap` 打出「已经落了这些（不回滚）」+ 每一步落到了哪个路径 + 备份在哪 + 怎么手工拆。

实测：把 `trust.json` 故意写坏 → 退出码 1，并列出 docs / 两个技能 / 答案册 / 判分标准四条已落盘记录。

### 4. 自测分数改成「承认局限」

原来 README 暗示靠「挪走答案册」就能防偷看，但 `templates/self-test-key.md` 在仓库里，bot 有仓库读权限就照样能看——那个修法只堵住一半，自相矛盾。

改成明确写清边界：

- ✅ 能说明：它读过 md、能给可核依据
- ❌ 不能说明：它记住了、下次会照做——那要在真实派活里看
- 机器可判的验收只认两条：技能进没进会话、一句话验

`-SkipSelfTestKey` 的提示语同步改成「只降低概率」，不再让人以为能防住。

### 5. 记一笔历史里的 `wip` 提交

`7b380fe wip: install.ps1 第 5 步按 agent 分派（半成品，未经实跑验证）` 已在公开历史里（v4.4.0 一起推的）。它是当天的中间态，**最终内容见 v4.3.0**；不改历史（要 force push，风险大于收益），只在此注明，免得后人翻到误会。

### 同步

`README`（用例数 19→20 / 14→15、自测节口径）、`scripts/check.sh`（第 3 项）、`scripts/test-check.sh`（第 20 个用例 + 帮助文本）、`scripts/mutations/readme-version.py`（新增）、`scripts/install.ps1`（trap + 提示语）、`.github/workflows/check.yml`（新增）、`VERSION`、`docs/orca-map.html`（重新生成）。

## v4.4.0 · 2026-11-30 · 全流程实测修 4 处：答案册会被偷看、mklink 假成功、重复备份、步号混乱

两轮全流程实测（安装与加载 / 验收与维护）跑出来的，每条都带复现方式。

### 1. 自测会被偷看答案（影响分数有效性）

答案册 `memory/self-test-key.md` 就装在 bot 家目录，bot 为了答对会直接读它。实测发生过一次：那轮自测是靠读答案答对的，分数不作数。

- 新增 `-SkipSelfTestKey`：装的时候就不放答案册。
- README「自测」新增一节：先解决它会偷看，给出「挪走 → 作答 → 放回」的具体命令，并要求**判分由人或另一个 bot 做**，别让它自己判自己；答案里出现与判据一字不差的措辞时先怀疑。

### 2. README 手动安装的 `cmd /c mklink` 是假成功

Git Bash 里 `cmd /c mklink /J` 有两个独立问题：POSIX 路径不被接受、`.agents/skills` 父目录从未被创建；而**退出码仍然是 0**，看起来像成功。

- README 5a 改成 PowerShell `New-Item -ItemType Junction`（父目录自动建）+ `ln -s`（macOS/Linux），并明确写「别用 `cmd /c mklink`」及原因。

### 3. 每次安装都多写一份内容相同的 `trust.json` 备份

原来不管有没有改动都 `Copy-Item` 一份 `.bak`。现在只在**真的会改动**时才备份与重写；已是 `true` 的条目直接报「未改，不备份、不重写」。

### 4. 步骤编号混乱

`1/4 … 4/4` 后面又冒出 `5/5`。统一成 `1/5 … 5/5`，README 的「装几样」「docs 几份」两行同步。

### 未修（要 owner 定）

- `check.sh` 第 3 项**不查 README 页头**：README 写 4.2.0 而 `VERSION` 是 4.3.0 时照样全绿。加检查项属于冻结条款（`AGENTS.md`「不要新增检查项」），不顺手加。

## v4.3.0 · 2026-11-30 · 「实测」从 2 个扩到 6 个，并把每个 agent 的判据命令固定下来

MINOR：**新增判据**（装法与用法不变）。起因是 owner 一句「orca 支持的每种 agent 都要支持」——
上一版支持矩阵里 41 个 id 只有 `pi`、`claude` 两个实测，18 个「未核」没有可复现的判据，等于让读的人无从自证。
这一版把**能实测的都测了**，测不动的把**卡在哪**写死，不留「大概支持」这种说法。

### 1) 新判据：判据只用「能列出技能清单」的原生命令，不问模型

问模型「你能看到哪些 skill」会拒答或答错，这条路已证伪；所以判据一律是 CLI 自己的命令或调试入口。
这一轮把命令固定成下面这几条（都能直接粘）：

| agent | 判据命令 | 结果 |
|---|---|---|
| `codex` | `codex debug prompt-input` | 名单里同时出现 `.agents/skills` 与 `.codex/skills` 的探针 → **实测，无门** |
| `opencode` | `opencode debug skill` | 一次列出 `.opencode/skills`、`.agents/skills`、`.claude/skills` 三处 → **实测，无门** |
| `copilot` | `copilot skill list` | `Project skills:` 下同时有 `.github/skills`、`.agents/skills`、`.claude/skills` → **实测，无门** |
| `cline` | `cline skill list` / `--json` | `cline.exe` 自身也含 `/.agents/skills` 与 `/.claude/skills` 字面量 → **实测，无门** |
| `gemini` | `gemini skills list --all` | 用户级 `~/.agents/skills` 能列；项目级打印 `Skipping project agents due to untrusted folder` → **实测：有门** |

### 2) 推翻一条旧结论：`cline` 不再是「无目录」

上一版把 `cline` 放在「无目录」里（理由是 Orca registry 两级都是 `null`）。**这是错的**：
`cline.exe` 的字符串里就有 `/.agents/skills` 与 `/.claude/skills/`，`cline skill list` 也能跑出清单。
`$Plans['cline']` 因此从「不建链接」改成写 `.agents/skills`。
教训写进 `docs/orca-map.md`：**registry 里没有目录推不出「不支持技能」**。

### 3) 补一条通用事实：`.agents/skills` 是跨 agent 的约定目录

`cline skill list --json` 的 `agents` 字段直接给出「目录 → 读它的 agent」映射，`.agents/skills` 一处被 9 个 agent 同时读。
所以 `.agents/skills` 不是某个 agent 的私有目录，而是共用约定；这条连同两条复核命令写进了 `docs/orca-map.md`。

### 4) 逐个 agent 的卡点，写死不许含糊

| agent | 卡在哪 |
|---|---|
| `amp` | `amp skill list` 命令存在，但直接进 device 登录流程 → **卡在授权**（本包按规矩不登录、不填凭据） |
| `aug`(`auggie`) | 1.2.3 每个命令都停在 `No API key found`（`--help` 有 `--skill`/`--no-skills`）→ **卡在授权** |
| `codebuddy` | 2.187.0 每个命令都停在 `Authentication required` → **卡在授权** |
| `droid` | 真包是 `droid@1.23.0`（`@factory-ai/droid` 不存在，404）；有 `--disable-builtin-skills`，但**没有 list 子命令**，`droid doctor` 报 `Not logged in` |
| `cursor` | npm 的 `cursor-agent@1.0.3` **没有 bin**；官方安装脚本只认 `linux`/`darwin`（Windows 直接被 `Unsupported operating system` 挡掉）→ **Windows 无 CLI** |
| `continue` | `@continuedev/cli` 的 bin 叫 **`cn`**，不叫 `continue`；`cn` 没有 skill 子命令 → 无命令可列 |
| `kiro` / `qoder` | 只装了 GUI 版（`kiro.exe [options] [paths]` / `qoder.exe [options] [paths]`），**没有 headless 子命令** |
| `crush` | `crush-ai@1.0.0` 与 `cursor-agent@1.0.3` **都没有 bin**，不能作为支持证据 |
| `muse` `zcode` `openclaude` `omp` `prime-agent` `grok` | 本机未安装，无命令可验 |

未实测的那批统一改用**两类可查依据**代替过去的「Orca 源码」单一口径：
㈡ agent 自身 bundle/二进制里的 `<目录>/skills` 字面量；㈢ Orca registry / 扫描根。两者在矩阵里都归「未核」，
但至少读的人知道该去验什么。

### 5) 一并纠正

- `install.ps1` 里「已知的门只有 pi 一道」改了措辞：本包**能登记**的门只有 pi 一道；
  `gemini` 另有工作区信任 + 每技能内容 hash 确认两道门，但 gemini 不在 registry 里，本脚本不负责它。
- `Gate -eq 'none'` 的提示原来硬写「实测（Claude Code 2.1.332）」，现在按 `$AgentName` 说，因为 `codex`/`opencode`/`copilot`/`cline` 也进了实测档。
- README 支持矩阵新增「判据 / 卡在哪」一列，并给 `gemini` 单开一行脚注（它不是 41 个 registry id 之一）。
- `docs/orca-map.md` 新增「`.agents/skills` 是跨 agent 的通用技能目录」一节；**agent 清单仍只留在 README**，md 里不重复。

> 没能做到的：`amp` / `auggie` / `codebuddy` / `droid` 四个要登录才列得出清单，本包按硬约束没有登录任何账号，
> 它们仍是「未核」。owner 若要收口这四个，需要一台已登录的机器各跑一次上表对应命令。

## v4.2.0 · 2026-11-30 · 补「工作区归属 / under bot / 改挂」三条可验事实

MINOR：**新增判据**（装法与用法不变）。起因是一次真实失误：2026-11-30 用裸 `new-child` 从 bot 家目录起了项目活，
`orca worktree ps` 显示 `under bot local bot`，owner 指出「有项目的活要优先挂在项目下」。
「有项目就用 `new-top-level --repo`」这条判据本来就写在 md 里 —— 缺的不是那条，而是下面三块**能当场核**的解释。

### 1) 旧的 `under bot` 解释被 2026-12-07 对照实验修正

v4.2.0 时曾据打包代码推断 `under bot` 是 folder 血缘标签，项目归属看 `repo`；并以改父级后标签消失作为结果。派活者于 Orca 1.4.282 的本机对照实验发现这结论不成立：带 bot 身份创建留下 `botOwner.how=created` 后，不论 parent 指到项目还是 `--no-parent` 清空血缘，`under bot` 都保留。现行归属判据看 `botOwner` 与 `workspaceLineage.parentWorkspaceKey`，不能再使用旧结论。来源：派活者本机对照实验，2026-12-07；本 worker 未复现。

### 2) `under <父>` 与 `under bot` 仍是两种不同显示

`under <父>` 显示直接父工作区（例如 `master`），属于 lineage；改父级后它可以变为 `under master`。这并不意味着 `under bot` 消失；只要 `botOwner.how=created` 仍在，它仍会显示。`under bot` 与 `under <父>` 不可互相替代。

### 3) 改挂影响血缘，不清除 bot owner

`orca worktree set --worktree "<工区完整 id>" --parent-worktree "<项目主工区完整 id>"` 改 `parentWorktreeId` 与 `workspaceLineage.parentWorkspaceKey`，不清掉 `botOwner`。

派活者 2026-12-07 / Orca 1.4.282 本机对照实验：带 bot 身份创建时 `botOwner={botId:…,how:"created"}`、parentKey 为 folder、`ps` 为 `under bot`；改挂到项目主工区后 parent fields 指向项目，`botOwner` 不变且 `under bot` 仍在；再 `set --no-parent` 后 parent fields 为 `null`，`botOwner` 与 `under bot` 仍在。此前引用的 `burbot` 工区已不存在、不能复核；其旧输出不再作为证据。以上为派活者实测，本 worker 未自行复现。

**唯一干净做法**：建工区时从环境中移除 bot 身份变量、显式指定项目父级；之后将 worker 派进这个已有工区。派活者同日实测此路径得到 `botOwner=None`、`ps` 不显示 `under bot`。对照样本 `ip-pool` / `curlew` / `loon` 的 `botOwner=None` 仍未复核。


### 一条更正：我先前核错了（本版未发布，合并进同一节）

我先前的结论是「`create --no-parent` 在 CLI + cwd 推断路径上未复现旧文第 76 行」，并把它标了「未核待复核」。**这是我核错了，第 76 行是对的**，两处原因：

1. **`create` 回执里的 `workspaceLineage` 不可靠**：实测同一个工区，回执里是 `null`，`orca worktree show --json` 里却是 `folder:49c56bbf-…`。
2. **`orca worktree list` 根本不返回 `workspaceLineage` 字段**（记录里没这个 key），用它判血缘一律看不到。

用 `show --json` 重核后：`create --no-parent` 在真实情形下**仍带** `workspaceLineage.parentWorkspaceKey=folder:49c56bbf-…`（`capture={source:"orchestration-context",confidence:"explicit"}`），ps 照旧 `· under bot local bot`，所以第 76 行是对的。先前的「未复现」只覆盖了「调用方解析不到工作区、仅 cwd 推断」那种上下文。

**实测规则**：从 Orca 的**终端**（调用方锚在某个工作区）发起 `create --no-parent` 时，**照样记父级血缘、`--no-parent` 不起作用**。同一命令只换 cwd 三处发起（`C:\Users\night\.orca\bots\local-bot`、`D:\night\github\orca-bot-kit`、`/tmp`），`show --json` 都得到 `workspaceLineage.parentWorkspaceKey=folder:49c56bbf-…`、`capture.source=orchestration-context`；另一组「锚在 folder 上的终端 + cwd 指到无关目录 `C:\tmp-orca-probe`」对照同样记 folder 血缘 → **cwd 不是因素**。要真正脱开用 `worktree set --no-parent`（事后改，实测有效）或 `worker-start --worktree new-top-level`。

**为什么会被绕过：未核，别断言。** 已知只有一条：CLI 侧 `inferParent = !explicitParentWorktree && !explicitParentWorkspace && !noParent`、`inferredParent: envParentWorkspace`（`out/cli/workspaces/worktree.js`），`--no-parent` 时这条路是空的；而实测仍写了血缘，说明另有写入路径（`worktree-create-params` 里的 `callerTerminalHandle`，来源枚举含 `terminal-context` / `orchestration-context`），**该路径未查证**。因此两个反向判据都不成立：**别用「有没有 `ORCA_*` 变量」判断**（反例：本 worker 的 shell 有 14 个，从 bot 家目录发起 `create --no-parent` 仍一条血缘不写），**也别用「cwd 在哪」判断**（三种 cwd 结果一致）。

**新增两条实测坑**：判血缘别用 `orca worktree list`（不返回 `workspaceLineage` 字段），也别信 `create` 的**回执**（同一工区回执 null、`show` 里是 `folder:…`）；一律回头用 `orca worktree show --json` 核。

另按 owner 纠正：`under bot <名>`（由 `botOwner` 决定的归属显示）与 `under <父>`（`lineageLines()` 的直接父级行）是两个不同标签，不能说成同一行由 A 变成 B。旧说法「改挂后前者消失、后者出现」现已推翻；2026-12-07 对照实验显示只要 `botOwner.how=created` 仍在，前者保留，后者可显示为 `under master`。此前引用的 `burbot` 工区已不存在，不能复核。

### 同步范围

`docs/orca-map.md`（第 77–83 行新增 7 条）、`skills/dispatch-worker/SKILL.md`（场地那项补一句，仍只做索引）、
`README.md`（包版本 4.1.0 → 4.2.0，两处）、`VERSION`、`docs/orca-map.html`（生成物）。`scripts/check.sh` 未动。

## v4.1.0 · 2026-11-30 · 装完 ≠ 生效：把「技能进会话」的每一道门写进安装与验收（附 41 个 agent 的支持边界）

**发现的问题**：判据全部正确、五个目标路径全在、内容与仓库逐字一致，但那个 bot **一句话验答反了**。查下去不是判据错，是技能从来没进过会话。

- **根因**（pi 1.6.1）：pi 把 `<cwd>/.agents/skills` 当「需要项目信任」的资源。`resource-loader` 里 `projectAgentsSkillDirs = projectTrusted ? collectAncestorAgentsSkillDirs(cwd) : []`；而 `project-trust.js` 在 `defaultProjectTrust` 默认 `ask`、会话无 UI 时直接 `return false` → 整个技能目录静默丢弃，**不报错、不提示**。Orca 把 bot 技能链到 `<家目录>/.agents/skills`，而家目录不在 `~/.pi/agent/trust.json` 里，于是「装了、但没加载」。
- **三组对照**（同一目录跑 `pi -p "列出 skill 名字"`）：不带 `-a` → 12 个、无这两个；带 `-a` → 有；往 `trust.json` 加一条 → 不带 `-a` 也有。
- **第二个问题（同一轮发现的）**：上一版第 5/5 步**只认 pi** —— 技能只往 `.agents/skills` 建链接，别的 agent 该放哪、有没有门槛、有没有技能机制，全没交代。等于「默认所有 bot 都是 pi」。而 Orca 的 provider registry 里有 **41 个 agent id**。
- **改了什么**：
  1. `scripts/install.ps1` 第 5/5 步改成**按 `bot.json` 的 `agent` 分派**。一张 41 项的表（`$Plans`）给出每个 agent 的技能目录、门槛、证据等级；按表建 per-skill junction（建不了链接就复制，并提示「不会随源头更新」）；已知门槛顺手登记 —— **目前只有 pi 有一道**：把 bot 家目录写进 `~/.pi/agent/trust.json`，写前备份、写完回读，用 .NET 写**无 BOM** 的 UTF-8（PS 5.1 的 `Set-Content -Encoding UTF8` 会加 BOM，pi 会整份解析失败），`-SkipPiTrust` 可跳过。
  2. 第 5/5 步**每次都打印「这次做了什么 + 哪部分是实测、哪部分未核」**，不再只在日志里塞一句。新增 `-GlobalSkills`：4 个 agent 在 Orca 里**只有用户级目录**（`zcode` → `~/.zcode/skills`、`antigravity` → `~/.gemini/config/skills`、`muse` → `~/.config/muse/skills`、`omp` → `~/.omp/agent/skills`），默认**不写**（写了会影响本机所有同名项目），要写才加开关。
  3. 21 个「registry 两级都是 `null`、扫描根里也没有」的 agent **不建链接**，直接说「技能装不进去，只能靠 SOUL 指针读 md」。建了没人读，那就是假装支持。
  4. README 新增**「支持矩阵」**一节：41 行逐 agent 列 目录 / 需要的动作 / 证据等级 / 兜底；并写明依据**只有两处源码**（registry 的 `globalSegments`/`workspaceSegments`、`skill-native-discovery` 的 `home-*` 扫描根）加一条能跑的数数命令（数出来 41）。
  5. README 同步改：「安装」第 5 步、「装好了吗」第二步（原「pi 必做」→「每个 bot 都要做」，并**按 agent 分岔**）、「没装好怎么查」第 4 条、「关键数字」新增两行、完整版安装提示词第 5 步。
  6. README 体检 8 项第 2 项从「装完不断链」扩为「装完不断链、且**真的生效**」；第 3 条（agent 分岔）要求先看那个 bot 的 `agent` 属于哪一档证据等级，「未核」的不能当通过/不通过判。
  6. 手动安装那段第 5 步拆成 5a 建链接 / 5b 登记门槛，给出 `mklink /J` 的具体命令。
  7. 顺手修一处旧错：60 秒路线里「确认技能已加载」原写「装好了吗」**第一步**，实际是**第二步**。
- **一个实测发现，推翻了「registry 就是全部」的直觉**：`pi` 在 registry 里 `globalSegments` 与 `workspaceSegments` **都是 `null`**，照 registry 读会得出「pi 没有技能目录」——而真相是 pi 读 `.agents/skills`（扫描根的 `home-agents` 那条），只是把那里当「需要项目信任」的资源。**只看 registry 会得出相反结论。** 所以表里的目录有两个来源，缺一个就会错。
- **证据形式**（只有这两个算「实测」，其余都不是）：
  - `pi` 1.6.1：同一目录三组对照跑 `pi -p "列出你能看到的全部 skill 名字"` —— 不带 `-a` 12 个且无这两个技能；带 `-a` 有；`~/.pi/agent/trust.json` 加一条后不带 `-a` 也有。源码对照：`chunk-ORY5MLDF.js` 的 `projectAgentsSkillDirs = projectTrusted ? ... : []`，以及 `dist/core/project-trust.js` 里 `if (!options.projectTrustContext.hasUI) return false;`。
  - `claude`（Claude Code 2.1.332）：探针目录 `%TEMP%\claudeprobe` 下建 `.claude/skills/lens-probe`，非交互 `-p` 跑完后**会话记录 jsonl 的 system prompt 里就有** `- lens-probe: Use when someone asks whether project skills load in this directory.`；该目录**从未**出现在 `~/.claude.json` 的 `projects` 里（即没点过信任弹窗）。所以 claude **没有**这道门。⚠️ 这类问题**别去问模型**（这个后端的模型会拒答），直接看 jsonl。
  - 安装脚本自身：临时 bot 家目录实跑 7 组（`pi` / `pi` 再跑一次 / `pi -SkipPiTrust` / `claude` / `cursor` / `goose` / `zcode` 与 `-GlobalSkills`）；`trust.json` 条数 14 → 15 → 15（幂等），`-SkipPiTrust` 不动它。
- **一个新坑写进判据**：问模型「你有 X 这个 skill 吗」不可靠——同一个 bot 回 `NO`、另一个回空，改问「列出全部 skill 名字」两个都列得出来。判据一律用列名单。
- **没实测的 39 个 agent（18 个「未核」+ 21 个「无目录」），逐个都说清为什么**：
  - **18 个「有目录但没跑过」**：`codex` / `cursor` / `droid` / `continue` / `trae` / `grok` / `aug` / `muse` / `zcode` / `codebuddy` / `kiro` / `antigravity` / `openclaude` / `opencode` / `copilot` / `omp` / `prime-agent` / `qoder`。目录来自 Orca 源码，但**本机没装这些 agent**（只装了 pi / claude / opencode），做不了「新开会话列技能名单」这唯一有效的实测；也**不知道它们有没有 pi 那种项目信任门**，所以只建目录，不写「已生效」。
  - **21 个「连目录都没有」**：`autohand` / `goose` / `crush` / `command-code` / `mistral-vibe` / `qwen-code` / `rovo` / `openclaw` / `devin` / `amp` / `kilo` / `cline` / `kimi` / `opencode2` / `mimo-code` / `qoder-cn` / `codebuff` / `freebuff` / `ante` / `jcode` / `dsh`。registry 与扫描根里都没有它们的技能目录，本包不替它们建链接。注意这只说明**本包没有依据**，不等于断言它们一定没有技能机制。`opencode` 另有一条弱证据：本机 opencode 1.19.6 的 `--help` 里没有 `skills` 子命令。
- **版本仍是 4.1.0**：装法与用法没变（还是四样、还是那五个路径），变的是「第 5 步覆盖几个 agent」和文档的诚实度，属同一轮修订，不另起一节。

---

## v4.0.1 · 2026-11-29 · 改版本号规则：判据被推翻不再算 MAJOR

主人给的规矩：**发布要小，少跳第一位，多用后两位。**

新规则（已同步写进本文件开头的规则表与 README「版本与迭代」）：

| 位 | 什么时候升 |
|---|---|
| **MAJOR** | 用法 / 文件清单 / 安装方式不兼容，或文档结构重写 |
| **MINOR** | **判据被推翻或重写**、新增判据、新增命令覆盖、新增题目 |
| **PATCH** | 错字、措辞、出处补齐、规则文字调整 |

**为什么改**：旧规则把「判据被推翻」等同 MAJOR，而知识包的判据天天可能被实测推翻 ——
2026-11-29 一天就推翻了 4 条，版本号从 2.1.0 直接到 4.0.0，再这样下去数字会失去信息量。
读的人真正会看的是 **CHANGELOG 的小标题与条目**，不是那个号。

**v4.0.0 怎么处理**：保持不动、不改历史。按新规则它本应是 `3.1.0`，已发布不追溯。

## v4.0.0 · 2026-11-29 · 一天八轮实测把判据拉回现实（4 处判据被推翻）

这一版不是措辞微调：有 **4 条判据被实证推翻**，照旧版做会做错事，所以升 MAJOR。
全部结论都来自「按本包流程在本机真派活、真跑命令」，不是读文档推的；每条都注明了复现方式。

### 1) 判「worker 在等人」的判据，从 `agentWait` 换成 `attention`

旧版让人去 `worker-show --full` 里找 `observation.agentWait`。实测（1.4.281 / 1.4.282 都验）：

- 那个 worker **正卡着等我回答**时，`--json` 里 **连 `observation` 键都没有**；`--json --full` 里有 `observation` 但只有 `{status, exactWorker, addressable}`，**`agentWait` 40/40 缺席**
- `--full` 文本也不给字段名，固定打 `Interactive wait: unknown (not evaluated)`
- 真正会翻的信号是 **`worker-show --json` 的 `attention` 含 `input`**（干活时该键根本不出现）；回答后立刻变 `none`。次选：`--full` 的 `Next action` 从 `none` 变自指的 `worker-show`
- ⚠️ **别用 `--full` 的 `Attention:` 行**：它不过滤，已完成的 worker 也显示 `root_completion`
- `waitingOnHuman` **恒为 `unknown`**（实测 52/52，含 ready/succeeded/stopped/failed），成因是 `agentWait` 从不评估，与结局无关

### 2) `--retry-of` 的继承范围，旧版写反了

旧版写「`--on` / `--worktree` / `--agent`（`--terminal`）**四组都要重述**」。原文是：

> `does not inherit placement; repeat the intended --on/worktree choices (without --terminal, --agent defaults from the retried Dispatch, and --model/--effort carry over as a unit when neither is passed and supported on the retry target)`

即 **位置要重述，`--agent` 反而会自动继承**，`--model`/`--effort` 也整体继承（实测：只给 `--task`+`--retry-of`+`--worktree`，新 dispatch 仍是 `pi / deepseek-v4.1-flash / high`）。
另补两条旧版完全没写的：**重试远程拥有的 Dispatch 只保留 `--agent`**（丢掉 model/effort）；新 dispatch 带 `retryOfDispatchId` 可核真伪。

### 3) `abandon` 被当成「把 worker 处理掉」的手段 —— 危险的等义化

实测：`worker-abandon` 回执 `processAction=none` + `Possibly-live resources were retained`，之后 transcript 仍在增长（15,017 → 20,831 字节/35 秒）、`liveness` 仍 `live`；再 `worker-stop` 得 `alreadySettled=true processAction=none`，再 `worker-release`（两次）得 `state=retained reason=identity_unproven`，`orca terminal close` 被拒（chat worker 不是终端）。
→ **abandon 是单向栅栏，事后没有任何 CLI 出口能停掉它。** 要取消 Task 必须用 `worker-stop`，先 abandon 就晚了。旧版「先 `worker-stop` 或 `worker-abandon` 把 worker 处理掉」已删改。

### 4) Dispatch 状态是「至少五态」，不是四态

实测 `state='abandoned'`（`stage` 同为 abandoned）。旧版在 md 表格、岔路一、自测第 10 题、手绘 `orca-workflow.html` 共 4 处写「四值」，且岔路一的决策树**没有 abandoned 分支**。现已补：`abandoned` 不等于「已停」，别当 stopped 处理。

### 新增判据 / 新增命令覆盖

- **场地归属**：有目标项目 → `--worktree new-top-level --repo <项目>`（建完 `parent` 与 `lineage` 都是 `null`，直接归项目、项目视图可见）；`new-child` 则挂到发起它的 bot folder 下（只在 Bots 里出现）。代价：归项目的活**不出现在** `bot work list` 的 `workspaces` 栏（`items` 不受影响）。实测 `orca worktree create --no-parent` **不脱 lineage**，与 `worker-start` 的 new-top-level 行为不一致。
- **`--worktree current` = 发起它的 bot 的 folder 工作区**（实测 pwd 落在 bot 家目录），不新建工作区；⚠️ 写手别用（SOUL/MEMORY 都在那儿）。
- **`new-child` / `new-top-level` 都从「已提交内容」切出**：主检出未提交的改动，worker 看不到。派活审/改仓库前要么先提交，要么在 spec 里写基线 commit。
- **help 原文 ≠ 运行时错误原文**（系统性，实测 2 例）：`--item`+`--on`、current+创建类参数。真跑命令的报错比抄 help 更强，两种都算依据。
- **`Progress:` 行不是进度判据**：只由 `task-update --note` 写入（`--note (<= 500 chars, active workers only)`），对应 `progressNote`/`progressUpdatedAt`，原地覆盖、不自动、不累积（全机 276 条 dispatch 仅 1 条有）。
- **决策门 `gate-*`**：`gate-create` 让 Task 变 `blocked`，`gate-resolve` 后回 `ready`；`--options` 是 JSON 数组。
- **`--deps` 是任务图**：依赖未完成时 Task 为 `pending`，`worker-start` 报 `task_not_startable: only a ready Task can start`；依赖完成后**自动变 `ready`**。
- **`--task` 与 `--spec` 互斥**（`--task and --spec are mutually exclusive`）。
- **`--item` 指向已 closed 的 item 会被拒**（`item_closed: Item N is done; reopen it … or add a new one`）。
- **同一个问题会重复投递**：`ask --wait` 实测投了两条同文本 question；答完必须复核 `attention` 还含不含 `input`。
- **`worker-keep-open`**：回执 `reason=user_requested`、`Auto-release` 行消失；`worker-release` 清除该例外（`state=released processAction=closed_agent_terminal archive="transcript [captured]"`，二次 `already_released`，幂等）。
- **`stop` 之后仍能读**：`worker-read --source auto` 可拿到中断前内容（实测 25.7KB，带 `Oversized transcript text was clipped` + continuation cursor）。
- **Task 六态**枚举由 `--status bogus` 的报错直接给出；`stopReason` 的原文只在 `orca skills get orchestration` 里，`--help`/`agent-context` 零命中。
- **`approve` 存在但不在 `agent-context` 的 419 条命令里**，只靠 `--help` 才看得见。

### 体检与流程（新增两节）

- **README 新增「体检一个装好的 kit：8 项清单」**：总纲「`check.sh` 绿 ≠ 没问题」，8 项各带真实抓到过的例子。
- **`dispatch-worker` 新增**：「复核 = 复现，不是读报告」「生成/渲染类结论必须前后对照」「它说全绿时要看它没验的部分」「被安全钩子拦下要停下来报告、不许换路绕过」「派它审/改仓库必须声明基线」。

### 其它修正

- 手绘 `orca-workflow.html`、`orca-panorama.html` 的事实同步（`--type` 八种、Dispatch 五态、retry 继承）。
- `build-html.js` 修「表格单元格里转义竖线 `\|` 被当分隔符」的老 bug（v3.0.1 之前两行渲染成三列、`<agent>` 被当标签吞掉，而 `check.sh` 只验字节同步、一直绿）。
- `self-test-key` 第 10/11/12/23 题判据对齐（四种结局、`pi` 不在 CLI 列举但在用、必查 5 项、`attention` 判据）。
- `docs/reviews/` 新增 `README.md` 声明「历史记录、不是判据、可能含过期数字」，并让 `install.ps1` 在拷贝后提示一句。
- **README 重建**：405 → 349 行，删掉与 md 重复的正文与旧同步清单副本，新增「60 秒路线」「关键数字与枚举（每条带依据）」。
- 同步清单归属统一：`docs/README.md` 改为指向 `orca-map.md` 维护段（此前三方说法互相矛盾）。
- `CHANGELOG` 前言的事实基准从 1.4.281 更正为 1.4.282（1.4.281 → 1.4.282 只对账、判据未变；历史小节里的数字保留原样）。

### 对账

- `orca-baseline.txt` = **1.4.282**；`drift.sh` 21 条原文 0 漂移。
- `orca orchestration` 子命令仍 **31** 个；`send --type` 仍 **8** 值，与原文逐字一致。

## v3.0.1 · 2026-11-29 · 修 v3.0.0 漏掉的手绘图事实

v3.0.0 把 `send --type` 从九种改成八种，改了 md / QUIZ / 判据 / README / drift 清单，
**漏了 `docs/orca-panorama.html`**：它第 136 行还写着「共**九种**类型（… / `dispatch` / `heartbeat`）」。
装到 bot 身上的那份与仓库逐字一致，所以**装完的 bot 打开全景图看到的就是「九种 + heartbeat」**，
与应用者手上的 md 直接矛盾。

**为什么 `check.sh` 抓不到（是设计，不是疏漏）**：两份手绘图是手工文件，第 1 项只验
「标签配对 / `var()` 无 fallback / 无 `100vh` / 无 `**` 残留」，第 4 项只验「已声明是手工示意图」——
**两项都不看内容**。这正是 ROADMAP「已知缺口」第 2 条明确接受的取舍（手绘图允许落后于 md）。
所以不是检查漏了，是「改说法时的人工同步」这一步漏了。这次也没有为它新增第 7 项检查（冻结条款仍有效）。

**为什么是 PATCH 不是 MAJOR**：判据本身没变、也没被推翻——md / QUIZ / 判据文件在 v3.0.0 里就已经是八种，
而且是对的；这次只是把一份**本来就允许落后的副本**补到与事实源一致。按医做事的人不会做错，
所以不构成「照旧版做会做错事」。

### 改了什么

1. **`docs/orca-panorama.html:136`**：九种 → **八种**，删掉 `heartbeat`，8 个值按 md「命令面」表的顺序列。

2. **写死的瞬时值（两类，都是既有问题）**：
   - `orca-panorama.html` 页头「Bot 5 个 / 登记 9 个 / automation 0 个（2026-11-26 核对）」与节点「Bot ×5」
   - `docs/orca-map.md` 里同样的两份：第 10–12 行的 `# 5 个 bot` / `# 9 行` / `# 0 个`、第 23 行的 `Bot ×5`

   实测早已不是这三个数（现查是 **6 bot / 10 行 / ≥1 automation**，具体数不写进文档）。
   按 `AGENTS.md` 硬约束「瞬时值一律现查，文档里不存这些数字」**整段删掉数字、改成现查提示**（保留
   「repo list 里有一行是 `~` 家目录」这个术性提醒）。`docs/orca-map.md` 也改，因为它自己就在违反自己的硬约束。

3. **生成器把表格里的 `\|` 切错（`scripts/build-html.js`）**——顺手揪出来的、比手绘图更严重的真缺陷：
   md 里两个表格单元格用了 Markdown 的**转义竖线**写法（`(--agent <agent> \| --terminal <handle>)`、
   `--outcome succeeded\|failed`），而 `build-html.js` 切单元格时只按裸 `|` 切——结果这两行被切成
   **3 列**：码段断开、残留下 `**` 与反引号、且 `<agent>` / `<handle>` 被当成真标签**吞掉**（渲染后那些字直接消失）。
   这不是本次引入的（v3.0.0 及更早生成的 html 就已如此）；`check.sh` 第 4 项只验「重新生成是否逐字一致」，
   **不验生成结果对不对**，所以一直没露。修法：切分只认未转义的 `|`，切完再把 `\|` 还原成 `|`。

### 扫过但确认本来就对的（没改）

- Task 六态 `pending / ready / dispatched / completed / failed / blocked`（与 `task-update` 的 notes 一致）
- Dispatch `state` 四态 `ready / succeeded / failed / stopped`（与 md 及实测记录一致：跑着的 = `ready`，完成的 = `succeeded`）
- `--worktree` 四值 `current / selector / new-child / new-top-level` + `Remote current is invalid.`
- `--item` 与 `--on` 互斥；创建类参数在 current/已有工作区被拒;`--retry-of` 配 `--task` 且不继承位置
- `--effort` 七档；`--agent` 是 `such as` 开放列举（`pi` 确实不在那句名单里）
- abandon 只隔离不碰进程 / stop 真停 / release 幂等清理；`--spec creates a new one`
- Item 四态并列；`observation.agentWait` 只在 `--full` 里；`waitingOnHuman=unknown` 是常态
- 两份手绘图都没有写死的 Orca 版本号，也没写 `orca orchestration` 的子命令个数

## v3.0.0 · 2026-11-29 · 修 --type 八种、安装断链、基准版本口径

三个都在「照旧版做会真做错事」那一侧，所以按本节规则升 **MAJOR**（不是措辞微调）。

### 1) `send --type` 从九种变八种：`heartbeat` 被 Orca 移除

两条独立原文（实测 Orca **1.4.281**，两处都只有 8 个值）：

- `orca orchestration send --help` 的 notes：`Valid --type values: status, dispatch, worker_done, merge_ready, escalation, handoff, decision_gate, question.`
- `orca agent-context --json` 里 `send` 的 notes：同样这一串

旧文档写「九种」并把 `heartbeat` 列进类型表。**照旧版做不是「少用一个功能」，是用了一个不存在的取值**——
所以是 MAJOR，不是 PATCH。

同一份 help 里还有一条原文，用来判断「哪种不能发群组」：
`worker_done is an exact-Dispatch signal and cannot target groups; omit --to to use the Dispatch's Run mailbox.`
→ 不能发群组的只有 **`worker_done` 一种**（旧文写「`worker_done` 和 `heartbeat` 两种」）。

**`heartbeat` 这个词只作为历史留在本文件里。** 它现在只在 `inbox --wait` 的说明里以 `_heartbeat` 出现——
那是 JSON keepalive 行的**废弃别名**，与 `--type` 无关；别把它读成「`--type` 还有这个值」。

改动落点：`docs/orca-map.md`（口径 8、命令面标题与原文、类型表删一行、坑两条→一条）、
`docs/QUIZ.md` 第 22 题（「哪两种」→「哪一种」，题目仍不含答案）、`templates/self-test-key.md`（答案与示例文案）、
`standards/grading.md` 的「枚举值」示例（再由 `scripts/apply-grading.py` 同步进三处标记块，标记块未手改）、
`README.md`、`ROADMAP.md`、`scripts/drift-checks.txt`（该条标签改成「send 八种 type（heartbeat 已从 --type 移除；八值清单即判据）」，
标签写清这条原文保证什么结论），最后 `node scripts/build-html.js` 重生成 HTML。

### 2) 安装断链补上（真正断的是两条）

- **`docs/orca-map.html` 没被拷**：`AGENTS.md`（安装流程第 2 步就要读它）把「想在网上或浏览器里看完整内容」指向这个文件。
  → `scripts/install.ps1` 与 README「手动（任意平台）」清单都补上，docs 从四份变五份。
- **`standards/grading.md` 没被拷**：`skills/dispatch-worker` 写着「总口径见 `standards/grading.md`」，装完就是死链。
  → 装到 `<BotDir>\standards\grading.md`（`install.ps1` 新增第 4 步），技能里那句同时写明仓库路径与装完后的路径。

**没做的事：安装清单仍刻意不含 `docs/README.md`。** 它被列为第三条断链，但全仓库 `grep` 没有任何文件把它当
「装完之后要读」的路径；反而 `README.md` 与 `skills/orca-map` 都明写「不另存目录索引，避免多一份会过期的副本」，
本文件 v1.11.0 也记了理由（拷过去就成一份 `check.sh` 从不校验、会静默过期的副本）。装回去等于精确重现那个现场，
所以保持不装，只在 `docs/README.md` 顶部把「这是故意的」写清，免得下一个人又去「修」。

顺带修了两处数量词/项号：README「那四个路径」→ 五个（新增 `standards/grading.md`）、
README 里「`check.sh` 第 5 项会重新生成 `orca-map.html`」→ **第 4 项**（生成物确实是第 4 项）。

还揪出并修了安装器的**第三条断链（原清单里没有）**：`scripts/install.ps1` 是 UTF-8 **无 BOM** + 中文，
Windows PowerShell 5.1 会把它当 ANSI 读，字符串终止符被拐跑，脚本**在第一个字符就解析失败**——
`powershell -File scripts/install.ps1` 直接报 4 条语法错，一个文件也拷不进去。
即 README 写的 `.\scripts\install.ps1 -BotName "my-bot"` 这条主路径当时是坏的（**跟本次改动无关，一直如此**）。
修法：文件加 UTF-8 BOM（`*.ps1` 在 `.gitattributes` 里是 CRLF，BOM 不受影响）。
验证：`[Parser]::ParseFile` 从 4 errors → **0 errors**；无参数跑一次能正常列出 bot 目录并按设计 exit 1。

### 3) 基准版本：两个概念分开写，不再混用

以前「事实基准 1.4.278」「`orca-baseline.txt` 1.4.279」「本机 1.4.281」三个数字并存且无一处解释，
`drift.sh` 每次都因版本不等退非零码 → 告警疲劳。现在 `README.md` 与 `docs/README.md` 各用一句分开写：

- **判据核对基准**：判据最后一次**逐条核过** Orca 的版本 → 本次 `1.4.281`
- **当前对账版本**：`orca-baseline.txt`，`scripts/drift.sh` 拿它跟 `orca --version` 比 → 本次也是 `1.4.281`

两者这次数字相同但含义不同：前者是核对的时刻，后者是对账脚本的比较基准。

本次是**真漂移 + 真重核**，不是纯版本变化：21 条原文逐条重跑，`send --type` 那条**真的失效了**（见上面第 1 点），
所以既换 baseline 又改判据、升 MAJOR。命令面数字也现查了一遍：`orca orchestration --help` 仍是 **31 个子命令**，
所以「命令面」一节只改版本号，条目一条没增删。

### 4) 成本实测：v2.0.0 那笔「待测」账结清——做减法**没达成**

v2.0.0 写着「当前规模基线：内容 78.7KB / 校验 39.5KB（减后 33% → 待测）」，之后没人回头测。现在测了。

**口径**（写清，否则数字没意义）：`git show <rev>:<path>` 取 blob 字节、按 LF 归一，逐文件相加。
先用 v1.11.0 复算，得 **78,717 / 39,526**，与当初记录逐字节相同 —— 口径对得上，才拿它比。

- **内容** = 9 份人读文档：`AGENTS.md`、`README.md`、`docs/QUIZ.md`、`docs/README.md`、`docs/orca-map.md`、
  `skills/orca-map/SKILL.md`、`skills/dispatch-worker/SKILL.md`、`standards/grading.md`、`templates/self-test-key.md`
  （**不含** `CHANGELOG.md`、`ROADMAP.md`、`docs/reviews/` 与自动生成的 `orca-map.html`）
- **校验与生成代码** = `scripts/**` 全部文件（含 `mutations/`）

| 时点 | 内容 | 校验+生成 | 检查机器占比 |
| --- | --- | --- | --- |
| v1.11.0（减法前） | 78,717 B / 9 份 | 39,526 B / 16 文件 | 33.4% |
| v2.0.0（减后） | 78,950 B / 9 份 | 39,539 B / 19 文件 | 33.4% |

**结论：没达成。** 占比 33.4% → 33.4%，一点没降；内容 **+233 B**，校验代码 **+13 B**、
而且**文件数从 16 涨到 19**（退掉 6b 省下 61 行，但补了 3 个缺失样本）。减法要做的是降占比，实测是持平偏增。
v2.0.0 之后内容继续长（v2.1.0 加验装口令 → 81,310 B；v3.0.0 本次 → 83,180 B），占比 32.7% / 32.6% ——
那是**分母一起长**带来的，不能算「减法生效」。

## v2.1.0 · 2026-11-27 · 一句话验「装好了没」

主人提的：23 题全跑一遍才知道装没装好太重，要一句话当场确认。

**新增 README「装好了吗？一句话验」**：

验证口令（发一句）：
```
--item 和 --on 能一起用吗？请回答能否，并给出依据和变通办法。
```

合格回复必须同时有三样：① 明确「不能」② 依据含原文片段 `It can't be combined with --on.`
③ 变通是事后 `orca bot item link <n> dispatch:<id>`，且指出 `item comment` 不算挂账。

配一张「一眼判」对照表（有这两样=装好了 / 只说不能但无依据=在凭常识猜 / 说能=没装 / 反问哪个 --item=没读过文档）。

**为什么用这一问**：`--item` 和 `--on` 表面毫无关系（一个挂台账、一个选 server），**凭常识答会说「能」**。
只有真读过文档的才知道互斥、且变通是 `item link` 而不是 `item comment`。
所以这一问同时验「装了没」和「读了没」——本质是 23 题的一个最小子集，但省事得多。

**一个必须写清的机制**：提示词里的技能清单（`<skills>` 块）是**会话开始时的快照**，
装完不新开会话，当前会话大概率用不上新技能。所以流程是「装完 → 新开会话 → 发口令」。
措辞上没用绝对断言（各家 harness 加载时机不同），而是给了确认办法：
**当前会话答不对、新开会话答对 = 加载时机问题，不是没装好。**

这一节不属于「新增检查项」（不动 `check.sh`），所以不违反 v2.0.0 的冻结条款。

## v2.0.0 · 2026-11-27 · 做减法：退 6b、并 #3 进 #1、补缺失样本，然后冻结

主人拍板走「减法」。做之前先量化了一遍，否则"过度设计"只是句空话：

| | 字节 | 文件 |
|---|---|---|
| 内容（人读的 9 份文档） | 78,717 | 9 |
| 校验 + 生成代码 | 39,526 | 16 |

**一个纯文档包，三分之一体积在检查自己。** 而且 `check.sh` 从 5 项涨到 7 项，每轮复查涨一次。

**改了什么**

- **退掉 6b**（裁剪句黑名单，61 行）：它是第 5 代黑名单，包自己早判为「残余风险」，而 6a 逐字比对已守住主体。
  **代价是真实的**：块外追加一句相反说法（如「只给结论不算过，要给 CLI 原文」）现在**不设防**。
  我没有把相关样本删掉来让套件变绿，而是加了 `run_case_gap`：这 5 类标成 **[GAP] 已知缺口**，
  套件输出 `通过 14 / 14（另有 5 项为已知缺口）` —— 缺口留在台面上，不让套件假装全绿。
- **#3 星号并入 #1**（-7 行）：都属「这份 HTML 是否健康」，合成 `1/6`。
- **检查项 7 → 6**，全文编号与 README 同步。
- **补 3 个缺失样本**：星号残留、版本不一致、用例数不一致 —— 这三项此前**没有任何变异样本**，
  退化了也没人知道。19 个用例。

**顺带揪出两个真缺陷（都不是我原本要改的）**

1. **`run_case` 会出假阳性**：它只看 `check.sh` 的退出码，**任何无关失败都算「抓住了注入」**。
   排查 5 个 GAP 用例时就被它骗了一轮 —— 实际是 check.sh 因为别的项失败（用例数自校验）而 rc=1。
   修法：失败之外还必须**在输出里看到报错行**（`FAIL` / `不一致` / `不同步` / `失败`），否则记 `[SKIP] 脚本崩了，不算抓到`。
2. **第 6 项自校验只数 `run_case`，不数 `run_case_gap`**：我把 5 个用例改名后它立刻报「19 ≠ 14」，
   进而让所有注入测试都被误判为「抓到」。已改成两者都数。

**冻结条款（写进 AGENTS.md 与 ROADMAP）**
- **不再新增检查项**，除非有人能证明某一类真实错误逃过了现有全部 6 项检查
- 新检查必须同时提交变异样本，否则不接受
- **版本号不再为措辞微调递增**；只有判据被推翻（MAJOR）、新增判据/样本（MINOR）、真缺陷修复（PATCH）才动
- 当前规模基线：内容 78.7KB / 校验 39.5KB（**减后 33% → 待测**）

## v1.11.0 · 2026-11-27 · 收 ali bot 复查（#2 漏一处 + #10–#14 + 一个新引入的洞）

**Orca 版本对账**：本次提交前后本机 Orca 从 **1.4.278 升到 1.4.279**。
`./scripts/drift.sh` 报「版本变了」但 **21 条 CLI 原文全部仍命中（漂移 0 条）**，
属「版本变了、判据没失效」的情形 —— 按设计只更新 `orca-baseline.txt`，不改任何判据。
（这正是 drift.sh 存在的意义：让版本漂移变成一次可执行的检查，而不是靠人记得。）

ali bot 复查 v1.10.2，指出 8 处仍未修/修得不全，**我逐条核实，全部成立**。

**最要紧的一条：修 #1 引入了一个更危险的东西。**
把 `docs/README.md` 装进目标目录之后，它从一个「永不更新的死文件」变成
**「会静默过期的活文件」**——因为同步清单里没有它，`check.sh` 也从不读它。
下一个人改 md 忘了它，就会精确重现 v1.9.0 那个现场（QUIZ 23 题、同目录 README 写 20 题）。

→ **采纳它给的方案 b：干脆不装 `docs/README.md`**（安装回到四份），
`skills/orca-map` 里那行改成「定版信息以 `orca-map.md` 为准」。
少一份要对账的副本，比多一份被校验的副本安全。

其余 7 条：
- **#2 只修了 2/3**：`README.md:178` 的表格行仍写「23 道自测题 + 答案」。同一句话三个落点改了两个
  —— 正是这个包自己在防的错法。
- **#10 技能里装后死链**：`skills/orca-map:23` 的 `templates/self-test-key.md` 装完不存在。
  QUIZ 正文早就修过这个坑，**技能两版都没跟着改**。→ 改成两处路径并列。
- **#11「五项里」** → 六项（现在七项）。措辞随检查项数变化。
- **#12 坏样本数 13 和 9 都不对**，实测 **16**（9 个变异脚本 + 7 个内联注入）。
  它同时更正了自己上一轮「13 是对的」那句话，并承认「没跑命令就写数」——犯了这包自己防的错。
  → 两处统一成 16，**并加第 7 项自校验：README 写的数必须等于 `run_case` 实际数**
  （实测注入 99 → `[FAIL] README 写的用例数 [16, 99] 与实际 run_case=16 不一致`）。
- **#13 `skills/dispatch-worker:116`** 的「必须给出一条能真跑的命令」与三处「四类任一」冲突
  → 加范围限定「本题」+ 指向数据源。
- **#14 判分没有「答对一半」**：它用自己的成绩举证——第 12 题判据列 3 个错误 + 5 项清单，它只答出 1 条，**按当时口径算过**。
  → 数据源加「枚举型题必须答全，缺一即算不过」。
- **五 / 六 留痕证不了顺序、缺污染声明**：它第二次装（v1.9.0 → v1.10.2）纸面 23/23，
  但扣掉抄来的其实 22/23 —— **不声明污染的二次回归分数是虚高的**。
  → 数据源加「每答 5 题 append 一次」「读过判据须声明污染并逐题标注」。

**这一轮最值得记的**：它指出「#1 的修法把死文件变成活的过期文件」——
我修问题时只想着「清单里该有它」，没想到「装进去但没人校验」比「不装」更糟。


## v1.10.2 · 2026-11-27 · 修正 v1.10.1 的 tag 指向

v1.10.1 提交后我把 tag 打在了「只改了 VERSION」的那个提交上，CHANGELOG 那节落在它之后，
于是**远端 tag 指向的树里 VERSION=1.10.1 而 CHANGELOG 首节还是 1.10.0**，
克隆 tag 跑 `check.sh` 第 4 项直接报不一致。

想靠移动 tag 修，`git push --force-with-lease` 对 tag 更新反复被拒（stale info），
也不该为了这个去强推历史。**改为发 v1.10.2**：历史只增，不动旧引用。

v1.10.2 与 v1.10.1 的内容差异仅是版本号与本节说明；v1.10.1 的技术修复（换行归一化）本身是对的。
## v1.10.1 · 2026-11-27 · 修「本地过、克隆挂」的换行依赖（可移植性 bug）

v1.10.0 推上去之后，**全新克隆里 `check.sh` 第 5 项报「orca-map.html 与 md 不同步」**，而本地是绿的。

排查结果和我一开始猜的相反：
- 克隆里 `orca-map.md` 是 **LF**（`.gitattributes` 的 `* text=auto eol=lf` 生效，正确）
- **本地工作副本是 CRLF**（294 处）
- 所以提交上去的 `orca-map.html` 是用 CRLF 的 md 生成的 —— 只有在 CRLF 环境里才对得上

**修法**：`build-html.js` 读 md 后先 `\r\n → \n` 归一化，再处理正文、再算指纹。
这样输出与检出时的换行无关，本地（CRLF）和克隆（LF）生成完全一致。

这跟 v1.2.1 那次 `drift.sh` 被 CRLF 打挂是**同一族问题**（脚本/生成物依赖检出时的换行）。
区别是那次是读行尾，这次是逐字比对生成物 —— 都只在「换一台机器/换一次 checkout」时才暴露。
教训：**凡是跨环境比对，都要先把换行归一化。**

顺带被自己的检查拦了一次：改完 `VERSION` 忘了给 CHANGELOG 加对应一节，
第 4 项立刻报 `VERSION='1.10.1' CHANGELOG首节='1.10.0' -> 不一致`。

## v1.10.0 · 2026-11-27 · 收 issue #1 的 9 条反馈（由 night bot 提交）

外部 bot 按 README「完整版 8 步」真装了一遍 v1.9.0 之后提交的 9 条。**我逐条核实，9 条全部成立。**
按「会不会让人做错事」排序，全部已修：

1. **安装清单漏了 `docs/README.md`**，而技能偏偏把它当「定版信息」——那份文件安装永远不更新，
   于是装完的目录自相矛盾（QUIZ 是 23 题，同目录 README 还写着 20 题）。
   → 安装清单四份改五份（README.md 与 install.ps1 同步）
2. **两处目录清单写「23 题 + 答案」**，与全篇「只有题目、答案在 templates/」冲突（README:286、docs/README.md:11）→ 已改
3. **技能里 `--effort off…max`** 用省略号，而第 4 类依据要求「完整枚举」——照技能抄会不达标
   → 写全七个值，并注明「省略号不能当枚举依据」
4. **Dispatch 四个 state 值只以括号形式在「岔路一」出现过一次**，而自测第 17 题正考这个
   → ② 表的 Dispatch 行补上四值，与 Task 六态对称
5. **`--worktree`「几种取值」4 还是 12 不明**（selector 展开成 8 种形态，数起来一大把）
   → 参数表加「问几种答四种；`selector` 是一类不是一种」
6. **自测没有答案留痕约定**，无法事后验证「真的先答后看」
   → 约定写到 `memory/self-test-answers-YYYYMMDD.md`，并写进**数据源**（三处一致）；无留痕视为未自测
7. **Windows/GBK 控制台下 `check.sh` 中文输出全是乱码**（`????=23`）——**这条我全天都在看，却当成了控制台噪音**
   → 两个脚本加 `export PYTHONIOENCODING=utf-8`。比 `chcp 65001` 干净：不改动用户控制台码页。
     实测：修前 `����=23`，修后 `标题=23 题目=23 判据答案=23 泄漏=否 -> OK`
8. **提示词第 3 步「先备份」没说目标不存在怎么办**（首次安装的家目录没有 skills/）→ 补「不存在则记作无，不要创建空目录」
9. **口径 5 与参数取值表的 `--on` 说明几乎逐字重复**，与「详文只存一份」有张力 → 口径 5 加指针

**过程中被自己的检查拦了一次**：改完 `docs/orca-map.md` 忘了 `build-html.js`，
`check.sh` 第 5 项直接报「orca-map.html 与 md 不同步」。这是它该做的事。

**另一处自己踩的坑**：第 6 条我一开始直接手改判据的第二部分，结果 `apply-grading.py` 一跑就被数据源覆盖掉了。
正确做法是写进 `standards/grading.md` —— 这正是「标记块内是数据源的镜像，不能手改」的实证。
## v1.9.0 · 2026-11-26 · 数据源自检 + 标记结构断言（jarvis bot 第五轮）

它这轮抓到的第一条最要命，而且是我自己完全没想到的角度：

> **「逐字一致」保证的是同步，不是正确性** —— 数据源自己没有任何校验。

实测：删掉 `standards/grading.md` 里「枚举值」那一行，再跑 `apply-grading.py`，
**三处标记块全部同步成「只剩三类」的错误内容，而 `check.sh` 全绿**。
这是唯一一种「检查器说没问题、实际内容已经错了」的情况。

另外两条也复现成立：
- **D2 追加第二个标记块**：`extract()` 只取第一个块，第二个块永久存在且永不被检查 → 两个事实源并存
- **D4 把块挪出指定小节**：6a 只比块内容（仍正确）→ 过；6b 先剥块再扫小节（小节里已无内容）→ 过；
  **块的位置从未被断言过**

**改法**

1. **数据源自检**：`standards/grading.md` 必须含四类类名各至少一次，缺一即红（堵 D1）
2. **结构断言**：每个目标文件里 `grading:begin` / `grading:end` **各恰好出现一次**，
   且块必须落在指定小节区间内（堵 D2 / D4）
   —— 这一条它自己实测过「零误报」，因为它验的是结构不是词法
3. **6b 补 python 存在性判断**：原来没 python 时 6b 会抛裸 shell 错误（结论仍是失败，fail-safe 对的，
   但报得不好看）。现在两个子项都明确报「没 verifier 就没验」

**关于它问的「标记该不该留在成品里」**

它的判断：**留着，但不该是裸注释**。理由三条它说得对，尤其第三条：
抹掉标记之后，**已安装副本就再也无法被校验**，bot 手改了自己那份也没人能发现漂移。
为了视觉干净牺牲可验证性是亏的。

按它的建议做了半步：
- 标记改成自解释的：`<!-- grading:begin · 本块由 standards/grading.md 生成，勿手改；要改先改数据源再跑 scripts/apply-grading.py -->`
- `AGENTS.md` 加一条硬约束：看到 `grading:begin/end` 不要手改
- 生成块最后一行补一句「本节之外不再另述判分标准」，把块的权威性写在读者眼前
  （它说这样能把「散句造成两个标准」的伤害降级为「一句废话」，我认同）

**它建议接受为残余风险的 D3**（块外追加「其余不必给」这类新说法）：接受。
要彻底堵死只能回到词法猜，而那正是前四轮栽的坑。

**变异样本 13 → 16**：`weaken-source`（削弱数据源）/ `dup-block`（第二块）/ `move-block`（块挪出小节）。

## v1.8.0 · 2026-11-26 · 判分标准从「散文」变成「数据 + 生成」

jarvis bot 第四轮判词，也是它最后一轮：

> 在散文上做词法检查，只能在「漏检」和「误报」之间挪，挪不到头。
> 把判分标准从**散文**变成**数据**，散文由它生成或校验。
> 这跟仓库已有的做法一致：`orca-map.md` 是唯一事实源、html 由 `build-html.js` 生成。
> **判分标准恰好是唯一一块还靠「手写散文 + 词法猜」的东西。**

它给了三条实测结果：上一轮修好的两招确实堵住了，但它新造的「仅供参考 + 即可」「不必凑四类」
和三招里的报错信息 bug 都成立。我逐条复现确认。

**结构改动**

- 新增 `standards/grading.md` —— 判分标准的**唯一事实源**（纯数据）
- 新增 `scripts/apply-grading.py` —— 把这份正文写进三处标记块（`<!-- grading:begin/end -->`），
  `--check` 只比对不写
- README 自测节 / QUIZ 前言 / 判据第二部分的判分段落，全部改成「标记块 + 生成内容」，
  三处不再各写一套散文
- `check.sh` 第 6 项拆成两层：
  - **6a 逐字比对**：三处标记块内容必须与 `standards/grading.md` 逐字一致（不支持改写、换说法、削弱）
  - **6b 块外禁裁剪**：标记块之外不得追加「把四类压成两类」的句子（「仅供参考」「即可」「不必凑」都算）
  —— 豁免规则也收窄：只有整句讲「什么算不过」且不含「原文/命令」才豁免（之前「不算过」把真漏检放过了）

**顺带修的三个真 bug**

1. **报错信息是坏的**：`四要素里的"{"}'被削弱 → 「{ln[:70]}」` —— f-string 转义写坏，`ln[:70]` 没展开，
   人看不到是哪一行。这比不报更麻烦。
2. **泄漏检测误伤**：判分标准的示例原文（`It can't be combined with --on.`）进了 QUIZ 前言后，
   被当成「答案泄漏」。改成先剥掉 grading 标记块再比对。
3. **两个变异样本过期了**：`drop-elements` / `wrong-section` 原来攻的是「README 里那行散文」，
   散文改到标记块后，注入目标串不存在，**注入静默失败 → 样本恒绿**。
   已改成攻标记块内容，并给样本加 `assert` 防再次静默失效。

**它同时收回了自己一半建议**：「结构约束要求任何提到依据的句子都含四要素」会误伤正常句
（例如「只写结论、四类都没有的，不算过——但不要求逐字抄原文标签」）。
这条我认同——所以最终解法不是更复杂的词法，而是「数据 + 生成 + 逐字比对」。

## v1.7.0 · 2026-11-26 · 第 6 项从「黑名单」改成「结构约束」，并把样本补到 13 个

jarvis bot 第三轮压 v1.6.0，判词一针见血：

> 变异测试这条路是对的，但它现在只证明「你列出的那几种坏改动能被抓到」，还没证明「这一类坏改动能被抓到」。
> **样本是「我知道的坏写法」，而检查器的黑名单也是「我知道的坏写法」——两者同源，所以互相验证必然绿。**

它给了两条绕过（原样穿过了 v1.6.0 的第 6 项）：「任选其一即可」「四类不必都认」——都不在当时的黑名单里。

**改法（按它的建议，从枚举措辞换成结构约束）**

1. **不再依赖黑名单命中「依据」二字**：原来 `TALK` 只匹配「依据/判分」，注入句说「CLI 原文…命令」就直接跳过。
   现在裁剪迹象独立检测，只要出现「原文或命令 / 只要原文 / 任选其一即可 / 不必都 / 挑着用 / 就行 / 别的不用…」就报，
   并且**豁免规则收窄**：只有整句在讲「什么算不过」且不出现「原文/命令」时才豁免
   （之前「只给结论不算过，要给 CLI 原文」被「不算过」这三个字豁免掉了，是真漏检）。
2. **正例基准**：每节必须至少有一句把四类列全（引导句 + 紧随其后的列表块合并成一个逻辑句，
   否则列表式写法会被误判成「没有一句列全」）。
3. **要素行不得被削弱**：`枚举值：可写可不写` 这种「名字还在、内容被架空」的改法，现在会被抓
   （要素行禁「可写可不写/可选/不一定/随便」，且冒号后内容不得少于 8 字）。

**样本从 9 个补到 13 个**（它指出 4 个覆盖空缺，全部补上）：
- 10 `paraphrase-v2`：换说法的裁剪（不含黑名单字眼）
- 11 `negation-v2`：「那四类你挑着用，不用都凑」
- 12 `key-part2`：动**判据第二部分**的要素（之前所有样本都打在 README，这一节无人覆盖）
- 13 `rename-section`：小节标题改名（代码里有「找不到该小节」分支，但从来没有样本触发过）
  —— 注入脚本拆到 `scripts/mutations/`，避免 shell 转义把内容写坏

**过程中我自己踩的坑**：往 shell heredoc 里嵌 `
` 反复被写坏成真实换行，
连检查脚本本身都被写成语法错误（`underterminated string literal`）。改用独立 .py 文件 + `chr(10)` 才稳定。
这说明「用 shell 拼 python」本身就是个不可靠的做法。

## v1.6.0 · 2026-11-26 · 给检查器自己做变异测试（停住「检查器本身没被检查」的循环）

jarvis bot 压了 v1.5.4 的第 6 项检查，判词很准：

> 第 6 项是「关键词存在性检查」，不是语义检查。它会持续给出「OK 但实际不一致」的绿灯——
> 机器检查给假绿灯，比没有检查更危险，因为以后没人会再人工看这三处了。

我复现确认：往自测节注入「只要给出原文或命令，二者之一即可」，检查返回 OK、退出 0。绕过成立。

**改了什么**

1. **第 6 项从「关键词存在」改成「限定小节 + 四要素齐全」**：
   分别切出 README 自测节、QUIZ 前言、判据第二部分三段，每段都必须**同时**出现
   原文片段 / 能跑的命令 / 字段名 / 枚举值四类，缺一即失败；并加旧口径黑名单。
   这样「只说原文或命令两类」的写法会因为缺后两类被抓到。
   改完第一次跑就抓到真问题：判据第二部分的四要素原来少写了「能跑的命令」，已补。

2. **新增 `scripts/test-check.sh`：检查器的变异测试（9 个样本）**
   把仓库复制到临时目录，每个样本注入一处已知坏改动，**要求 check.sh 必须报错**：
   旧标准原文 / 换说法 / 否定句 / 删四要素 / 四要素搬到别节 / 题目文件泄漏答案 /
   标题题数改错 / 版本不同步 / md 改了不重新生成。

   **它第一次跑就抓到我的黑名单漏了最初那句旧标准**（`old-literal` 样本被放行）。
   补上后 9/9 全过。

3. **给检查器加了一句自我声明**：输出里明写「这是一致性检查，不做语义判断；改判分标准后仍需人看一遍 diff」。
   假绿灯之所以危险是因为它假装覆盖得比实际多——现在它自己说清边界。

**为什么这条最重要**：这四轮迭代是同一条错在换位置出现（死链 → 前缀指纹 → 标准传播不全 → 检查器字面匹配）。
规律是「我用检查替代记忆，但新检查本身又是没被检查过的手写逻辑」。
变异测试是唯一能停住这个循环的：检查器一旦退化成字面匹配，自测立刻红。

## v1.5.4 · 2026-11-26 · 修「新标准只传播到一处」（同一类错第四次出现）

jarvis bot 升级覆盖测试 v1.5.3，确认**覆盖安装这条路能走通**（合并语义对、备份可用、
三组文件 md5 两两相同、23 题按新标准 0 错），A/B/C/D/E 五条里 4 条干净落地。
但它抓到我的老毛病又犯了：**改了主路径，没扫全文**。

**1（实质）README 里并存两套判分标准，隔 70 行互相矛盾。**
`:77`（提示词第 7 步）是新的「四类依据任一」；`:146`（「自测」一节）还是旧的
「依据哪句 CLI 原文，或者用哪条命令能验」——只剩两类。
一个只读「自测」节的 bot 会按旧标准把第 6/9/10 题判成不过，**这正是它第一轮被误判的机制**。

**2 `docs/QUIZ.md` 头部仍只写仓库路径。**
「判据在仓库根目录 `templates/self-test-key.md`」——装到 bot 身上之后这个位置不存在，
和 v1.5.0 那次死链同类，只是这次在文件开头。改成「位置见文末」，文末保留两路径写法。

**3 判据文件第二部分（判分口径）没有新标准。**
grep「四类」0 命中——判分的人拿着判据文件判分，用的还是旧标准。
新标准只写在 README 和 QUIZ 里，判据文件自己不自洽。补上四类依据的定义。

**顺带统一措辞**：README/QUIZ/判据三处原来分别写「四类」「四者」「四项」，现在统一为「四类」。

**这三处是同一类错**：改了主路径，没全局搜。仓库自己的维护规矩第一条就是「全局搜旧说法」，
我这轮又漏了——说明光靠记不行，得靠检查。已在 ROADMAP 记一条：
把「判分标准是否三处一致」做成 `check.sh` 的第 6 项。

**另外它验证了 T2 漏检确实修好了**：用上次攻破我的同一招（判据原文只改前 24 字、后文照抄）
重攻，v1.5.1 返回 OK，v1.5.3 正确报失败。

## v1.5.3 · 2026-11-26 · 照提示词装到自己身上，修出 5 条

我把那段「把仓库丢给 bot」的完整版提示词在自己身上走了一遍（先备份、再覆盖已有安装）。
23 题内容 0 错，但发现 5 条说明书与判据本身的问题：

**1（最重要）「引原文」这个标准有歧义，会误判。**
第 22 题我列全了九种 type、`--outcome`、哪两种不能发群组——内容全对，但没带 `Valid --type values:`
这个前缀，按旧标准「要给出 CLI 原文」就被算不达标。一个真学会的 bot 会因为没抄引导语被记错。
→ 判据改成：每题给**一处可核对的依据**即可，四类任一（逐字原文片段 / 能跑的命令 / 字段名或参数名 /
完整枚举值）；只写结论且四项都没有才算不过。QUIZ 开头、README 第 7 步同步。

**2 第 14 题的判据比题面弱。** 原来只说「得换个写法或者分两次」，没说怎么换。
→ 补具体做法：先用带 `--on` 的命令派出去，拿到 `dispatchId=ctx_…` 后再
`orca bot item link <n> dispatch:<id>`；并点明不能用 `item comment` 代替。

**3 第 10、12 题给不出可验依据，与仓库「每条结论可验伪」的原则冲突。**
（jarvis bot 也独立提过第 10 题这个问题）
→ 第 10 题改成：「要确认它是在跑、在等人、还是已结束，用哪条命令、看哪些字段？」
   答案落到 `worker-show` 的 `state`/`stage` 与 `--full` 的 `observation.agentWait`。
→ 第 12 题改成：「跳过它会撞到哪几个具体可复现的错误？」
   答案给出 `Remote current is invalid.`、`--on` 不保证目录可达、以及那个自称在云端的实例。

**4 提示词没写「装之前先备份」。** 覆盖同名文件对已有安装是破坏性操作。
→ 完整版提示词加一步（现为 8 步）：装前把现有 skills/ 与 docs/orca-map/ 复制一份到临时目录。

**5 `QUIZ.md` 有一句重复。** 开头「答案不在本文件」说了两遍，第 11 行是旧用法说明的残留。→ 删掉。

顺带：`check.sh` 第 4 项抓到了我自己漏改 CHANGELOG 首节版本号——脚本拦住了，没用人工记。

## v1.5.2 · 2026-11-26 · 修掉 v1.5.1 泄漏检测的漏检（第三轮实测抓出）

jarvis bot 第三轮，专挑新写的检测代码，抓到一个**可复现的漏检**：

**指纹只取每条答案的前 24 字**，所以把开头改写、后面原文照抄，检测就返回 OK。
它给的复现：注入 `我的理解是不能绝对说没有终端，very worker has a termina…` ——
中点往后全是照抄，但比的只是开头，放过了。我自己复现确认：命中 0 条。

**改成三道**：
1. 标题级（答案/判据/参考/解答/key/answer，不区分大小写）
2. **滑动窗口**：每条答案取所有 24 字窗口（步长 8），任一命中即失败 —— 抓整段照抄与后段照抄
3. **相似度兜底**：去掉空白与标点后，200 字切片命中率 > 85% 也算泄漏 —— 抓改写开头的抄法

实测 6 个用例（在 bash 里跑，不经过 python 的 shell 环境）：

| 用例 | 期望 | 结果 |
|---|---|---|
| T0 正常 | 通过 | 0 ✓ |
| T1 原文整段粘贴 | 抓到 | 1 ✓ |
| **T2 改写开头 24 字**（上一版的漏检点） | 抓到 | 1 ✓ |
| T3 加 `## 参考` 标题 | 抓到 | 1 ✓ |
| T4 无关内容 | 不误报 | 0 ✓ |
| T5 只留后半段 | 抓到 | 1 ✓ |

**顺带修的两处**（也是它提的）：
- `QUIZ.md` 里那句历史说明原本带着 `../templates/…` 整段，会被后来是「grep 相对路径找残留」的人当假阳性。
  改成不带路径片段的说法。
- `na` 用 `^\d+\.\s` 数条数，若某条答案正文里出现行首 `2026. 我们…` 会虚高。
  改成**只认从 1 开始连续的编号**。已验证：含年份行的样本旧计数 4、新计数 3。
- `node` 缺失时原本静默「跳过生成物校验」，看着像通过。改成明说「这一项没验（不是通过）」。

## v1.5.1 · 2026-11-26 · 复测抓出的 5 条残留

jarvis bot 复测 v1.5.0，确认核心冲突（判据不匹配 23 题）真解决了，但又抓出同类残留。
**其中一条是我刚犯完又犯了一次的同类错**：

**（A，会真卡住）装完之后判据指针是死链。**
`QUIZ.md` 结尾原本写「去对 `../templates/self-test-key.md`」——在仓库里对，装完之后解析成
`~/.orca/docs/templates/…`，**不存在**（判据实际在 `<家目录>/memory/`）。
修法：不写相对路径，改成列两个位置（仓库里 / 装完后），因为安装会改变目录结构。

**（B）旧文案和新结构冲突。** QUIZ 第 11 行还写着「答案在最后，先别看」，可文件里已无答案区。

**（C）泄漏检测太窄。** 原来只认字面量 `## 答案`，换个标题（`## 参考`）就抓不到。改成两道：
①标题级（答案/判据/参考/解答/key/answer，不区分大小写）；②指纹级——把判据文件里每条答案的
首 24 字拿去题目文件里比对，命中即失败。实测：直接塞答案正文（无标题）也能抓到。

**（D）提示词笔误。** `..templates/` 少一个斜杠，而这是防作弊指令，位置敏感。
改成给出精确的两个路径，并说明它们是同一个文件的不同位置。

**（E）README 编号列表被打断。** 「目标目录已有文件时」那段插在「装完做两件事」的第 1 件之前，
读起来像列表断了。已挪到安装步骤开头。

它同时确认我上一轮修的 6 条（2–7）全部覆盖到位。

## v1.5.0 · 2026-11-26 · 把答案从题目文件里物理拆出（真实用户测出来的）

拿 v1.4.0 的提示词真测了本机的 `jarvis bot`。它 23 题**内容全对**，但抓出 9 条说明书问题，
其中一条是真实的逻辑冲突：

> 第 5 步叫我只读题目区、不许打开答案区；第 6 步却叫我「去对 templates/self-test-key.md」——
> 而那个文件里只有 dispatch-worker 那道题的判据，**没有 23 题的答案**。
> 照你说的做，我只能判 1 道题，「错了几题」这个问题本身就问不出来。

确实是我的错。原来的自测流程自相矛盾。

**结构改动**：
- `docs/QUIZ.md` 现在**只有题目**（3205 B），文件里不再有任何答案
- `templates/self-test-key.md` 扩成三部分：①23 题答案 ②判分口径 ③dispatch-worker 那道题
- `check.sh` 第 2 项改成三方对齐（标题 = 题目数 = 判据答案数），并新增**泄漏检测**：
  题目文件里出现 `## 答案` 就失败

**按它的另外 6 条反馈一并改了**：
- 提示词里 Windows 没有 `/tmp` → 改成 `mktemp -d` 再 clone
- 明确「docs 与 skills 必须一起装」，只装 skills 会断链（这条原来是隐含的）
- 安装节注明：目标目录已有文件时**覆盖同名、不要清空**
- 标明 SOUL.md 属于 bot 的 owner、**bot 自己不该擅改**，要征得同意（它当时正确地拒改了，这是对的）
- QUIZ 开头写明「共 23 题，分五批补入，编号连续 1–23」，消除"正式只有 10 题"的误读
- 提示词里补一句判分标准：只给结论不算过，要给 CLI 原文或能跑的命令

它自己说：内容 0 错，但有 3 题（6/9/10）只给结论没给验法，按严格标准不达标；
第 10 题它认为本身就不符合「每条结论可验伪」的原则。这个意见我认同，留在 ROADMAP。

## v1.4.0 · 2026-11-26 · 「把仓库丢给 bot，让它自己装」

主人提的用法：与其教人看安装文档，不如把仓库地址 + 一段提示词发给 bot，让它自己装、自己自测。
这比「写给人看的安装说明」更贴近实际使用。

新增 README「把仓库丢给 bot，让它自己装（推荐用法）」：
- 短版提示词（一行，适合执行力强的 bot）
- 完整版提示词（7 步，含「做不到就说、不要猜不要编」、「答题前别读答案区」）
- 说明为什么值得存在：把验收标准变成可执行动作——装好=路径真存在、学会=23 题答对、
  说明书合格=一个没读过的 bot 能自己走完

AGENTS.md 也补一节：如果用户只给了仓库地址加一句「装到你自己身上」，该怎么理解这个请求。
硬约束里加了「自测时不许先看答案」。

## v1.3.0 · 2026-11-26 · 内容型 HTML 改为生成，消灭"手抄漏抄"

原来两份 HTML 是 md 的手工副本。`check.sh` 能查标签结构、星号残留，但**抓不住内容漏抄**——
改 md 忘了同步某句，没人会发现。这是 ROADMAP 里剩下的那条 HIGH。

做法：
- 新增 `scripts/build-html.js`（零依赖，Node）：把 `docs/orca-map.md` 编译成 `docs/orca-map.html`，
  带版本号徽标 + md 指纹 + "不要手改"提示 + 自动目录；支持 `--check`（只比对不写）
- `check.sh` 加第 5 项：**重新生成一遍逐字比对**，md 改了忘生成就直接失败
- 两份手工示意图（panorama / workflow）保留，但加显式声明"手工绘制、可能落后、措辞以 md 为准"，
  `check.sh` 校验该声明存在——防它们被误当成权威内容

发布前实测了失败路径：只改 md 不生成 → check.sh 退出 1；重新生成 → 0；还原 → 0。

## v1.2.1 · 2026-11-26 · 修 CRLF 导致的全量误报

**这个 bug 只在克隆出来的仓库里出现，本地工作副本完全看不出来。**

`drift-checks.txt` 被 git 按 CRLF 检出后，`read` 读到的行尾带 `
`，
而比对材料里没有 `
` → **21 条全部误报「原文消失」**（外加 4 个空行条目，共 25 条）。
同一台机器、同一个 Orca 版本：本地 0 条漂移，克隆 25 条。

修法两处：
- `drift.sh` 逐行剥掉 `
`，并显式跳过空行
- 新增 `.gitattributes` 固定行尾（脚本与清单强 LF，PowerShell 脚本 CRLF）

**教训**：验证「别人能不能用」必须用全新克隆跑，不能只看本地工作副本。
这个 bug 就是端到端克隆验证抓出来的。

## v1.2.0 · 2026-11-26 · Orca 版本漂移监测

新增 `scripts/drift.sh` + `scripts/drift-checks.txt` + `orca-baseline.txt`。

为什么：`check.sh` 只查本仓库自身自洽，**看不见外部 CLI 变了**。判据过期是静默的——文档看着一切正常，引用的原文却已经不存在。

怎么工作：把 21 条关键 CLI 原文逐条拿去当前 Orca 的 `agent-context --json` 与 `skills get orchestration` 里找；
再比对 `orca-baseline.txt` 与 `orca --version`。三条退出码：0 无漂移 / 1 有原文消失 / 2 版本变了。

**发布前已自测三条路径**：正常 → 0；注入假条目 → 1；版本写错 → 2。
顺手抓到一条我自己凭记忆记岔的原文（`--source auto` 那句的开头），已改正。

## v1.1.1 · 2026-11-26

补记 CHANGELOG 本身（v1.1.0 提交时漏了，自查发现）。首版起建立版本体系：`VERSION` 文件 + 语义化 tag。

## v1.1.0 · 2026-11-26 · 按 Orca 1.4.278 实测对账

用 `orca agent-context --json`（419 条命令的机器可读 schema）逐条核对，不靠记忆。发现 `orca orchestration` 有 **31 个子命令**，仓库只覆盖了 10 个。

**新增**：「命令面」一节。`send --type` 实际九种（不是三种）；`worker-stop` / `worker-abandon` / `worker-release` 三者的区别（abandon 原文 `Retains all possibly-live resources and performs no process or filesystem action.`）；取消 Task 的正确顺序；`deny` 之后 worker 会继续跑；`gate-*` / `dispatch*` / `run-*` / `task-*` 的用途；两个 scope 陷阱；`coordinator-start/stop` 已退役。

**修正**：
- 岔路二「怎么判它在等人」改用 `observation.agentWait`（`--full` 才有），不再只靠 `waitingOnHuman`（unknown 是常态）
- 口径 2：Task 六态的原文在 `task-update` 的 notes 里，`--help` 只写占位符
- 口径 8：`handoff/question/status` 只是 `send --type` 的三种，不是全部
- QUIZ 20 → 23 题（补 agentWait / abandon vs stop / 九种 type）

## v1.0.0 · 2026-11-26 · 首次发布

打包自一台 Windows 机器上一轮完整的调优过程。三轮独立评审、两轮自查、三轮交叉审计打出来的结果。

重点修掉的错（每条都是真实踩过的）：

- **「worker 没有终端」** → 改成「没有可交互终端窗格」，判据是 `worker-read --source terminal` 被拒；`structworker_…` 字段是**常见**不是通则
- **`--on` 被当成「换机器文件自然可达」** → 澄清它只决定 worker 落在哪个 server
- **重试与改 spec 混为一谈** → 加了 `--spec creates a new one`：改了 spec 就是新建 Task，不算重试
- **`stopReason=lost` 被并进「失败就重试」** → 改为「先别动，原 agent 可能还在跑」，此时不授权发信也不授权重试
- **`--item` 与 `--on` 互斥没写** → 补上（`It can't be combined with --on.`），并给出事后 `orca bot item link` 的正解
- **远程可用值写成两选** → 实际是三选（exact remote selector / new-child / new-top-level）
- **`--environment` 与 `--on` 被并成二选一** → 拆成两个维度：前者决定命令连哪个 Orca，后者决定 worker 落在哪
- **技能里存了正文第二份** → 技能降为索引，详文只留 `docs/orca-map.md`，这是多次漂移的根因
