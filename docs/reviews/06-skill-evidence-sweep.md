# 06 · 「每个 agent 到底加载不加载技能」实测清扫（v4.3.0）

**这不是判据。** 判据看 `../orca-map.md` 与 `../../README.md`「支持矩阵」。本文是过程记录：把 41 个 registry id
逐个试了一遍，说明每条结论是怎么来的、哪一条还卡着。

- 基线：本地 master `5bdd3b7`，VERSION 4.2.0 → 本次升 4.3.0
- 分支：`feat/skill-evidence-4.3.0`
- 判据原则：**只用「能列出/打印技能清单」的原生命令，不问模型**（问模型会拒答或答错，已证伪）
- 探针：在 `%TEMP%` 下建一次性目录，每个候选目录各放一个**名字不同**的 `SKILL.md`
  （`.agents/skills/probe-agents`、`.claude/skills/probe-claude`、`.codex/skills/probe-codex`…），
  这样「哪个名字出现」就等于「它读了哪个目录」。跑完整个临时目录已删除。

## 一、41 个 id 逐行结果

| agent | 判据命令 | 结果 | 证据等级 | 卡点 |
|---|---|---|---|---|
| `codex` | `codex debug prompt-input` | 同时列出 `.agents/skills` 与 `.codex/skills` 的探针 | **实测** | — |
| `claude` | 会话记录里 `- orca-map:` | 注入项目级 `.claude/skills` | **实测** | — |
| `cursor` | grep Cursor IDE 二进制 | 命中 `.cursor/skills`、`.agents/skills`、`.claude/skills` | **未核** | 无 headless CLI；`cursor-agent` 无 Windows 版 |
| `droid` | `droid --help` / `droid doctor` | 有 `--disable-builtin-skills`；二进制含 `.factory/skills/`、`.claude/skills` | **未核** | 无 list 子命令，且 `droid doctor` 报 `Not logged in` |
| `continue` | `cn --help` | bin 叫 `cn`（不叫 `continue`），**没有** skill 子命令；bundle 含 `.continue/skills` | **未核** | 无枚举命令 |
| `trae` | grep Trae `resources/app` | 有 `ExtHostChatSkills`，但**未找到** `.trae/skills` 路径 | **未核** | 无 CLI；目录本身无依据 |
| `grok` | — | 本机未安装 | **未核** | 无 CLI 可验 |
| `aug` | `auggie skills list` | `No API key found`；`--help` 有 `--skill`/`--no-skills`；bundle 含 `.augment/skills` | **未核** | **卡在授权** |
| `muse` | — | 本机未安装 | **未核** | 无 CLI 可验 |
| `zcode` | — | 本机未安装 | **未核** | 无 CLI 可验 |
| `codebuddy` | `codebuddy skills list` | `Authentication required`；bundle 含 `.codebuddy/skills`(93 处)、`.claude/skills`、`.agents/skills` | **未核** | **卡在授权** |
| `kiro` | `kiro --help` | `kiro.exe [options] [paths...]` 只有 GUI 启动器；app 含 `.kiro/skills`、`.agents/skills`、`.claude/skills` | **未核** | 无 headless 子命令 |
| `antigravity` | grep Antigravity `resources/app` | 含 `.gemini/config/skills/`、`.gemini/skills`、`.agents/skills`、`.claude/skills` | **未核** | 无 headless 子命令 |
| `openclaude` | — | 本机未安装 | **未核** | 无 CLI 可验 |
| `autohand` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `goose` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `crush` | `npm view crush-ai` | `crush-ai@1.0.0` **没有 bin** | **无目录** | 无技能目录，不适用（包不提供 CLI） |
| `command-code` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `mistral-vibe` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `qwen-code` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `rovo` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `openclaw` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `devin` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `opencode` | `opencode debug skill` | 一次列出 `.opencode/skills`、`.agents/skills`、`.claude/skills` 三处探针 | **实测** | — |
| `pi` | `pi -p` + `~/.pi/agent/trust.json` | 列出 `.agents/skills` 里的探针 | **实测** | 有门：`trust.json` 登记（**本包能登记**） |
| `amp` | `amp skill list` | 直接进 device 登录流程（`ampcode.com/auth/cli/device`） | **未核** | **卡在授权** |
| `kilo` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `cline` | `cline skill list` / `--json` | 列出 `.agents/skills` 探针；`cline.exe` 自身也含 `/.agents/skills` 与 `/.claude/skills/` | **实测** | — |
| `kimi` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `copilot` | `copilot skill list` | `Project skills:` 列出 `.github/skills`、`.agents/skills`、`.claude/skills` | **实测** | — |
| `opencode2` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `mimo-code` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `omp` | — | 本机未安装 | **未核** | 无 CLI 可验 |
| `prime-agent` | — | 本机未安装 | **未核** | 无 CLI 可验 |
| `qoder` | `qoder --help` | `qoder.exe [options] [paths...]` 只有 GUI 启动器；app 含 `.qoder/skills`、`.agents/skills`、`.claude/skills` | **未核** | 无 headless 子命令 |
| `qoder-cn` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `codebuff` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `freebuff` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `ante` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `jcode` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |
| `dsh` | — | 无技能目录依据 | **无目录** | 无技能目录，不适用 |

### 额外一个：`gemini` 不在 41 个 registry id 里，但真机测过

`grep -o 'id:\`[a-z0-9-]*\`' skill-install-providers-*.js` 的 41 个 id 里**没有 `gemini`**
（Orca 会去扫 `~/.gemini/skills`，但不给 gemini 装技能），所以 `install.ps1` 没有它的 `$Plans`。

| agent | 判据命令 | 结果 | 证据等级 | 卡点 |
|---|---|---|---|---|
| `gemini` | `gemini skills list --all` | 用户级 `~/.agents/skills` 能列出；项目级打印 `Skipping project agents due to untrusted folder` | **实测：有门** | 两道门，本包**登记不了** |

两道门的出处：
1. 工作区信任 → `~/.gemini/trustedfolders.json`
2. 每个项目级技能按内容 hash 确认 → `~/.gemini/acknowledgments/agents.json`
   （源码 `getAcknowledgedAgentsService()` / `isAcknowledged(projectRoot, name, hash)`，
   `Storage.getAcknowledgedAgentsPath()` 返回 `<globalGeminiDir>/acknowledgments/agents.json`）

`--skip-trust` 只对会话生效，**`gemini skills list` 不认**：`gemini skills list --all --skip-trust`
→ `Unknown arguments: skip-trust`。所以**本包无法登记 gemini 的项目级技能**。

## 二、「实测」这档从 2 涨到 6

| | 4.2.0 | 4.3.0 |
|---|---|---|
| 实测 | 2（`pi`、`claude`） | **6**（`pi`、`claude`、`codex`、`opencode`、`copilot`、`cline`） |
| 未核 | 18 | 16 |
| 无目录 | 21 | 19 |

另有 `gemini` 实测为「有门」，但它不在 41 个 id 内，单列不计入上表。
`cline` 是净变化里最实质的一条：**上一版把它判成「无目录」是错的**，实测它读 `.agents/skills`。

## 三、必须你登录才能测的（owner 可自行收口）

这 4 个的命令都在，但**每条命令都先过授权**，本包按硬约束没有登录任何账号、没填任何凭据：

| agent | 登录后代跑的命令 | 会得到什么 |
|---|---|---|
| `amp` | `amp skill list` | 需要 `ampcode.com/auth/cli/device` 的 device code |
| `aug` | `auggie skills list` | 需要 API key 或 `auggie auth login` |
| `codebuddy` | `codebuddy skills list` | 需要 `/login` |
| `droid` | （无 list 子命令）`droid doctor` 后看 TUI 里的 skills 面板 | 需要 `Not logged in` → 登录；注意 droid 本身没有 list 子命令 |

`gemini` 不需要登录（能列出用户级），但项目级需要**交互确认**，无法脚本化。

## 四、装包记录（包名 / 版本 / 有没有 bin）

| 包 | 版本 | bin | 结论 |
|---|---|---|---|
| `droid` | 1.23.0 | `{droid: bin/droid}` | **真 CLI，已装**；`@factory-ai/droid` 官方 registry 是 **404**，那个名字不存在 |
| `cursor-agent` | 1.0.3 | **无 bin** | 空包，**不能作为支持证据** |
| `@cursor/agent` | — | — | 官方 registry **404**，不存在 |
| `crush-ai` | 1.0.0 | **无 bin** | 空包，不能作为支持证据 |
| `@continuedev/cli` | 1.5.47 | `{cn: dist/cn.js}` | bin 叫 **`cn`**，不叫 `continue` |
| `@augmentcode/auggie` | 1.2.3 | `{auggie: ...}` | 有 bin，命令卡授权 |
| `@tencent-ai/codebuddy-code` | 2.187.0 | `{codebuddy, cbc, ...}` | 有 bin，命令卡授权 |

`cursor-agent` 的官方安装脚本 `https://cursor.com/install` 只认 `linux`/`darwin`：

```
case "${OS}" in Linux*) OS="linux";; Darwin*) OS="darwin";; *) "Unsupported operating system"; exit 1;;
```

包确实存在（`downloads.cursor.com/lab/2026.11.22-e9042b2/linux/x64/agent-cli-package.tar.gz` → 200），
**但没有 Windows 构建**（Windows/x64 → 403）。所以 Windows 上没有 `cursor-agent` CLI。

## 五、这一轮新发现的通用事实

`.agents/skills` **不是某个 agent 的私有目录，而是跨 agent 的约定目录**。两条独立依据：

```bash
cline skill list --json     # 每个技能的 agents 字段直接给出「读这个目录的全部 agent」
opencode debug skill        # .opencode/skills、.agents/skills、.claude/skills 一次全列
```

`cline skill list --json` 里 `.agents/skills` 一项的 `agents` 字段是 9 个：
Amp、Antigravity、Cline、Codex、Cursor、Gemini CLI、GitHub Copilot、OpenCode、Pi。

**推论**：registry 里 `globalSegments`/`workspaceSegments` 都是 `null` 的 agent，推不出「它不支持技能」——
`cline` 就是反例。这条已写进 `docs/orca-map.md`「`.agents/skills` 是跨 agent 的通用技能目录」一节。

⚠️ 反过来的坑（也写进 md 了）：目录对 ≠ 读得到。`gemini` 的项目级有门，就是这个反例。

## 六、改了什么（文件 : 行号）

| 文件 | 位置 | 改了什么 |
|---|---|---|
| `scripts/install.ps1` | `:80-93` | 证据等级说明重写：三类依据（实测 / agent 自身源码 / Orca 依据） |
| `scripts/install.ps1` | `:104-109` | 组 A 改成 6 个实测：`pi` `claude` `codex` `opencode` `copilot` `cline`，每条 Note 写判据命令 |
| `scripts/install.ps1` | `:110-125` | 组 B（未核）逐条写清判据与卡点 |
| `scripts/install.ps1` | `:126` | `amp` 从「无目录」改为「未核（卡在授权）」 |
| `scripts/install.ps1` | `:127-130` | 组 C 从 21 个减到 19 个（`cline` 转实测、`amp` 转未核） |
| `scripts/install.ps1` | `:217-221` | 「已知的门只有 pi 一道」→「本包能登记的只有 pi 一道」，并补 gemini 两道门的说明 |
| `scripts/install.ps1` | `:274-278` | `Gate -eq 'none'` 的提示不再硬写「Claude Code 2.1.332」，改成按 `$AgentName` 说 |
| `README.md` | `:128-183` | 支持矩阵：证据等级定义重写 + 新增「判据 / 卡在哪」列 + 41 行逐行同步 |
| `README.md` | `:184-190` | 新增 `gemini` 脚注（两道门、本包登记不了） |
| `README.md` | `:250` | 「其余 39 个（18 未核 + 21 无目录）」→「其余 35 个（16 未核 + 19 无目录）」 |
| `README.md` | `:~478` | 判分表里「`pi`/`claude` 是实测」补全成 6 个 |
| `docs/orca-map.md` | `:319-341` | 新增一节：`.agents/skills` 是跨 agent 通用目录（含两条复核命令；**不抄 agent 清单**） |
| `docs/orca-map.html` | 全文 | `node scripts/build-html.js` 重新生成（v4.3.0 指纹 `6ae8463a`，61.1 KB） |
| `VERSION` | `:1` | `4.2.0` → `4.3.0`（新增判据 = MINOR） |
| `CHANGELOG.md` | `:29` | 新增 `## v4.3.0 · 2026-11-30` 一节 |

未改动：`scripts/check.sh`（冻结条款）、`docs/QUIZ.md`（23 题不变）、`standards/grading.md`、两份示意图。

## 七、三项检查输出

```
$ ./scripts/check.sh
== 1/6 两份 HTML 结构 ==        panorama OK / workflow OK
== 2/6 QUIZ 与判据数量自洽 ==   标题=23 题目=23 判据答案=23 泄漏=否 -> OK
== 3/6 版本一致性 ==           VERSION='4.3.0' CHANGELOG首节='4.3.0' -> OK
== 4/6 生成物与示意图 ==       orca-map.html 与 md 同步（v4.3.0 指纹 6ae8463a）
== 5/6 判分标准三处一致 ==     数据源四类齐全 OK / 逐字一致 OK / 标记各 1 对 OK
== 6/6 变异用例数 ==           用例数一致：19 -> OK
全部通过 ✓

$ ./scripts/drift.sh
Orca 基准版本: 1.4.282 / 当前: 1.4.282   ✓ 版本未变
检查 21 条，漂移 0 条 → 无漂移 ✓

$ ./scripts/test-check.sh
通过 14 / 14（另有 5 项为已知缺口）→ 可守的 14 类全部抓到 ✓
```

## 八、还留着的口子

1. `amp` / `auggie` / `codebuddy` / `droid` 仍是「未核」——需要一台**已登录**的机器各跑一次第三节目录里的命令。
2. `cursor` 在 Windows 上没有 CLI，除非 Cursor 出 Windows 版；目前只能靠 IDE 二进制里的字符串当依据。
3. `trae` 的 `.trae/skills` **没找到任何路径依据**。Orca registry 说它有，但我 grep 不到。这条建议 owner 找一台装了 Trae 的机器用模型自述法兜底核一次。
4. `kiro` / `qoder` / `antigravity` 只装了 GUI 版，没有 headless 子命令——要实测得等它们各自的 CLI（如 kiro-cli）落地。
