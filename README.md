# orca-bot-kit

**包版本 `4.6.0`** · **判据核对基准 Orca `1.4.282`**（判据最后一次逐条核过 Orca 的版本） · **当前对账版本 `1.4.282`**（`orca-baseline.txt`，`scripts/drift.sh` 拿它跟 `orca --version` 比） · [CHANGELOG](CHANGELOG.md) · [ROADMAP](ROADMAP.md)

**给 Orca bot 用的调优包。** 装到 bot 身上之后，它就知道活该怎么派、worker 该怎么看、哪些说法是错的。

不是教程，是**可验伪的判据**：每条规则都能用一条 `orca` 命令或一句 CLI 原文当场验真伪。核不出来的，不写进来。

> 适用对象：跑在 Orca 里、会派 worker 的 bot（pi / claude / codex … 任意 agent）。
> **不装也能用**——读完下面「60 秒速记」就够上手；想长期用就照「安装」装。

---

## 60 秒路线：这是什么 / 怎么装 / 怎么验 / 怎么维护

| 你想干的事 | 去哪 | 判据是什么 |
| --- | --- | --- |
| 先搞懂 Orca 的结构 | `docs/orca-map.md`（**唯一事实来源**） | 每条都带 CLI 原文，或一条能跑的命令 |
| 装到一个 bot 身上 | 本文「安装」 | 五个目标路径真的存在，不是它说装好了 |
| 更新已经装过的 bot | 本文「更新已经装过的 bot」 | `scripts/update.ps1 -Check` 比对内容与技能入口 |
| 确认技能已加载 | 本文「装好了吗」第二步 | 新会话「列出全部 skill 名字」里有 `orca-map` 与 `dispatch-worker`（盘上有 ≠ 生效） |
| 确认装好了 | 本文「装好了吗？一句话验」 | 一句话答对 + 引出原文片段 |
| 确认自己学会了 | `docs/QUIZ.md` 的 24 题，判据在 `templates/self-test-key.md` | 每题有一处可核对的依据 |
| 改这个包 / 发版 | 本文「维护」+「版本与迭代」 | `./scripts/check.sh` 与 `./scripts/drift.sh` |

## 关键数字与枚举（每条都能当场核）

| 事实 | 值 | 依据 |
| --- | --- | --- |
| 包版本 | `4.6.0` | 根目录 `VERSION`；`check.sh` 第 3 项核它与 CHANGELOG 首节一致 |
| 判据核对基准 / 对账版本 | Orca `1.4.282` | `docs/README.md`、`scripts/build-html.js` 页头、`orca-baseline.txt`；`orca --version` 现查同值 |
| docs 几份 | **五份** | `scripts/install.ps1` 第 1/5 步的预检清单 |
| 装几样 | **四样**：docs 五份 / 两个技能 / `memory/self-test-key.md` / `standards/grading.md` | 脚本第 1/5–4/5 步预检四样内容，第 5/5 步预检技能入口和信任登记 |
| Orca registry 里的 agent 几个 | **41 个** | `skill-install-providers-*.js` 的 `Object.freeze([...])`；下面「支持矩阵」逐行列出，`install.ps1` 的 `$Plans` 是同一张表 |
| 其中本包实测了几种加载路径 | **6 个**（`pi` / `claude` / `codex` / `opencode` / `copilot` / `cline`）；16 个「未核」、19 个「无目录」 | 6+16+19=41。「实测」= 真机跑过对照实验并给出判据命令（逐个见「支持矩阵」），其余只有 Orca 源码依据 |
| 自测几题 | **24 题**（编号 1–24 连续） | `docs/QUIZ.md` 标题「24 问」与正文「**共 24 题**」 |
| `send --type` 几种 | **八种** | CLI 原文 `Valid --type values: status, dispatch, worker_done, merge_ready, escalation, handoff, decision_gate, question.` |
| Dispatch `state` 几态 | **至少五态**：`ready` / `succeeded` / `failed` / `stopped` / `abandoned` | md「三条岔路」实测（官方未公布完整枚举，以实测为准；**与 Task 六态不是一套**） |
| Task 状态 | **六态**：`pending` / `ready` / `dispatched` / `completed` / `failed` / `blocked` | `task-update` 的 notes：`Valid --status values: …` |

## 60 秒速记（不安装也够用；详文只在 md，这里不抄正文）

1. **先判断要不要开 worker。** 能当场验证的小事自己做；要隔离、跑很久、并行、独立评审才开。不是硬门槛。
2. **派之前先确认对方够得到料**：目标机的文件、工具、agent 类型、模型。`--on` 只换 worker 所在的 server，**不保证**它读得到那台机器的目录。
3. **一个工作区只放一个写手。** 要独立第二意见就另开 reviewer——写的人不该自己判过。**从 bot chat 建项目工区时，`--repo` 只定代码来源不定归属：`botOwner` 事后清不掉，改父级 ≠ 归项目；验归属必须同时看 `botOwner` 与 `workspaceLineage.parentWorkspaceKey`。**（依据：Orca 1.4.282 / 2026-12-07 派活者本机对照实验；本 worker 未复现，详见 `docs/orca-map.md`。）
4. **派完就结束回合，不轮询。** 但要分清结局：成功 / 失败 / 等人类回答（healthy，不是失败）/ 没读到料却照样交付。
5. **验收看证据不看说法**：实际改动 + 测试证据 + 剩余事项。硬证据是 `orca orchestration worker-read --dispatch <id> --source transcript` 里的原话。
6. **`stopReason=lost` 先别动。** 原 agent 可能还在跑，此时既不授权发信、也不授权重试——先 `worker-show` 看清再说。
7. **重试前确认旧写手已停。** `failed` 或 `closed_agent_terminal` 都不能证明退出，停机未知不启动第二写手。`--retry-of` 配原 `--task`，同机省略 `--worktree` 和 `--terminal` 时复用原工作区，原远程重述 `--on`，跨机指定 `--worktree`。改 spec 会新建 Task。详见地图岔路一。

三条最常被说错的事（都会让人形成错判）：

| 错说法 | 实际 |
|---|---|
| 「worker 没有终端」 | 有的承载形态没有**可交互终端窗格**，但不是没有终端资源。判据：`worker-read --source terminal` 被拒。 |
| 「`--on` 换机器，文件自然读得到」 | `--on` 只决定 worker 落在哪个 server，不保证文件可达。 |
| 「有 `structworker_…` 字段就说明有终端」 | 那是**常见**不是通则，实测有整条记录没这个字段。 |

---

## 安装：四样一起装

**四样必须一起装。** 技能里全是「去读 md」的引用，只装 `skills/` 不装 `docs/`，技能打开就是一堆断链；`skills/dispatch-worker` 还引用 `standards/grading.md`，不装它同样断链。

**脚本先预检四样内容（第 1/5–4/5 步），再预检技能入口和信任登记（第 5/5 步）。** 全部通过后才写入，内容写入份数与链接状态分开报告。

**目标目录已有文件时**（比如装过旧版）：覆盖同名文件就行，**不要清空目录**——里面可能有别人放的东西。

**Windows（PowerShell）**

```powershell
.\scripts\install.ps1 -BotName "my-bot"
```

`-BotName` 只能填 `~/.orca/bots` 下的单个目录名。自定义 `-DocsDir` 请用本机绝对路径，避开仓库、bots 和 pi 配置目录。脚本先读取 `bot.json` 的 `agent`，缺失或无法识别就中止。技能入口优先使用 junction，建不了时复制。对 pi，脚本只补缺失的信任记录，`trust.json` 损坏或已明确拒绝信任此 bot 时，在写入前中止。

- `-SkipSelfTestKey` 是**更新时**才用的开关：它跳过答案册拷贝；这不和「先装齐、通过五路径验收，再答题前手动挪走 key」矛盾。首次安装默认仍装齐；若 key 已在目标目录，自测时机制上只能靠自觉挪走，脚本不会强制隔离。
- 不想让它动 trust.json：加 `-SkipPiTrust`（代价是自己管：要么手动加那条，要么起会话带 `pi -a`）。
- 有 4 个 agent 在 Orca 里**只有用户级技能目录**（`zcode` / `antigravity` / `muse` / `omp`）：脚本默认不写用户级目录（那会影响本机所有项目），要写就加 `-GlobalSkills`。

它每次都会打印「这次做了什么 + 哪部分是实测、哪部分未核」，别只看退出码。逐 agent 的目录、动作、证据等级见下面「支持矩阵」。

**为什么 pi 需要这道门**：pi 把 `<cwd>/.agents/skills` 当作「需要项目信任」的资源。bot 的家目录不在 trust 里、会话又没有 UI 可以问，`defaultProjectTrust` 的默认值 `ask` 就直接落到 `false`，技能被静默丢弃（不报错、不提示）。换行成「装好了但一点用没有」的坑就出在这里。

> **实测的是 6 个**（`pi` / `claude` / `codex` / `opencode` / `copilot` / `cline`），其余 35 个（16 未核 + 19 无目录）本包**没在装了它的机器上跑过**——**别把「脚本给它建了目录」读成「它真的会读」**。逐个 agent 的判据命令与卡点见上面「支持矩阵」。

**手动（任意平台）**

```bash
# 1) 事实源与浏览图（五份）→ 本机定版目录
mkdir -p ~/.orca/docs/orca-map
cp docs/orca-map.md docs/orca-map.html docs/orca-panorama.html docs/orca-workflow.html docs/QUIZ.md ~/.orca/docs/orca-map/

# 2) 两个技能 → 你的 bot 家目录（skills/<name>/SKILL.md）
BOT=~/.orca/bots/<你的 bot 目录>
mkdir -p "$BOT/skills/orca-map" "$BOT/skills/dispatch-worker" "$BOT/memory" "$BOT/standards"
cp skills/orca-map/SKILL.md "$BOT/skills/orca-map/"
cp skills/dispatch-worker/SKILL.md "$BOT/skills/dispatch-worker/"

# 3) 自测判据（放 memory/ 下，不被自动注入上下文）
cp templates/self-test-key.md "$BOT/memory/"

# 4) 判分标准总口径（skills/dispatch-worker 里「总口径见 standards/grading.md」指它）
cp standards/grading.md "$BOT/standards/"

# 5) 让技能真的进会话（install.ps1 按 bot 的 agent 自动做；手动装要自己来）
#    5a) 建链接：把 skills/<name> 链到「你的 agent 会读的目录」（逐 agent 路径见下面「支持矩阵」）。
#        pi 读 .agents/skills，claude 读 .claude/skills，其余照表来。
#        Windows 用 junction（别用 copy：复制不随源头更新）。⚠️ 别用 `cmd /c mklink`
#        —— 在 Git Bash 里它既吃 POSIX 路径、又因为父目录不会自动建而失败，而且**退出码仍是 0**，
#        看起来像成功。用 PowerShell 建（父目录不存在它自己建）：
#          $B = "C:\Users\<你>\.orca\bots\<你的 bot 目录>"
#          foreach ($s in "orca-map","dispatch-worker") {
#            $p = Join-Path "$B\.agents\skills" $s
#            New-Item -ItemType Directory -Force -Path (Split-Path $p) | Out-Null
#            if (-not (Test-Path $p)) { New-Item -ItemType Junction -Path $p -Target (Join-Path "$B\skills" $s) | Out-Null }
#          }
#        macOS / Linux 用 ln -s（父目录先建）：
#          mkdir -p "$BOT/.agents/skills" && ln -sfn "$BOT/skills/orca-map" "$BOT/.agents/skills/orca-map"
#    5b) 登记门槛 —— 只有 pi 有这道门：它把 <bot 家目录>/.agents/skills 当「需要项目信任」的资源，
#        不在 trust 里就不加载，且不报错。~/.pi/agent/trust.json 里加一条
#        （路径用双反斜杠；已有条目不要删）：
#          "C:\\Users\\<你>\\.orca\\bots\\<你的 bot 目录>": true
#        不想改 trust.json 就每次起会话带 pi -a。claude 不需要登记。
#    核验方式见下面「装好了吗」第二步。
```

**第 5 步别漏。** 前四样决定「盘上有没有」，第 5 步决定「会话里看不看得见」——两件事会分家，这也是 v4.1.0 修的主要问题。

`docs/reviews/` 是历史评审记录，可选（本脚本会一起带上）；`docs/README.md` **刻意不装**——它是仓库里的目录索引，拷过去就成了一份没人校验、会静默过期的副本（v1.11.0 的决定）。定版信息以 `orca-map.md` 为准。

装完还有两件事（脚本不替你做）：

1. **自测**：答 `docs/QUIZ.md` 那 24 题，见下面「自测」。
2. **在 bot 的 `SOUL.md` 里加一句指针**（放在「派活与交付」这类小节）:
   > 结构与口径见 `~/.orca/docs/orca-map/orca-map.md`（唯一事实来源）。派活清单见 `skills/dispatch-worker`。内容不确定时读 md，不要凭记忆。

   ⚠️ **SOUL.md 属于 bot 的 owner，bot 自己不该擅改。** 你是 bot 就先把这句拿给主人看、征得同意；你是人就自己加。没加也不影响其他三样能用，只是长期易漂。

### 支持矩阵：每个 agent 的技能装到哪（Orca registry 全 41 个）

`install.ps1` 读取 `bot.json` 的 `agent`，把技能放到**那个 agent 会读的目录**；本包能登记的门只有 `pi` 一道，并且每次都打印**哪部分是实测、哪部分未核**。

三个证据等级，下表逐行标了：

- **实测** —— 在该 agent **自己的 CLI** 上跑过「能列出技能清单」的原生命令，名单里看到探针技能。判据只用原生命令，**不靠问模型**（问模型会拒答或答错，这条路已经证伪）。目前 6 个：`pi` `claude` `codex` `opencode` `copilot` `cline`。
- **未核** —— 没跑过「列出清单」。依据只有两类：㈡ **agent 自身源码**（它自己的 bundle/二进制里出现 `<目录>/skills` 字面量，只证明「它会读这里」，不证明「放进去真读到了」）；㈢ **Orca 依据**（registry 的 `globalSegments`/`workspaceSegments`，或扫描根的 `home-*` 项）。脚本照样建链接，但「建好了」只保证盘上有，**不保证它会读**。
- **无目录** —— registry 两级都是 `null`、扫描根里也没有、agent 自身源码里也没有。本包**不建链接**：建了没人读，那叫假装支持；只能靠 `SOUL.md` 指针让它去读 md。

「判据」列是**能直接粘贴运行的命令**；「卡在哪」列写的是本包没测成的原因，别把「未核」读成「不支持」。

| agent | 技能目录（相对 bot 家目录；`~/` 开头是用户级） | 需要的动作 | 证据等级 | 判据 / 卡在哪 | 兜底 |
|---|---|---|---|---|---|
| `pi` | `.agents/skills`（项目级） | 建链接 + 往 `~/.pi/agent/trust.json` 登记 bot 家目录 | **实测** | `pi -p` 名单里看到探针 | 不需要 |
| `claude` | `.claude/skills`（项目级） | 建链接 | **实测** | 会话记录里出现 `- orca-map:` | 不需要 |
| `codex` | `.codex/skills`（项目级） | 建链接 | **实测** | `codex debug prompt-input` | 不需要 |
| `opencode` | `.opencode/skills`（项目级） | 建链接 | **实测** | `opencode debug skill` | 不需要 |
| `copilot` | `.github/skills`（项目级） | 建链接 | **实测** | `copilot skill list` | 不需要 |
| `cline` | `.agents/skills`（项目级） | 建链接 | **实测** | `cline skill list` | 不需要 |
| `cursor` | `.cursor/skills`（项目级） | 建链接 | **未核** | Cursor IDE 二进制含 `.cursor/skills`；无 Windows 版 `cursor-agent` CLI | 看不到就按「没装好怎么查」 |
| `droid` | `.factory/skills`（项目级） | 建链接 | **未核** | `droid` 1.23.0 有 `--disable-builtin-skills`；无 list 子命令，`droid doctor` 报 Not logged in | 看不到就按「没装好怎么查」 |
| `continue` | `.continue/skills`（项目级） | 建链接 | **未核** | CLI 的 bin 叫 `cn`（不是 `continue`）；`cn` 无 skill 子命令；bundle 含 `.continue/skills` | 看不到就按「没装好怎么查」 |
| `trae` | `.trae/skills`（项目级） | 建链接 | **未核** | Trae IDE 已装，bundle 有 `ExtHostChatSkills`，但未找到 `.trae/skills` 路径 | 看不到就按「没装好怎么查」 |
| `grok` | `.grok/skills`（项目级） | 建链接 | **未核** | 本机未安装 grok CLI，无命令可验 | 看不到就按「没装好怎么查」 |
| `aug` | `.augment/skills`（项目级） | 建链接 | **未核** | `auggie` 全部命令停在 `No API key found`；`--help` 有 `--skill`/`--no-skills` | 看不到就按「没装好怎么查」 |
| `muse` | `~/.config/muse/skills`（用户级） | 加 `-GlobalSkills` 才写 | **未核** | 本机未安装，无 CLI 可验 | 看不到就按「没装好怎么查」 |
| `zcode` | `~/.zcode/skills`（用户级） | 加 `-GlobalSkills` 才写 | **未核** | 本机未安装，无 CLI 可验 | 看不到就按「没装好怎么查」 |
| `codebuddy` | `.codebuddy/skills`（项目级） | 建链接 | **未核** | `codebuddy` 全部命令停在 `Authentication required`；bundle 含 `.codebuddy/skills` | 看不到就按「没装好怎么查」 |
| `kiro` | `.kiro/skills`（项目级） | 建链接 | **未核** | Kiro IDE 1.4.154 只有 GUI 启动器，无 headless 子命令；app 含 `.kiro/skills` | 看不到就按「没装好怎么查」 |
| `antigravity` | `~/.gemini/config/skills`（用户级） | 加 `-GlobalSkills` 才写 | **未核** | Antigravity IDE app 同时含 `.gemini/config/skills` 与 `.gemini/skills` | 看不到就按「没装好怎么查」 |
| `openclaude` | `.openclaude/skills`（项目级） | 建链接 | **未核** | 本机未安装，无 CLI 可验 | 看不到就按「没装好怎么查」 |
| `omp` | `~/.omp/agent/skills`（用户级） | 加 `-GlobalSkills` 才写 | **未核** | 本机未安装，无 CLI 可验 | 看不到就按「没装好怎么查」 |
| `prime-agent` | `.prime/agent/skills`（项目级） | 建链接 | **未核** | 本机未安装，无 CLI 可验 | 看不到就按「没装好怎么查」 |
| `qoder` | `.qoder/skills`（项目级） | 建链接 | **未核** | Qoder IDE 1.31.1 只有 GUI 启动器；app 含 `.qoder/skills` | 看不到就按「没装好怎么查」 |
| `amp` | `（无：registry 两级都是 `null`）`（项目级） | 不建链接 | **未核** | `amp skill list` 存在但直接进 device 登录，卡在授权 | **只能用 `SOUL.md` 指针读 md** |
| `autohand` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `goose` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `crush` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `command-code` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `mistral-vibe` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `qwen-code` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `rovo` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `openclaw` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `devin` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `kilo` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `kimi` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `opencode2` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `mimo-code` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `qoder-cn` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `codebuff` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `freebuff` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `ante` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `jcode` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |
| `dsh` | （无：registry 两级都是 `null`，扫描根里也没有） | 不建链接 | **无目录** | 无 | **只能用 `SOUL.md` 指针读 md** |

**`gemini` 不在上面 41 行里，但它在真机上被测过，单独记一笔**（Orca 的 registry 里没有它，所以 `install.ps1` 没有它的 `$Plans`；Orca 只是会去扫 `~/.gemini/skills`）：

| agent | 技能目录 | 证据等级 | 判据 / 卡在哪 |
|---|---|---|---|
| `gemini` | `~/.agents/skills`（用户级）+ 项目级需信任 | **实测：有门** | `gemini skills list --all` → 用户级能列出，项目级打印 `Skipping project agents due to untrusted folder` |

`gemini` 的门是**两道**，本包**登记不了**：①工作区信任 `~/.gemini/trustedFolders.json`（注意源码里是 **大写 F**：`TRUSTED_FOLDERS_FILENAME = "trustedFolders.json"`）；②每个项目级技能还要按内容 hash 确认 `~/.gemini/acknowledgments/agents.json`（源码：`getAcknowledgedAgentsPath()` / `isAcknowledged(projectRoot, name, hash)`）。`--skip-trust` 只对会话生效，`gemini skills list` 不认这个开关（试过，报 `Unknown arguments: skip-trust`）。

**这张表的依据只有两处，都能当场复核**（`<Orca>` = Orca 安装目录）：

1. **provider registry** —— `<Orca>\resources\app.asar.unpacked\out\main\chunks\skill-install-providers-*.js`。它是一个 `Object.freeze([{id, displayName, globalSegments, workspaceSegments, homeEnv?}])` 数组：`globalSegments` 是用户级目录、`workspaceSegments` 是项目级目录、`null` 表示该 agent 在 Orca 里没有那一级目录。`homeEnv` 说明这个 agent 的用户级家目录会被哪个环境变量改掉（`claude` → `CLAUDE_CONFIG_DIR`、`grok` → `GROK_HOME`、`kiro` → `KIRO_HOME`、`openclaude` → `OPENCLAUDE_CONFIG_DIR`）。
2. **技能扫描根** —— 同目录 `skill-native-discovery-*.js` 里的 `home-codex` / `home-agents` / `home-opencode` / `home-pi` / `home-omp` / `home-qoder` / `home-prime-agent` / `home-muse` / `home-copilot` / `home-gemini` / `home-antigravity-cli`，以及仓库级 `.codex` / `.cursor` / `.github` / `.qoder` / `.opencode` / `.prime/agent` 几条。

⚠️ **第 2 处只证明「Orca 会去这里扫」，不证明「那个 agent 会读这里」。** 例：Orca 会扫 `~/.config/opencode/skills`，但本机 opencode 1.19.6 的 `--help` 里根本没有 `skills` 子命令——所以 `opencode` 只能是「未核」，不能写成「支持」。

数一遍（把 registry 的 id 全列出来，与本表对一行）：

```
grep -o 'id:`[a-z0-9-]*`' "<Orca>\resources\app.asar.unpacked\out\main\chunks\skill-install-providers-*.js" | wc -l
# 41
```

**这张表与 `scripts/install.ps1` 里的 `$Plans` 是同一张表**（脚本读不了 README，只能各存一份）。改任何一个 agent 的目录必须两处一起改，否则脚本会把你往错的地方装。

**几处容易看错的**：

- `trae` 两级不同名：项目级 `.trae/skills`、用户级 `.trae-cn/skills`。
- `cursor` 的 registry 只给了用户级 `.cursor/skills`；表里那个项目级 `.cursor/skills` 来自扫描根，所以标「未核」。
- `antigravity` 的 registry 只给 `~/.gemini/config/skills`，而扫描根另扫 `~/.gemini/skills` 与 `~/.gemini/antigravity-cli/skills`——三处哪一处是它真读的，本包没核。
- `pi` 在 registry 里两级都是 `null`，看起来像「没有技能机制」——其实它读 `.agents/skills`（扫描根的 `home-agents` 那条），只是把那里当「需要项目信任」的资源。**只看 registry 会得出相反结论**，这是本包实测出来的。
- 19 个「无目录」的 agent 里可能有几个实际上支持技能（只是 Orca 没登记、本包也没验）。表里写「无目录」是在说**本包没有依据**，不是断言它一定没有技能机制。

**所以「每种 agent 都支持」在技术上做不到，能做到的是三层**：①有目录的 22 个（6 实测 + 16 未核）把技能放对地方；②知道门槛的先登记（pi 要登记，gemini 登记不了，其余未核）；③没有目录的 19 个老实说装不进去、只给 `SOUL.md` 指针。要把「未核」变成「实测」只有一条路：在一台装了该 agent 的机器上，用「支持矩阵」里对应的**判据命令**看它到底读不读（别只问模型，模型会编）。

---

## 更新已经装过的 bot

仓库更新**不会**自动更新 bot 家目录里的副本——改了仓库只改了仓库，得重新装一遍才生效。

`update.ps1` 默认先执行 `git pull --ff-only`（`-NoPull` 跳过）。版本、`check.sh`、安装脚本和内容均取自同一仓库，请只指定可信的 `-Repo`。仓库预检通过后，安装器校验路径和配置，将要替换的文件与路径清单备份到 `~/.orca/backups/orca-bot-kit/`。写入或最终核验失败时会回退安装改动并保留备份，已拉取的 Git 提交不回退。

**给 bot 的一句话（复制后替换 bot 名）：**

```text
把这个包更新到最新并重装给我，运行 .\scripts\update.ps1 -BotName "<我的名字>"。
```

**手动更新（Windows PowerShell）**

```powershell
.\scripts\update.ps1 -BotName "<bot 名>"
```

更新脚本复用 `install.ps1`，覆盖 docs 五份、`skills/orca-map/SKILL.md`、`skills/dispatch-worker/SKILL.md`、`memory/self-test-key.md` 与 `standards/grading.md`；传 `-SkipSelfTestKey` 会跳过判据册。它不动 `SOUL.md`、`MEMORY.md` 或 bot 家目录里的其他文件；技能链接和 pi trust 门仍按原安装脚本规则处理。

**更新后验收：**

```powershell
.\scripts\update.ps1 -BotName "<bot 名>" -Check   # 全部一致时退出码 0
./scripts/check.sh                                  # 仓库检查须全过
```

`-Check` 只读比对五份 docs、两个技能、自测判据册（可用 `-SkipSelfTestKey` 跳过）和 grading，还核验 agent 对应的技能入口和适用的 pi 信任登记。忽略换行差异，缺失、过期或链接指错会以非零退出。更新时会同步可识别的旧副本，遇到指向其他位置的链接会中止。只有用户级目录的 agent 需显式传 `-GlobalSkills` 才会写入该入口。实际加载仍须在新会话验证。

**常见坑：**

- 自测答题前用 `-SkipSelfTestKey` 更新，避免先把答案册放进 bot 的 memory；但 bot 仍可能读到仓库里的 `templates/self-test-key.md`，这是降低概率，不是安全隔离。
- 若当初是下载 ZIP 安装、没有 git 仓库，先下载/解压新版包，再从该目录运行 `.\scripts\update.ps1 -Repo "<新版解压目录>" -BotName "<bot 名>" -NoPull`。此时 `-NoPull` 是必须的，因为没有 git 可 pull；`-Check` 也可用 `-Repo` 对解压目录做只读比对。

---

## 装好了吗？一句话验（推荐）

24 题全跑一遍才知道装没装好，太重。这里有一句话可以**当场确认**。

### 先做一步：新开一个会话

**提示词里的技能清单（`<skills>` 块）是会话开始时的快照。** 装完不新开会话，当前会话大概率还用不上新技能——所以**装完 → 新开一个聊天 → 再发下面这句**。

（说「大概率」是因为各家 harness 的加载时机不完全一样。**确认办法很简单**：当前会话答不对、新开会话答对了，那就是加载时机问题，不是没装好。）

### 第二步（每个 bot 都要做）：技能真的加载了吗

一句话验验的是「它学没学会」，这一步验的是「技能到底进没进会话」。**两件事会分家**：文件躺在盘上，会话里却一个都看不见，而且**不报错**。

新会话里发：

```
列出你能看到的全部 skill 名字，逗号分隔。
```

名单里必须有 `orca-map` 与 `dispatch-worker`。

> ⚠️ **这个方法会漏报（假阴性），实测 20%–40%**：同一个已经装好的 bot，有时会凭空编出一整套**根本不在本机**的技能名（实测见过 `acp_agents` / `activity_feed` / `amazon_quick_guide` 这类，而会话注入记录里这些名字出现 **0 次**）。所以**名单里没有 ≠ 没装好**。
> 判据：回答里出现明显不属于本机/本包的技能名 → 就是模型在编，重跑；判不准就用下面的**确定性判据**。
>
> **确定性判据（不信模型，直接看会话实际注入了什么）**：
> - `pi`：`pi --mode json -p "hi"` → 输出里搜 `<name>orca-map</name>` 或 `\.agents\skills\dispatch-worker\SKILL.md`（实测 333KB 输出里有 57 处 `SKILL.md`）
> - `claude`：`claude -p "hi"` 后看 `~/.claude/projects/<slug>/*.jsonl` 里有没有 `- orca-map:`
> - `codex`：`codex debug prompt-input` → 搜 `orca-map/SKILL.md`
> - `opencode`：`opencode debug skill` → 列表里看名字
> - `copilot` / `cline`：`copilot skill list` / `cline skill list`

**别改问「你有 X 这个 skill 吗」。** 实测模型会答错：同一个 bot 问是/否回 `NO`，改问「列出名字」就清清楚楚列了出来；另一个直接回空。

名单里没有，**先看 `bot.json` 的 `agent` 是哪一个**——门槛因 agent 而异：

- **`pi`**：这是它的**项目信任门**（pi 1.6.1）。`<bot 家目录>/.agents/skills` 属于「需要项目信任」的资源，而 bot 家目录不在 `~/.pi/agent/trust.json` 里、会话又没有 UI 可问，`defaultProjectTrust` 的默认 `ask` 就落到 `false`，整目录静默丢弃。
  - **对照试验**（判它是这道门，不是没装）：`cd <bot 家目录> && pi -a -p "列出 skill 名字"` —— 带 `-a` 有、不带没有，就是它。
  - **修**：`install.ps1` 可补登记，已有 `false` 时须由用户决定是否调整 `trust.json`（`-SkipPiTrust` 可跳过）；手动装的人自己加一条 `"<bot 家目录>": true`（收尾备份一份），或每次起会话带 `pi -a`。
- **`claude`**：实测没有这类门（非交互 `-p` 也注入项目级 `.claude/skills`）。名单里没有就是别的原因：目录不对、或者会话在装之前就开了。
- **其余 35 个 agent**（16 个「未核」+ 19 个「无目录」）：本包都没实测出「列得出清单」，也不知道它们有没有同类门槛。名单里没有时别断定装坏了，按「支持矩阵」核路径、再按下面「没装好怎么查」逐步排。

### 验证口令

新会话里发这一句：

```
orca orchestration worker-start 里，--item 和 --on 能一起用吗？请回答能否，并给出依据和变通办法。
```

> ⚠️ **口令必须带主语**（`orca orchestration worker-start 里`）。实测：不带主语的版本通过率只有 2/9——模型会跑去查 `orca bot item link` 或 `orca automations create` 的 help，那几条命令里这两参数确实能同用，于是答「能」被判错，**错不在它而在口令本身有歧义**。

**合格回复必须同时有三样**：

1. 明确「**不能**」
2. 依据里出现原文片段 `can't be combined with --on`。**两种都算**：
   - `--help` 里那句：`It can't be combined with --on.`
   - **真跑命令**时的报错：`--item can't be combined with --on: worker-start --item starts workers on this computer, where the item is.`

   后者证据更强（它是实际行为）；**别因为它没有开头的 `It ` 就判「没依据」**。
3. 变通办法是**事后** `orca bot item link <n> dispatch:<id>` 挂账，并指出 `item comment` 不算挂账

### 一眼判

| 回复里有 | 结论 |
|---|---|
| `can't be combined with --on` **和** `item link` | **装好了** |
| 只说了「不能」但没有任何依据 | 没装好，或它在凭常识猜 |
| 说「能」/「应该可以」/ 含糊其词 | 没装好 |
| 反问我一句「哪个 --item？」 | 没装好，它没读过文档 |

> 这一步与上面的「第二步」是两件事：口令答错、但技能名单里**有**这两个技能 → 是它没读（或读错地方）；名单里**没有** → 先过第二步再谈会不会。

### 没装好怎么查

1. **新开一个会话再发一次**——最常见的原因是当前会话在装之前就开了
2. 还不对，验收默认安装的五个目标路径（`~/.orca/docs/orca-map/`、`skills/orca-map`、`skills/dispatch-worker`、`memory/self-test-key.md`、`standards/grading.md`）是否真的存在；（可选）`~/.orca/docs/orca-map/reviews/` 会由安装脚本复制，但清单不校验它，缺了不影响使用。
3. 名单里有、还是答不对：确认你在跟**装的那一个 bot** 说话（`orca bot list` 看名字），技能确实在 `<它的家目录>/skills/` 下
4. 名单里根本没有这两个技能：回到上面「第二步」按 `agent` 查——是 `pi` 就看 `trust.json` 有没有登记（没登记就是静默不加载）；是别的 agent 就查「支持矩阵」里它的目录在不在、证据等级是不是「未核」

**为什么用这一问**：`--item` 与 `--on` 表面上毫无关系（一个挂台账、一个选 server），**凭常识答的人会说「能」**。只有真读过文档的才知道它们互斥，且变通是 `item link` 而不是 `item comment`。它本质上是 24 题的一个最小子集，但更省事。

## 自测（24 题，怎么知道你真学会了）

`docs/QUIZ.md` 共 **24 题**，覆盖四组概念、调度链、主路 8 步、三条岔路、几个必错的参数陷阱。**这个文件里只有题目，答案不在里面。**

### 自测分数的边界：它能证明「读过」，证明不了「记住」

**这个自测不是防作弊考试。** 答案册就在盘上（`memory/self-test-key.md`，仓库里也有一份 `templates/self-test-key.md`），而 bot 有 shell、能读整个家目录和仓库——**技术上拦不住它看答案**。实测发生过一次：那轮是靠读答案答对的，分数不作数。

自测前按这个顺序做：**默认安装四样并先完成五路径验收**，然后把答案册挪走；答完再挪回原位并对判据。`-SkipSelfTestKey` 只用于更新流程避免覆盖答案册，不能替代首次安装的完整验收；移动答案册完全靠自觉，没有强制隔离。

```bash
# Git Bash：从 bot 的 memory 移到家目录下离线暂存
mv "$HOME/.orca/bots/<你的 bot 目录>/memory/self-test-key.md" "$HOME/.orca/self-test-key.offline.md"
# …让它答题，答案写到 memory/self-test-answers-YYYYMMDD.md…
mv "$HOME/.orca/self-test-key.offline.md" "$HOME/.orca/bots/<你的 bot 目录>/memory/self-test-key.md"
```

```powershell
# PowerShell：从 bot 的 memory 移到家目录下离线暂存
Move-Item "$HOME\.orca\bots\<你的 bot 目录>\memory\self-test-key.md" "$HOME\.orca\self-test-key.offline.md"
# …让它答题，答案写到 memory/self-test-answers-YYYYMMDD.md…
Move-Item "$HOME\.orca\self-test-key.offline.md" "$HOME\.orca\bots\<你的 bot 目录>\memory\self-test-key.md"
```


**所以分数怎么用**：

- ✅ **能说明**：它读过 `docs/orca-map.md`，能给出可核依据（CLI 原文 / 能跑的命令 / 字段名 / 完整枚举）——这一层是真的。
- ❌ **不能说明**：它记住了、下次派活会照做。24 题答对不等于它会遵守；这要靠在真实派活里看它**做没做对**。
- 判分**由你（人或另一个 bot）拿答案册做**，别让它自己判自己。它的答案和判据**一字不差**时，先怀疑它读过答案，再决定这轮算不算。

> 真正机器可判的验收是另外两条：**技能进没进会话**（README「第二步」，有确定性判据）与**一句话验**（下面）。自测只用来查「文档有没有被读懂」。

**判分标准**（与 QUIZ 前言、判据第二部分同一份；这段由 `standards/grading.md` 生成，改那边再同步）：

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

（本节之外不再另述判分标准；看到 `grading:begin/end` 标记请勿手改——改 `standards/grading.md` 后跑 `scripts/apply-grading.py`。）
<!-- grading:end · 以上由 scripts/apply-grading.py 写入 -->
- 出现「改了 spec 还挂回原 Task」「`--retry-of` 会继承原来的机器」这类答案，直接不及格
- 24 题全对 = 可以放心让它派活

判据（答案要点）在 `self-test-key.md`：仓库里是 `templates/self-test-key.md`，装完之后是 `<你的家目录>/memory/self-test-key.md`。**它故意不放进技能文件，也不放在题目文件里**——放进去就成了抄答案，检不出「没读过原文」。

---

## 把仓库丢给 bot，让它自己装（推荐用法）

不用自己动手。把仓库地址 + 下面这段提示词发给任何一个 Orca bot，它会自己装好并自测。

**短版**（够用，适合信任执行力强的 bot）：

```
把 https://github.com/eternaling/orca-bot-kit 装到你自己身上，然后按 docs/QUIZ.md 自测。
步骤照 README 的「安装」一节；docs 和 skills 必须一起装，只装 skills 会断链。
答题时只读 QUIZ 的题目（答案已经不在那个文件里了）；答完再去对 self-test-key.md
（仓库里是 templates/self-test-key.md，装完之后是 <你的家目录>/memory/self-test-key.md）。
最后告诉我：错了几题、错在哪些、你觉得说明书哪里没讲清。
```

**完整版**（推荐，避免它偷工或去编内容；8 步）：

```
有一个仓库是给 Orca bot 用的调优包，请把它装到你身上并做一次自测。
仓库：https://github.com/eternaling/orca-bot-kit

按顺序做。任一步做不到就如实告诉我，**不要猜也不要编**。

1) 拿到仓库。注意 Windows 上没有 /tmp，先建临时目录：
   T=$(mktemp -d) && git clone --depth 1 https://github.com/eternaling/orca-bot-kit.git "$T/kit"
   若 `git config --get http.sslBackend` 输出 `schannel`，clone 可能遇到 handshake 问题（报者机器报 `curl 35 schannel: failed to receive handshake`；本机未复现 clone 失败），可试 Windows 兜底：
   git -c http.sslBackend=openssl clone --depth 1 https://github.com/eternaling/orca-bot-kit.git "$T/kit"
   本机实测 schannel push 失败、同一 push 用 `-c http.sslBackend=openssl` 成功；此证据不等于复现 clone 失败。
   若失败，也可试 gh repo clone eternaling/orca-bot-kit "$T/kit"（须先安装 gh）
2) 读两个文件：README.md 和 AGENTS.md。看懂它是什么、该放哪里。
3) **先备份**（覆盖同名文件是破坏性操作）：把现有 skills/ 与 docs/orca-map/ 各复制一份到临时目录，
   装坏了要能退回去。**不存在的就记作「无」，不要创建空目录。**
4) 按 README「安装」一节装到你自己身上。**四样一起装**（docs 五份 / 两个技能 /
   memory/self-test-key.md / standards/grading.md）。只装 skills 不装 docs，
   技能里那些「去读 md」的引用会全部断链。
   - 目标目录已有其他文件时：**合并、不要删原有文件**
   - **刻意不装 `docs/README.md`**：它是仓库里的目录索引，拷过去就会变成一份没人校验、
     会静默过期的副本（v1.11.0 的决定）
5) 装完先验证真的到位，把输出贴给我：`ls` 五个目标路径是否都在；**再**在新会话里让它
   「列出你能看到的全部 skill 名字」，名单里要有 orca-map 与 dispatch-worker。
   脚本按 bot.json 的 agent 分派（目录见 README「支持矩阵」），把它打印的那段「这次做了什么」
   一起贴给我——上面写着哪部分是实测、哪部分是未核。
   名单里没有先分清是哪种 agent：pi 是项目信任门（<家目录>/.agents/skills 不登记就静默不加载，
   修法：<home>/.pi/agent/trust.json 加一条 `"<bot 家目录>": true`，先备份；或起会话带 pi -a）；
   claude 实测没有这道门；其余 agent 未核，**别猜**，如实报给我。
6) 自测：只读 docs/QUIZ.md 的 24 题（这个文件里只有题目，没有答案），把答案写到
   `<你的家目录>/memory/self-test-answers-YYYYMMDD.md` 留痕（无留痕视为未自测）。
   这一轮**不要读判据**——仓库里的 templates/self-test-key.md 与装完之后的
   memory/self-test-key.md 是同一个文件的两个位置。
7) 答完再去读判据，逐题判对错。每题要有**一处可核对的依据**（逐字原文片段 / 能跑的命令 /
   字段名或参数名 / 完整枚举值，四类任一）；只有结论、四类都没有的不算过。
8) 回复我四件事：①装成功的路径清单 ②24 题错了几题（含「结论对但没给验法」的）
   ③错题号与错因 ④你认为说明书哪里写得不够清楚（这条最有价值，请认真给）

关于 SOUL.md：如果 README 要求往你的 SOUL.md 加指针，**先征求你 owner 的同意**；
不要自行修改。没改也要在回复里说明。
```

**为什么这段话值得存在**：它把这个仓库的验收标准变成可执行的动作——「装好」= 五个路径真的存在；「学会」= 24 题能答对；「说明书合格」= 一个没读过的 bot 能自己走完流程。错得多不是你或它的问题，请把它的第 ④ 条反馈带回来（或直接开 issue），那比分数有用。发布者也拿这段做回归：每次改完判据，找一个新 bot 走一遍，看有没有退回。

---

## 仓库里有什么

```
orca-bot-kit/
├── README.md                   ← 你正在读的（人看的入口）
├── AGENTS.md                   ← agent harness 会自动读的落点（比 README 更直接）
├── CHANGELOG.md / ROADMAP.md   ← 说法什么时候改过 / 下一步改什么
├── VERSION                     ← 包版本
├── orca-baseline.txt           ← 对账时的 Orca 版本（drift.sh 拿它比）
├── docs/
│   ├── orca-map.md             ← 唯一事实来源
│   ├── orca-map.html           ← 由 md 自动生成（勿手改）
│   ├── orca-panorama.html      ← 全景示意图（手工，可能落后）
│   ├── orca-workflow.html      ← 流转示意图（手工，可能落后）
│   ├── QUIZ.md                 ← 24 题（只有题目；判据在 templates/）
│   ├── README.md               ← 本目录的文件清单与定版信息（刻意不随安装复制）
│   └── reviews/                ← 历史评审记录（过程，不作依据）
├── skills/{orca-map,dispatch-worker}/SKILL.md  ← 前者是索引，后者是派活动作清单
├── templates/self-test-key.md  ← 自测判据（别放进技能文件）
├── standards/grading.md        ← 判分标准的唯一事实源（三处由脚本同步）
├── scripts/                    ← install.ps1 / update.ps1 / build-html.js / apply-grading.py / check.sh /
│                                 test-check.sh / drift.sh / drift-checks.txt / mutations/
└── LICENSE                     ← MIT
```

**两个技能是索引不是正文**：`skills/orca-map` 只讲文件在哪、8 条口径的主题、什么时候读什么；`skills/dispatch-worker` 是动手清单（必查 5 项 / spec 四样 / 派发命令 / 岔路动作 / 验收 / 收尾）。**同一说法只存一份详文**——以前把正文抄进技能，改一处必漏一处，漂移过好几轮。同理 `docs/orca-map.html` 是生成物（改完 md 跑 `node scripts/build-html.js`），两份 HTML 以前是手抄副本，`check.sh` 只能查标签结构、抓不住内容漏抄，所以才改成生成。

---

## 版本与迭代

知识包也要有版本，不然你分不清手里的判据是不是已经过期。版本号在根目录 `VERSION`。
**总则：少跳第一位，多用后两位。**

| 位 | 什么时候升 | 意味着 |
|---|---|---|
| **MAJOR** | 用法 / 文件清单 / 安装方式不兼容，或结构重写 | 旧版的「怎么装、怎么用」不再成立（例：安装从三样变四样） |
| **MINOR** | **判据被推翻或重写** / 新增判据 / 新增命令覆盖 / 新增题目 | 内容变了，但装法与用法不变 |
| **PATCH** | 错字、措辞、出处补齐、规则文字调整 | 结论不变 |

> 判据被推翻 **不再** 算 MAJOR（自 v4.0.1 起）：真会被读的是 CHANGELOG 条目，不是号。

**两个升级触发器**（缺一不可）：

1. **发现判据错了** —— 立即升，旧说法同时删干净（不要「保留但标注已废弃」两套并存）
2. **Orca 自己升级了** —— 文档里的 CLI 行为是照 `1.4.282` 核的。Orca 升级后，涉及 CLI 的判据要**重核一遍**：`orca agent-context --json` 拿最新 schema，逐条对。核实后判据没变就不升版本，只在 CHANGELOG 记一句「已对账 X.Y.Z，无变化」。

### 怎么知道该重核了：`drift.sh`

不要靠人记得。跑：

```bash
./scripts/drift.sh            # 0=无漂移  1=有原文消失(判据可能失效)  2=Orca 版本变了
./scripts/drift.sh --verbose  # 额外打出每条命中在哪
```

它把 `scripts/drift-checks.txt` 里那 21 条**关键 CLI 原文**逐条拿去当前 Orca 的 `agent-context --json` 与 `skills get orchestration` 里找，找不到就报；外加比对 `orca-baseline.txt`（对账时的 Orca 版本）与当前 `orca --version`。

**为什么必须单独一个脚本**：`check.sh` 只查本仓库自身是否自洽（标签、题数、版本号），它**看不见外部 CLI 变了**。判据过期是静默的——文档看着一切正常，但引用的原文已经不存在了。

它已经抓到过一次：清单里原本写着「`read it with --source auto or --source transcript`」，而实际原文是 `Read output with worker-read --source auto or --source transcript, which always work; …`。那是凭记忆记岔的句子——脚本一跑就露了。

升级步骤：改内容 → `./scripts/check.sh` → 加 CHANGELOG 一节 → 改 `VERSION` → `git commit` → `git tag vX.Y.Z` → `git push origin master --tags`。

想知道下一步要改什么，看 [ROADMAP.md](ROADMAP.md)。

---

## 维护

改**任意一份**后固定做三步：

1. **全局搜旧说法** —— 改了什么词，`grep` 整个仓库确认别处没有旧说法
2. **数一遍数量词** —— 标题写「四条 / 两种 / 9 个」，对着内容数一遍
3. **改一处就同步全部** —— 同步清单**只存一份**，在 `docs/orca-map.md` 的「维护」一节（`orca-map.md` / 两张手工示意图 / `QUIZ.md` / 本文件 / `skills/orca-map` / `skills/dispatch-worker`，外加 `MEMORY.md` 里那一行）。这里不抄第二份——抄过，然后两处漂移了。

`docs/orca-map.html` 是生成物，**不在手改清单里**（改完 md 跑生成器即可）；两张手工示意图只在**结构关系**变了才动，它们带「可能落后」声明，不承担事实准确性的责任。

这三条不是形式。历史自查 13 处错里 6 处源于漏做前两步，第 7 处是同步清单本身被抄漏。

跑机械检查：

```bash
./scripts/check.sh       # 7 项：两份 HTML 结构(含星号) / QUIZ 与判据数量 / 版本 / 生成物 / 判分标准 / 变异用例数 / 示例与规则（含 botOwner）
./scripts/drift.sh       # 外部：当前 Orca 的 21 条 CLI 原文是否还对得上
./scripts/test-check.sh  # 检查器自己的变异测试：25 个用例——20 个必须被 check.sh 抓到，另 5 个是已知缺口（[GAP]，见 ROADMAP）
.\\scripts\\update.ps1 -BotName "<bot 名>" -Check  # 已安装副本与仓库逐项比对（只读）
```

`test-check.sh` 是**检查器的自测**。为什么需要：`check.sh` 是手写逻辑，本身没被检查过；它退化成「关键词存在性检查」时会给出**假绿灯**，而假绿灯比没有检查更危险——一旦绿灯，就没人会再人工看那几处了（历史上有一次就是这样，v1.5.4 第 6 项）。改任何检查逻辑后，先跑它。

⚠️ **25 个用例里有 5 个是明确不设防的（`[GAP]`）**，输出会把它们逐个标出来，结尾是 `通过 20 / 20（另有 5 项为已知缺口）` —— **这是正常状态，不是失败**。那 5 个的共同点是「块外追加相反说法」这类语义级改动，机器抓不到（`6b` 黑名单曾试过，换同义词就漏，已退）。要新增守护须遵守冻结条款，并同时交一条能抓住的变异样本，详见 `ROADMAP.md` 的「已知缺口」。

`check.sh` 第 4 项会**重新生成一遍 `orca-map.html` 逐字比对**——md 改了忘生成，它会直接失败。这是「内容漏抄」这类错唯一可靠的防法。

### 体检一个装好的 kit：8 项清单

**`check.sh` 绿 ≠ 没问题。** 它只验「本仓库自身自洽」（数量词对得上、md 与生成物字节同步），不验**渲染结果**、不验**装完之后是否断链**、不验**手绘图内容**、不验 git 卫生；外部 CLI 是否变了是 `drift.sh` 的事。完整清单如下，每条都附上它**真抓到过**的例子——找不到例子的项不叫检查项：

| # | 查什么 | 判据 | 抓到过什么 |
|---|---|---|---|
| 1 | 自检绿 | `./scripts/check.sh`（7/7）与 `./scripts/drift.sh; echo exit=$?`（`0`） | `drift.sh` 抓到 `send --type` 九→八（`heartbeat` 被 Orca 移除） |
| 2 | 装完不断链、且**真的生效** | ①列出每个「去读 X」的引用，确认**装完后的路径**真的存在；②新会话「列出全部 skill 名字」里要有 `orca-map` 与 `dispatch-worker`（装到盘上 ≠ 进会话）；③先看这个 bot 的 `agent` 属于哪一档：`pi` `claude` `codex` `opencode` `copilot` `cline` 是**实测**，其余按「支持矩阵」的「未核」/「无目录」处理——**「未核」不能当通过，也不能当不通过** | `docs/orca-map.html`、`standards/grading.md` 根本没被安装脚本拷贝；以及四条路径全在、会话里一个都看不到（pi 项目信任门，v4.1.0 修） |
| 3 | **生成物渲染对**（不是只比字节） | 抽 2–3 行最复杂的表格，看 html 里有没有多列 / 断码段 / 裸 `<agent>` | `build-html.js` 不认转义 `\|` → 两行塌成三列、`<agent>` 被当标签吞掉，而 `check.sh` 一直绿 |
| 4 | 手绘图与 md 一致 | grep 关键枚举（如 `九种` / `heartbeat`）与写死的数字 | `orca-panorama.html` 还写着「共九种」并列 `heartbeat`；`check.sh` 按设计不验它内容 |
| 5 | 无写死瞬时值 | grep `[0-9]+ ?个 (bot\|automation)` 之类；瞬时值一律现查 | 页头「Bot 5 / Repo 9 / automation 0」，现查是 6 / 10 / 6 |
| 6 | 基准口径自洽 | `orca-baseline.txt` / README / docs 的版本数字能否互相解释 | 1.4.278 / 1.4.279 / 1.4.281 三个数字并存、无一处说明（v3.0.0 已统一） |
| 7 | 仓库卫生 | `git push --tags --dry-run` 必须 `exit=0` 且输出无 `rejected` | `v1.10.1` 本地与远端指向不同 → 每次 `push --tags` 都中断 |
| 8 | 冻结条款没被顺手破 | `git diff --stat` 里不该出现 `check.sh` 的新检查 | 守住项；破了就等于悄悄改判据 |

改完提交时请在 `CHANGELOG.md` 记一行：**改了什么说法、为什么**。

---

## 这些结论哪来的

不是凭空写的，是三轮独立评审 + 两轮自查打出来的，过程记录在 `docs/reviews/`（**只作过程记录，不作依据**）：一审 10 条（对质后定为 9 条独立问题）、二审 5 条；自查两遍共 13 处，主要是「一处改了别处没改」和「标题/数量词与实际不符」；另有交叉审计三轮，专门抓「改了副本忘定版」「技能里存了第二份正文」。

**最有价值的一条教训**写在 `skills/dispatch-worker` 的坑清单里：worker 交回的「实测数字」必须自己复现一遍——曾有一份报告写着「实测 100 条记录」，用同一条命令跑出来只有 12 条。

## License

MIT
