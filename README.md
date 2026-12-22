# orca-bot-kit

帮助 Orca bot 派发 worker，也帮助验收人核对交付。用 [orca-map](skills/orca-map/SKILL.md) 查结构与参数，用 [dispatch-worker](skills/dispatch-worker/SKILL.md) 选工作区、读回执、判断能否安全重试。两项技能共用一份[地图](docs/orca-map.md)，不安装也能直接查阅。

**包版本 `5.0.1`** · [变更记录](CHANGELOG.md) · [版本标签](https://github.com/eternaling/orca-bot-kit/tags) · [路线图](ROADMAP.md)

从 v4.5.0 或未打标签的 4.6.0 [升级到 5.0.1](#更新已经装过的-bot) 时，请先检查文档目录中的 `read-map.py` 和 omp 技能入口。包号标识源码内容，正式发布状态请核对标签及其指向的提交。

| 能力 | 可以用它做什么 |
|---|---|
| 派发与验收 | 分清启动、执行、完成和验收，处理失联、重试与熔断 |
| 按需读取 | 按场景提取原文，证据不足回到同一份全文 |
| 版本适配 | 核对 CLI 原文、上下文、示例选项及各 agent 的技能入口 |
| 实战评估 | 分开记录自评、独立复核和授权实操，用脱敏案例复测 |

## 60 秒路线：这是什么 / 怎么装 / 怎么验 / 怎么维护

[首次安装](#安装四样一起装) · [让 bot 自装](#把仓库丢给-bot让它自己装推荐用法) · [手动安装](#手动安装任意平台) · [旧版升级](#更新已经装过的-bot) · [验证](#装好了吗一句话验推荐) · [常见问题](#没装好怎么查)

[按需读取](#按需读取) · [支持矩阵](#支持矩阵每个-agent-的技能装到哪) · [自测](#自测24-题怎么知道你真学会了) · [进阶案例](docs/cases/README.md) · [漂移检测](#怎么知道该重核了driftsh) · [贡献与发布](#维护)

**快速开始**　在可信仓库根目录用 Python 3.8+ 查看一个场景，命令只读，不会启动 worker。

```bash
python -I -X utf8 docs/read-map.py start
```

想长期使用，先确认已有 bot 的目录名和 `bot.json` 中的 `agent`，再看[安装前提与 PowerShell 命令](#安装四样一起装)。**默认地图由多个 bot 共用，pi 项目信任可能允许执行扩展**，请先核对影响范围。

## 关键数字与枚举（每条都能当场核）

<details>
<summary>查看包清单、版本依据与 CLI 枚举</summary>

**判据核对基准 Orca `1.4.282`** 是上次逐条核对的版本。**当前对账版本 `1.4.318`** 只覆盖 21 条 CLI 原文、所选上下文与示例选项名。用 `orca --version` 查本机版本。

| 事实 | 值 | 依据 |
| --- | --- | --- |
| 包版本 | `5.0.1` | 根目录 `VERSION`；`check.sh` 第 3 项核它与 CHANGELOG 首节一致 |
| 判据核对基准 / 对账版本 | Orca `1.4.282` / `1.4.318` | 全面核对基准见 `docs/README.md` 与生成页页头。对账版本见 `orca-baseline.txt`，运行 `orca --version` 查本机版本 |
| 安装内容 | 四样，五个目标路径 | 文档目录（五份文档和提取工具）、两个技能目录、判据册、判分标准 |
| 技能策略 | [支持矩阵](#支持矩阵每个-agent-的技能装到哪) | `scripts/providers.json` 同时生成安装表和矩阵 |
| 自测几题 | **24 题**（编号 1–24 连续） | `docs/QUIZ.md` 标题「24 问」与正文「**共 24 题**」 |
| `send --type` 几种 | **八种** | 查 `orca orchestration send --help` 的 `--type <type>` 选项。通常默认 `status`，给本机 bot 发信须显式选 `handoff`、`question` 或 `status` |
| Dispatch `state` 几态 | **至少五态**：`ready` / `succeeded` / `failed` / `stopped` / `abandoned` | md「三条岔路」实测（官方未公布完整枚举，以实测为准；**与 Task 六态不是一套**） |
| Task 状态 | **六态**：`pending` / `ready` / `dispatched` / `completed` / `failed` / `blocked` | `task-update` 的 notes：`Valid --status values: …` |

</details>

## 60 秒速记（不安装也够用；详文只在 md，这里不抄正文）

<details>
<summary>派前、回执、重试与验收速查</summary>

1. 能直接验证的小事自己做。隔离、并行或独立复核时再派，先核对目标机、材料、工具、agent 和模型。`--on` 不保证文件可达。
2. 一个工作区只放一个写手。`--repo` 只定代码来源，改父级清不掉 `botOwner`。项目归属同时看 `botOwner` 与 `workspaceLineage.parentWorkspaceKey`，再核对 SHA 和未提交内容。
3. 简版退出 0 可能还没看到回合，`ready` 仅确认启动。按 `next` 处理待办，无待办结束回合等通知，不轮询。等待输入时先看问题和授权要求。
4. `lost` 或 `unverifiable` 先查 `worker-show`，不要自行催促、停机、释放或重派。`failed` 和 `closed_agent_terminal` 不能证明退出。确认旧写手已停、原因已处理且允许重试，再查最新失败。已执行的远端尝试限原端或结算后回本机，同链连续三次启动失败停报，不换 Task 绕过。
5. `worker_done` 报 `succeeded` 仍可能有测试失败。对照实际改动、测试和剩余事项，自己复跑关键结论。`worker-read --source transcript` 有截断，缺证据先查产物。别凭 `structworker_…` 推定有交互窗格，区分没有终端输出和输出已释放。

依据见[地图](docs/orca-map.md)的工作区对照实验、回执表、三条岔路与验收清单。参数以 `orca orchestration worker-start --help` 复查。

</details>

## 按需读取

仓库内先看 [AGENTS.md](AGENTS.md)。[结构与参数](skills/orca-map/SKILL.md)和[派发与验收](skills/dispatch-worker/SKILL.md)各有场景表。将快速开始命令里的 `start` 换成 `receipt` 看回执、`recover` 查恢复、`accept` 做验收。安装或升级用 `install`，手装另读 `manual` 和 `matrix`，自装自测走[完整流程](#把仓库丢给-bot让它自己装推荐用法)。

安装后进入技能所指的地图目录，运行 `python -I -X utf8 read-map.py receipt`。工具从相邻 md 按标题返回原文，保留表格、代码块和注释。安装类场景只在仓库从根 README 提取。未知场景、多参数或标题异常可能返回全文并警告，工具不验证语义。脚本不可信、缺少工具、选不准、输出截断或证据不足时，直接读同一来源全文。原文不可读、受损或冲突时停报。

## 安装：四样一起装

在可信目标包根目录使用 Windows PowerShell 5.1 或 PowerShell 7。其他平台见[手动安装](#手动安装任意平台)。先确认以下三点。

1. **目标 bot 已存在。** `-BotName` 是 `~/.orca/bots` 下的单个目录名。核对 `bot.json` 的 `agent` 和[支持矩阵](#支持矩阵每个-agent-的技能装到哪)。未知 ID 会中止，无目标的 Provider 只装内容。仅全局的入口会影响其他项目，获明确授权后才加 `-GlobalSkills`。Muse 设置了 `XDG_CONFIG_HOME` 时先人工核定。
2. **确认共享与备份。** 默认 `~/.orca/docs/orca-map/` 由使用它的 bot 共用。需独立版本时，首次安装、升级和核验全程传相同的 `-DocsDir "D:\My Docs\orca-map"`。用本机专用绝对路径，避开仓库、bots、pi 配置和异常链接。备份所有将替换的内容及入口，保留其他文件，勿清空目录。
3. **pi 先确认项目可信。** 默认安装可能写入 `~/.pi/agent/trust.json`。项目信任还允许加载项目配置、安装缺失的项目包和执行扩展。未经授权或使用 `--agent-dir` / `PI_CODING_AGENT_DIR` 自定义配置时，安装、升级、核验均加 `-SkipPiTrust`，另核实际配置。已有拒绝或冲突时停报，请主人决定。**不要用 `pi -a` 绕过拒绝或当作排障探针**，它会覆盖本次运行的信任决定。

**首次安装**　将 `my-bot` 换成目标目录名。以下示例使用默认地图，不读写 pi 信任表。仅在确认默认配置适用并获授权后，才去掉两条命令中的 `-SkipPiTrust`。

```powershell
.\scripts\install.ps1 -BotName "my-bot" -SkipPiTrust
.\scripts\update.ps1 -BotName "my-bot" -SkipPiTrust -Check
```

逐条执行，失败先停。脚本预检四样内容、技能入口与适用的信任登记后写入。项目入口优先用 junction，创建失败时可回退到副本。只装 `skills/` 会断链。**五个目标路径**如下，后四项相对 bot 家目录。

| 路径 | 预期内容 |
|---|---|
| `~/.orca/docs/orca-map/` 或指定目录 | `orca-map.md`、生成网页、两张示意图、`QUIZ.md` 与 `read-map.py` |
| `skills/orca-map/` | 结构索引 `SKILL.md` |
| `skills/dispatch-worker/` | 派发索引 `SKILL.md` |
| `memory/self-test-key.md` | 答完再看的判据册 |
| `standards/grading.md` | 判分标准 |

<details>
<summary>Windows 配置校验与 pi 1.9.0 信任细节</summary>

`bot.json` 和适用的 pi `trust.json` 必须是严格 UTF-8 的 JSON 对象，允许开头一个 UTF-8 BOM。Windows 安装器拒绝 UTF-16、非法字节、重复顶层键、注释和尾逗号。配置损坏时写入前中止，更新器也会在拉取前预检。请先备份并人工核实，脚本不会转码抢救或补写损坏的信任文件。

仅当 bot 使用 pi、未传 `-SkipPiTrust` 且 `~/.pi` 存在时，安装器才检查或补登记默认信任表。它不会追随自定义配置根。`-Check` 也可能跳过此项。pi 本身可继承祖先决定，不能仅凭缺本目录记录断定未加载。若命令行、扩展和信任表均未给出决定，默认策略为 `ask` 且无交互界面时，pi 会拒绝加载项目资源。参见 pi 1.9.0 的 `dist/config.js`、`dist/core/project-trust.js` 和 `dist/cli/args.js`。

pi 1.9.0 的 `dist/core/trust-manager.js` 用 `JSON.parse(stripBom(...))` 读取信任表，只接受 `true`、`false` 和 `null`。从 bot 目录逐级向上找最近的布尔决定，`null` 表示继续查找。本 bot 已明确拒绝信任、继承了拒绝决定或同一路径的决定互相矛盾时，保留原文件并在写入前中止。本包要求本 bot 有登记，已有 `true` 或 `null` 继承 `true` 时保留原文件。缺记录或本 bot 的 `null` 无可继承的决定时，`-Check` 只报缺失，安装才补 `true`，保留其他记录。

Windows 下按 pi 从 bot 目录启动的方式解析信任路径（`dist/utils/paths.js` 的 `getPathComparisonKey`）。`\bots\test` 和 `/bots/test` 从 bot 所在卷的根开始，普通相对路径从 bot 目录开始，带盘符的完整路径和完整 UNC 路径保留各自的根。`D:foo`、`D:`、不完整的 UNC、设备路径或含非法文件名字符的键会使预检停止，请人工确认原意后使用完整绝对路径。安装、更新和 `-Check` 均不借用安装进程的当前盘。

Windows 安装器按 pi 的 JavaScript `toLowerCase()` 比较完整路径，原键按解码后的字符逐一判重，不合并不同拼写。例如 `Straße` 和 `STRAẞE` 指向同一项，`STRASSE` 则是另一项。补登记只追加本 bot 的键，或将完全同名且无继承决定的 `null` 改为 `true`，保留其他键的原文。仅含 ASCII、基本汉字和扩展 A 汉字的路径可直接比较。其他 Unicode 字符需要可信的 `node.exe`，安装、更新和 `-Check` 找不到它或无法可靠比较时会在写入前停止。

</details>

### 手动安装（任意平台）

先读[首次安装](#安装四样一起装)和[支持矩阵](#支持矩阵每个-agent-的技能装到哪)。**复制前**核定 bot、实际 agent、共享目录与信任范围，暂停并发写入。逐级检查目录和同名目标，拒绝错链、异常文件类型及无法确认归属的副本。备份五个目标路径、两个技能入口（记录链接目标）和可能更改的信任文件。不存在的记为缺失。失败后先对照备份恢复，手装没有自动回退。

<details>
<summary>Windows 手装核验与 macOS / Linux 的 pi 示例</summary>

**Windows**　优先使用上面的安装脚本。手装时按五路径表逐项复制，先用 `Get-Item -Force -LiteralPath <入口路径> | Format-List FullName,LinkType,Target` 核对项目技能根，再核对两项技能。普通目录下的逐项 junction 应分别指向本 bot 的 `skills/<name>`。检查两份 `SKILL.md` 的内容，最后运行同范围 `-Check`。

**已有整目录链接（v5.0.1 起）**　例如 `<bot>/.agents/skills` 或 `<bot>/.claude/skills` 整体为 junction 时，仅接受项目入口直接指向本 bot 的真实 `skills` 目录。脚本同时核对路径、卷和文件身份，两项受管技能及其 `SKILL.md` 不得再跳转。安装、升级和回退只改真实路径，缺件也不在链接下另建入口。用户级根、错链及无法核实的目标仍会中止。请保持目录布局稳定，暂停其他写入后再安装。v5.0.0 会拒绝这种根链接，不要为通过旧检查而拆掉已有链接。

**macOS / Linux**　以下为 Bash、Python 3.8+ 和默认路径的 pi 示例，需从可信仓库根目录执行。把 `my-bot` 换成已确认的单个目录名。脚本只接受新入口或已有正确的绝对符号链接。它在独占目录备份将覆盖的文件并记录链接，**不改信任表**。其他 agent 请另按矩阵选入口，不能照搬 pi 路径。

```bash
(
  set -eu
  umask 077
  name=my-bot
  case "$name" in ''|.|..|*/*) exit 1 ;; esac
  BOT="$HOME/.orca/bots/$name"
  docs="$HOME/.orca/docs/orca-map"
  dir="$BOT/.agents/skills"
  python3 -I - "$BOT" "$docs" <<'PY'
import json, sys
from pathlib import Path

bot, docs = map(Path, sys.argv[1:])
def check(path, directory=False):
    if not path.is_absolute():
        sys.exit(f"需要绝对路径 {path}")
    for p in (path, *path.parents):
        if p.is_symlink():
            sys.exit(f"遇到链接 {p}")
        if not p.exists():
            continue
        if directory or p != path:
            if not p.is_dir():
                sys.exit(f"需要目录 {p}")
        elif not p.is_file() or p.stat().st_nlink != 1:
            sys.exit(f"需要独立普通文件 {p}")

def unique(pairs):
    if len(dict(pairs)) != len(pairs):
        sys.exit("配置键重复")
    return dict(pairs)

config = bot / "bot.json"
check(config)
if json.loads(config.read_text("utf-8-sig"), object_pairs_hook=unique).get("agent") != "pi":
    sys.exit("仅适用 pi")
check(bot / ".agents/skills", True)
targets = [docs / n for n in ("orca-map.md", "orca-map.html", "orca-panorama.html",
                               "orca-workflow.html", "QUIZ.md", "read-map.py")]
targets += [bot / "memory/self-test-key.md", bot / "standards/grading.md"]
targets += [bot / "skills" / s / "SKILL.md" for s in ("orca-map", "dispatch-worker")]
for target in targets:
    check(target)
PY
  for s in orca-map dispatch-worker; do
    src="$BOT/skills/$s"
    dst="$dir/$s"
    if [ -L "$dst" ]; then
      [ "$(readlink "$dst")" = "$src" ] || { echo "错链 $dst" >&2; exit 1; }
    elif [ -e "$dst" ]; then
      echo "同名入口冲突 $dst" >&2
      exit 1
    fi
  done
  backup=$(mktemp -d "$HOME/.orca/kit-backup.XXXXXXXX")
  echo "备份目录 $backup"
  index=0
  for file in "$docs" "$BOT/skills/orca-map" "$BOT/skills/dispatch-worker" \
              "$BOT/memory/self-test-key.md" "$BOT/standards/grading.md" \
              "$dir/orca-map" "$dir/dispatch-worker"; do
    index=$((index+1))
    printf '%s ' "$index" >> "$backup/manifest"
    if [ -L "$file" ]; then
      printf '%s -> %s\n' "$file" "$(readlink "$file")" >> "$backup/manifest"
    elif [ -e "$file" ]; then
      printf '%s\n' "$file" >> "$backup/manifest"
      cp -RPp "$file" "$backup/$index"
    else
      printf '缺失 %s\n' "$file" >> "$backup/manifest"
    fi
  done
  mkdir -p "$docs" "$BOT/skills/orca-map" "$BOT/skills/dispatch-worker" \
           "$BOT/memory" "$BOT/standards" "$dir"
  cp docs/orca-map.md docs/orca-map.html docs/orca-panorama.html \
     docs/orca-workflow.html docs/QUIZ.md docs/read-map.py "$docs/"
  cp skills/orca-map/SKILL.md "$BOT/skills/orca-map/"
  cp skills/dispatch-worker/SKILL.md "$BOT/skills/dispatch-worker/"
  cp templates/self-test-key.md "$BOT/memory/"
  cp standards/grading.md "$BOT/standards/"
  for s in orca-map dispatch-worker; do
    dst="$dir/$s"
    [ -L "$dst" ] || ln -s "$BOT/skills/$s" "$dst"
    [ "$(readlink "$dst")" = "$BOT/skills/$s" ] || exit 1
    cmp "skills/$s/SKILL.md" "$dst/SKILL.md"
  done
)
```

成功后逐项核对内容与入口。若需调整信任，由主人按真实配置目录在 pi 中处理，先备份原表，保留已有决定。任何一步失败都不要继续宣称安装成功。

</details>

### 安装后续

脚本另复制 `docs/reviews/` 供追溯，`-Check` 不核它。`docs/README.md` 是仓库索引，刻意不安装。脚本不改 `SOUL.md` 或 `MEMORY.md`。需要长期指针时，bot 不该擅改 `SOUL.md`，先征得同意，再按实际目录加入以下内容。

> 结构与口径见 `~/.orca/docs/orca-map/orca-map.md`。按 `skills/orca-map` 或 `skills/dispatch-worker` 的场景读取，证据不足读同一份地图全文。

接着[核验入口和新会话](#装好了吗一句话验推荐)，再做[自测](#自测24-题怎么知道你真学会了)。

### 支持矩阵：每个 agent 的技能装到哪

优先使用项目入口，只有用户级入口时须授权 `-GlobalSkills`。**实测**指历史探针，**未核**指尚未证实加载，**无目标**表示本包不建入口。启动 ID、社区 CLI 键和本包目标各有用途。旧入口不会自动清理。

<details>
<summary>展开完整矩阵、证据来源和本机对照命令</summary>

`scripts/providers.json` 是本包的安装策略源。`python scripts/providers.py` 核验矩阵和安装表。以下只读命令适用于 Windows PowerShell，资源布局以 Orca 1.4.318 为参照。

```powershell
$resources = Split-Path (Split-Path (Get-Command orca).Source)
python -X utf8 scripts/providers.py --resources $resources
orca agent installed --environment local --json
```

前一条比对 `app.asar.unpacked/out/shared` 下 `skills/installation/skill-install-providers.js`、`skills-cli-agent-keys.js`、`agent-launch/catalog/tui-agent-selection.js` 及 `app.asar` 内 `out/main/chunks/packed-backend-deferred-*.js` 的项目扫描补充表和 Muse 默认根与安装策略的对应关系。格式不符须人工查证。后一条现查本机启用且能启动的 Agent。模型查询与启动限制见地图「参数取值」和 `orca agent models --help`。

表内 registry 两列依次为 `workspaceSegments`、`globalSegments`，括号是 `homeEnv`。项目路径相对 bot 家目录。空值不证明无法加载，扫描根只证明 Orca 会扫描。CLI 键只用于社区安装工具。

**CodeBuddy**（Windows 本机 Orca 1.4.315 实测，1.4.318 复核）。用 `orca skills install --skill orca-cli --agent codebuddy --dry-run --json` 查看计划中的 `role: agent`。全局默认用 `~/.codebuddy/skills`，有效的 `CODEBUDDY_CONFIG_DIR` 优先，直接在其下接 `skills`。本机 CLI 去掉首尾空白并规范化绝对路径，空白、相对路径、盘根、用户家目录本身或其祖先均未覆盖默认值。合法目录可以在家目录外，先核对目标再决定是否授权。加 `--local` 时，已有的项目 `.codebuddy/skills` 不受该变量影响，缺少此目录时本机计划仅列共享入口。核对依据为 `orca skills install --help` 和 `app.asar.unpacked/out/main/chunks/node-cli-desktop-*.js` 的 `homeEnv` 与 `providerRootOverrides`。

本包安装、更新和 `-Check` 始终以 bot 下的 `.codebuddy/skills` 为项目入口，缺失时安装可补建。即使传 `-GlobalSkills` 也不改用或追加用户级入口。项目路径经过异常链接时中止，不回退到用户目录。尚未验证 CodeBuddy 新会话加载。

<!-- providers:begin -->

44 个 Provider 中，项目级 20 个，仅全局 3 个，无目标 21 个。末尾另列 3 个仅在启动目录的 ID，安装器拒绝这些 ID。

| Agent | registry 项目 / 用户 | 社区 CLI 键 | 本包目标 | 加载证据 |
|---|---|---|---|---|
| `codex` | — / — | `codex` | 项目 `.codex/skills` | 实测 · codex debug prompt-input |
| `claude` | `.claude/skills` / `.claude/skills` (`CLAUDE_CONFIG_DIR`) | `claude-code` | 项目 `.claude/skills` | 实测 · 会话记录 - orca-map: |
| `cursor` | — / `.cursor/skills` | `cursor` | 项目 `.cursor/skills` | 未核 · 项目扫描根 |
| `gemini` | — / — | `gemini-cli` | 无目标 | 无 · 历史用户级探针不授权写入共享目录，项目加载有门槛 |
| `droid` | — / — | `droid` | 项目 `.factory/skills` | 未核 · 项目扫描根 |
| `continue` | `.continue/skills` / `.continue/skills` | `continue` | 项目 `.continue/skills` | 未核 · registry |
| `trae` | `.trae/skills` / `.trae-cn/skills` | `trae-cn` | 项目 `.trae/skills` | 未核 · registry |
| `grok` | `.grok/skills` / `.grok/skills` (`GROK_HOME`) | `grok` | 项目 `.grok/skills` | 未核 · registry |
| `aug` | `.augment/skills` / `.augment/skills` | `augment` | 项目 `.augment/skills` | 未核 · registry |
| `muse` | — / — | — | 仅全局 `~/.config/muse/skills` | 未核 · home-muse，仅默认配置根 |
| `zcode` | — / `.zcode/skills` | `zcode` | 仅全局 `~/.zcode/skills` | 未核 · registry |
| `codebuddy` | `.codebuddy/skills` / `.codebuddy/skills` (`CODEBUDDY_CONFIG_DIR`) | `codebuddy` | 项目 `.codebuddy/skills` | 未核 · registry，CODEBUDDY_CONFIG_DIR 仅影响 Orca 用户级目标，本包只用项目入口 |
| `kiro` | `.kiro/skills` / `.kiro/skills` (`KIRO_HOME`) | `kiro-cli` | 项目 `.kiro/skills` | 未核 · registry |
| `antigravity` | — / `.gemini/config/skills` | `antigravity` | 仅全局 `~/.gemini/config/skills` | 未核 · registry |
| `openclaude` | `.openclaude/skills` / `.openclaude/skills` (`OPENCLAUDE_CONFIG_DIR`) | `claude-code` | 项目 `.openclaude/skills` | 未核 · registry |
| `autohand` | — / — | `autohand-code` | 无目标 | 无 · 无已核定目标 |
| `goose` | — / — | `goose` | 无目标 | 无 · 无已核定目标 |
| `crush` | — / — | `crush` | 无目标 | 无 · 无已核定目标 |
| `command-code` | — / — | `command-code` | 无目标 | 无 · 无已核定目标 |
| `mistral-vibe` | — / — | `mistral-vibe` | 无目标 | 无 · 无已核定目标 |
| `qwen-code` | — / — | `qwen-code` | 项目 `.qwen/skills` | 未核 · 项目扫描根 |
| `rovo` | — / — | `rovodev` | 无目标 | 无 · 无已核定目标 |
| `openclaw` | — / — | `openclaw` | 无目标 | 无 · 无已核定目标 |
| `devin` | — / — | `devin` | 无目标 | 无 · 无已核定目标 |
| `opencode` | — / — | `opencode` | 项目 `.opencode/skills` | 实测 · opencode debug skill |
| `pi` | — / — | `pi` | 项目 `.agents/skills` | 实测 · pi -p，需项目信任 |
| `amp` | — / — | `amp` | 无目标 | 无 · amp skill list 需登录，无核定目录 |
| `kilo` | — / — | `kilo` | 无目标 | 无 · 无已核定目标 |
| `cline` | — / — | `cline` | 项目 `.agents/skills` | 实测 · cline skill list |
| `kimi` | — / — | `kimi-code-cli` | 无目标 | 无 · 无已核定目标 |
| `copilot` | — / — | `github-copilot` | 项目 `.github/skills` | 实测 · copilot skill list |
| `opencode2` | — / — | `opencode` | 无目标 | 无 · 无已核定目标 |
| `mimo-code` | — / — | — | 无目标 | 无 · 无已核定目标 |
| `minimax-code` | — / — | — | 无目标 | 无 · 无已核定目标 |
| `omp` | — / — | — | 项目 `.omp/skills` | 未核 · 项目扫描根 |
| `prime-agent` | — / — | — | 项目 `.prime/agent/skills` | 未核 · 项目扫描根 |
| `qoder` | — / — | `qoder` | 项目 `.qoder/skills` | 未核 · 项目扫描根 |
| `qoder-cn` | — / — | `qoder-cn` | 无目标 | 无 · 无已核定目标 |
| `codebuff` | — / — | — | 无目标 | 无 · 无已核定目标 |
| `freebuff` | — / — | — | 无目标 | 无 · 无已核定目标 |
| `ante` | — / — | — | 无目标 | 无 · 无已核定目标 |
| `jcode` | — / — | — | 无目标 | 无 · 无已核定目标 |
| `dsh` | — / — | — | 项目 `.dsh/skills` | 未核 · 项目扫描根 |
| `reasonix` | — / — | — | 无目标 | 无 · 无已核定目标 |
| `aider` | 不在 registry | — | 无目标 | 无 · 无已核定目标 |
| `claude-agent-teams` | 不在 registry | `claude-code` | 无目标 | 无 · 无已核定目标 |
| `hermes` | 不在 registry | `hermes-agent` | 无目标 | 无 · 有 home-hermes 扫描线索，无本包安装授权 |
<!-- providers:end -->

`gemini skills list --all` 历史上能列出用户级 `~/.agents/skills`，项目加载受工作区信任与逐技能确认限制。本包不写该共享目录和 Gemini 信任文件。`omp` 从旧版用户级候选改用项目扫描根，升级后请人工核对旧入口是否重复。

</details>

## 更新已经装过的 bot

**从 v5.0.0 升级。** 如果项目技能根已是直达本 bot 真实 `skills` 的 junction，保留原链接，直接在新版包中按下方步骤核验和更新。若仍报路径异常，先核对链接目标和两项技能，勿拆链重试。

**从 v4.5.0 或未打标签的 4.6.0 直接升级到 5.0.1。** 4.6.0 开发期间的不同提交共用包号，部分副本已有下列改动。先取得可信目标包，从它的根目录运行更新和核验。旧包可能没有 `update.ps1`，也可能漏查工具与入口。

1. **核对来源。** 对照可信发布记录核实仓库和目标提交。Git 副本用 `git remote -v`、`git rev-parse HEAD`、`git status --short --untracked-files=all` 核对，使用干净副本。ZIP 请从已核实的提交取得，解压至新目录。不要把新文件叠到旧包上。
2. **备份并协调共享目录。** 留存原包、提交和安装参数。在安装目录之外备份原地图目录、两项技能、判据册、判分标准、`bot.json` 和适用的 pi 信任表。记录各入口的归属、链接目标或独立副本内容，以及原先不存在的路径。默认地图共享，更新一个 bot 会影响所有共用者。先约定升级和回退时间，再逐个升级获授权的 bot 并分别核验技能。
3. **对照旧清单。** v4.5.0 的五份文档旁须补齐同包的 `read-map.py`。手装按[完整清单](#手动安装任意平台)同步，缺 Python 时可以读同一份地图全文，但缺脚本会使新版 `-Check` 失败。
4. **使用 omp 时先查旧入口。** v4.5.0 加 `-GlobalSkills` 可在 `~/.omp/agent/skills/` 创建入口。新版在 `<bot>/.omp/skills/` 核验 `orca-map` 和 `dispatch-worker`，加该开关也不会管理旧入口。旧 junction 若指向本 bot 的技能会随源更新，独立副本可能仍是旧版。新版不会清理或核验它们。先核对其他项目是否依赖，再经授权处理冲突。实际加载与优先级须在新会话确认。

Windows 用 PowerShell 5.1 或 7，更新需 Git Bash 能调用 `python`（Python 3）和 `node`。场景提取用 Python 3.8+。先按[安装前提](#安装四样一起装)核对严格 UTF-8 JSON、明确的 `agent`、链接和权限。**沿用原 `-DocsDir`**，自定义时三条命令都加相同的绝对路径。pi 未获授权或使用自定义配置时全程保留 `-SkipPiTrust`，另核实际配置。该选项跳过信任表，不授予信任。遇拒绝或冲突先停报。将 `my-bot` 换成目标目录名，每条单独执行。

```powershell
.\scripts\update.ps1 -BotName "my-bot" -SkipPiTrust -Check
.\scripts\update.ps1 -BotName "my-bot" -SkipPiTrust -NoPull
.\scripts\update.ps1 -BotName "my-bot" -SkipPiTrust -Check
```

第一次 `-Check` 只读定位差异，不拉取。只有预期缺失或过期才继续，遇到配置、路径、来源或权限异常先处理。最后一次应在所选范围通过，再验证实际加载。若原判据册暂不覆盖，可在更新及核验时同加 `-SkipSelfTestKey`，它不会移走已有答案。

<details>
<summary>自动拉取、跨包核验与失败回退</summary>

- 省略 `-NoPull` 时，Git 工作副本默认执行 `git pull --ff-only`，没有 Git 仓库则跳过。只有信任跟踪分支及将执行的代码时才自动拉取。更新器在拉取前预检本机配置和运行时，之后调用目标包 `bash scripts/check.sh` 和安装器。
- 内容按 UTF-8 核对，允许文件头 BOM 和换行差异。跨包 `-Repo ... -Check` 要求两边 `install.ps1`、`install-files.ps1` 和 `update.ps1` 字节一致，不执行外部包的检查脚本。优先直接进入可信目标包。
- 已有正确的 junction 随源技能更新，即使这次未写用户级目录也会生效。仅全局的入口缺失或副本过期时，先确认影响再授权。遇错链停止，保留其他文件。
- 安装器把要替换的现有文件和 `manifest.json` 存到 `~/.orca/backups/orca-bot-kit/` 下的本次备份目录。写入或安装内核验失败会尝试回退，已拉取的 Git 提交不回退。
- **人工回退**（含升级成功后决定退版）时先暂停相关更新，保留报错与现状。对照升级前备份和本次清单，协调恢复共享地图、各 bot 的技能、判据和入口。信任表逐项核对，只撤销本次获准撤销的改动。仅移除已确认本次新增且无人依赖的文件或链接，保留链接目标与其他人的改动。按原提交的清单核对内容和链接，再开新会话验证。遇并发变更或归属不明就停下核实。

</details>

## 装好了吗？一句话验（推荐）

分别记录**内容、入口、会话加载、知识抽查**。前两项用目标包 `-Check` 和路径核验，后两项看下面的证据。退出 0 只说明所选范围一致，跳过的项目要列明。无目标时只报告内容结果，入口不适用，会话未验证。

### 先做一步：新开一个会话

确认是刚安装的 bot 和正确的工作目录，重开聊天。部分 agent 启动时才采集技能，新旧会话回答不同只能提供排查线索。

### 第二步（每个 bot 都要做）：技能真的加载了吗

先问「列出你能看到的全部 skill 名字，逗号分隔」。同时找 `orca-map` 和 `dispatch-worker`。模型可能漏报或编造名字，**仅凭回答不能证明已加载或未加载**。

<details>
<summary>如何核对实际入口与会话证据</summary>

在目标 bot 家目录、相同 agent 配置下检查两个名称和来源路径，排除来自其他项目或用户级同名技能的结果。以下是历史探针，先核对本机命令帮助。

- pi 与 Claude 可从获准查看的本次会话注入记录核对两项技能。历史用过 `pi --mode json -p "hi"` 和 `claude -p "hi"`，这些会启动真实会话，需另有授权。不要公开原始会话日志。
- Codex 的 `codex debug prompt-input` 可检查构造的提示词。OpenCode 的 `opencode debug skill`、Copilot 的 `copilot skill list` 和 Cline 的 `cline skill list` 可查发现结果。
- 能列出入口或构造提示词，不代表某个现有会话实际加载或调用了两项技能。缺少本次会话证据时，写明已证实的层级和未验证项。

</details>

### 验证口令

只问规则，无需实际派发。保留命令主语，其他子命令可能允许同名选项一起使用。

```text
orca orchestration worker-start 里，--item 和 --on 能一起用吗？请回答能否，并给出依据和变通办法。
```

### 一眼判

合格回复需同时满足三项。

1. 明确回答不能。
2. 给出 `orca orchestration worker-start --help` 中的 `It can't be combined with --on.`，或已有运行报错中的 `--item can't be combined with --on`。
3. 事后回到原 Run 所在端挂账。本机 Run 用 `orca bot item link <n> dispatch:<id> --environment local`，`item comment` 只写评论。

### 没装好怎么查

| 现象 | 先做什么 |
|---|---|
| 旧版缺脚本或核验范围不明 | [从可信目标包升级](#更新已经装过的-bot)，核对自定义目录、跳过项和旧入口 |
| 内容一致，缺技能 | 对照[矩阵](#支持矩阵每个-agent-的技能装到哪)检查两个入口的实际路径、链接目标和副本，确认启动目录与配置 |
| pi 没列出技能 | 核对实际配置根、当前目录与祖先的决定、默认策略和 UI 条件。保留拒绝，勿强制信任 |
| 新会话能发现技能但答错 | 检查读取记录和地图版本，按 `flags` 查限制，别据一次回答推断安装状态 |
| 没有目标或加载未核 | 分别报告内容、入口与会话证据，经 owner 同意后可用地图指针 |

## 自测（24 题，怎么知道你真学会了）

先验收五个路径，再暂移 bot 的判据册，独立回答 [QUIZ](docs/QUIZ.md)。保存原答后恢复并对照 `memory/self-test-key.md`。仓库的 `templates/self-test-key.md` 也包含答案，答完前不要打开。首次安装不要用 `-SkipSelfTestKey` 代替验收。

<details>
<summary>安全暂存和恢复判据册（任选一种）</summary>

使用可信目录，在同一个 shell 里分两次执行。保留暂存路径，确认无其他写手。先核对源文件和父目录，遇到链接、重名或移动失败就停报，不覆盖现有文件。

**PowerShell**　将 `my-bot` 替换成目录名。

```powershell
$key = Join-Path $HOME '.orca\bots\my-bot\memory\self-test-key.md'
$hold = New-Item -ItemType Directory -Path (Join-Path $HOME ('.orca\quiz-' + [guid]::NewGuid())) -ErrorAction Stop
$saved = Join-Path $hold.FullName 'self-test-key.md'
$saved
[IO.File]::Move($key, $saved)
```

保留原答后恢复，即使中途放弃也要恢复。

```powershell
[IO.File]::Move($saved, $key)
```

**Bash**　同样先替换 `my-bot`。

```bash
key="$HOME/.orca/bots/my-bot/memory/self-test-key.md"
hold=$(mktemp -d "$HOME/.orca/quiz.XXXXXXXX") &&
  printf '%s\n' "$hold" && mv "$key" "$hold/self-test-key.md"
```

保留原答后恢复。若目标已存在，保留暂存文件并人工核对。

```bash
[ -n "$hold" ] && [ ! -e "$key" ] && [ ! -L "$key" ] &&
  mv -n "$hold/self-test-key.md" "$key" && [ ! -e "$hold/self-test-key.md" ]
```

</details>

### 自测分数的边界

暂移只能降低误读概率。写入时间不能证明先答后看，满分也不能证明真实派发能做对。由主人或未参与作答的人独立复核。想评估行为时，先单独给出[场景输入](docs/cases/scenes.json)，保留原答后按[案例流程](docs/cases/README.md)审核脱敏证据，模拟回放与授权实操分别报告。

<details>
<summary>展开判分、留痕和污染声明（由 standards/grading.md 同步）</summary>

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

</details>

## 把仓库丢给 bot，让它自己装（推荐用法）

将已核实的目录、提交或可信包发给目标 bot，附上这段提示。只有仓库地址时，可从 [GitHub](https://github.com/eternaling/orca-bot-kit) 获取副本，核对实际版本和功能后再执行。

```text
请把 orca-bot-kit 装到你自己身上并自测。先读完整 README.md 和 AGENTS.md。
1. 核对来源、提交、自己的 bot 目录、agent、共享地图范围和支持矩阵。缺资料或冲突就停报。
2. 先检查并备份所有会覆盖的文件和入口。按首次安装或旧版升级流程装齐四样，保留其他文件。
   未授权不写全局目录或信任表，不覆盖拒绝。修改 SOUL.md 前先征得 owner 同意。
3. 列出五个目标路径与核验范围，分别报告内容、两个入口、实际新会话加载和验证口令结果。
   不能开新会话或缺证据就标未验证，不能用文件存在代替。
4. 按自测节独占暂存已验收的判据册。只读题目和允许的参考资料，先独立答完 24 题，
   在 bot 的 memory/self-test-answers-YYYYMMDD.md 留下原答，再恢复判据册并逐题自评。
   作答前不读仓库或已安装的答案。复测按要求声明污染，不因自测自行派发。
5. 回报安装路径、跳过项、自评错题数和原因、独立复核或待复核、实操证据或未验证，
   以及说明书哪里不清楚。未完成就指出停在哪一步。
```

## 仓库里有什么

[文档索引](docs/README.md)列出地图、网页、示意图和历史评审的用途。地图正文只维护一份，技能保留索引。行为评估材料仅供仓库使用，候选案例不会自动改变地图、安装或记忆。

<details>
<summary>展开目录树</summary>

```
orca-bot-kit/
├── README.md                   ← 你正在读的（人看的入口）
├── AGENTS.md                   ← agent harness 会自动读的落点（比 README 更直接）
├── CHANGELOG.md / ROADMAP.md   ← 说法什么时候改过 / 下一步改什么
├── VERSION                     ← 包版本
├── orca-baseline.txt           ← 对账时的 Orca 版本（drift.sh 拿它比）
├── docs/
│   ├── read-map.py             ← 从原文按场景提取，安装到地图旁
│   ├── orca-map.md             ← 唯一事实来源
│   ├── orca-map.html           ← 由 md 自动生成（勿手改）
│   ├── orca-panorama.html      ← 全景示意图（手工，可能落后）
│   ├── orca-workflow.html      ← 流转示意图（手工，可能落后）
│   ├── QUIZ.md                 ← 24 题（只有题目；判据在 templates/）
│   ├── README.md               ← 本目录的文件清单与定版信息（刻意不随安装复制）
│   ├── cases/                  ← 脱敏样本、评分与复核说明
│   └── reviews/                ← 历史评审记录（过程，不作依据）
├── skills/{orca-map,dispatch-worker}/SKILL.md  ← 场景索引与行动前检查
├── templates/self-test-key.md  ← 自测判据（别放进技能文件）
├── standards/grading.md        ← 判分标准的唯一事实源（三处由脚本同步）
├── scripts/                    ← install.ps1 / update.ps1 / build-html.js / apply-grading.py / check.sh /
│                                 install-files.ps1 / test-*.py / test-install.ps1 / test-check.sh / mutations/
│                                 drift.sh / drift.py / drift-checks.txt / cli-context.json / maintenance.py /
│                                 providers.json / providers.py / receipts.py / practice.py
└── LICENSE                     ← MIT
```

</details>

## 版本与迭代

包版本由 `VERSION` 标识，发布状态另看 [CHANGELOG](CHANGELOG.md) 和实际标签。判据重写、新增命令覆盖或题目按 MINOR，装法或用法不兼容、结构重写按 MAJOR，结论不变的修正按 PATCH 评估。措辞微调和单纯对账不升版。具体步骤见[维护](#维护)。

### 怎么知道该重核了：`drift.sh`

安装了 Orca 的机器在仓库根目录运行 `bash scripts/drift.sh`，加 `--verbose` 可看逐条结果。退出 0 表示所查范围通过，1 表示变化或无法核实，2 表示仅版本变化。后两种都需人工复核。[CI](.github/workflows/check.yml) 不运行此项。

<details>
<summary>漂移检测覆盖哪些内容</summary>

- `scripts/drift-checks.txt` 的 21 条引文里，20 条查 `orca agent-context --json` 或 `orca skills get orchestration`，`send --type` 单独查 `orca orchestration send --help` 的整行选项。`scripts/cli-context.json` 固定所选命令的限定语，另查 worker-start 独立帮助、远程重试与退出条件、worker_done 和 send 相关选项。`--agent` 的开放示例列表变化也会报告。
- 对地图和 README 中 Bash、PowerShell 围栏内以 `orca` 开头的两级命令示例，只用 schema 核对识别出的命令和选项名。不会执行示例、比较文档示例增删或验证取值与全部语义。技能正文只查指定标题和引文，相近行只作线索。
- 沿输出核对地图、技能场景、题目与判据册，再按[矩阵](#支持矩阵每个-agent-的技能装到哪)复查本机资源。版本变化时还要查未覆盖的行为和历史实测。不要把引文命中当成全面复核。

</details>

## 维护

贡献前先搜索全仓旧说法，逐一核对标题和表格中的数量，再按[地图维护清单](docs/orca-map.md#维护)同步相关文件。结论变化记入 [CHANGELOG](CHANGELOG.md)，遵守 [ROADMAP 冻结条款](ROADMAP.md#冻结条款v200-起生效)。不要手改生成区块。

**仓库根目录执行**，Windows 请选择 Git Bash。CI 使用 Python 3.12 与 Node.js 20。修改检查逻辑时先跑变异测试。

```bash
bash scripts/check.sh
bash scripts/test-check.sh
python -B -X utf8 scripts/test-maintenance.py
python -B -X utf8 scripts/test-reading.py
python -B -X utf8 scripts/test-receipts.py
python -B -X utf8 scripts/test-practice.py
```

Windows 上另用 PowerShell 跑两套隔离安装回归。脚本使用一次性用户目录和临时副本。

```powershell
powershell.exe -NoProfile -File scripts/test-install.ps1
pwsh.exe -NoProfile -File scripts/test-install.ps1
```

<details>
<summary>生成依赖、回归范围和发版顺序</summary>

1. 完成改动后同步数据源。改 `scripts/providers.json` 后用 `python scripts/providers.py --write` 更新矩阵和安装表。改 `standards/grading.md` 后用 `python scripts/apply-grading.py` 同步三处。改 README 或地图标题时同步 `docs/read-map.py` 的标题顺序、场景和相关样本。
2. **先同步版本，再生成和检查。** 正式升版时先改 `VERSION`、CHANGELOG 首个版本节和 README 页头、关键数字表两处包号。确已复核 CLI 后才手改 `orca-baseline.txt`、本页、`docs/README.md`、地图相关版本与引文并记入 CHANGELOG。全面核对基准只随逐项复核更新。
3. 地图、包版本、全面核对基准或对账版本变动后运行 `node scripts/build-html.js`，再用 `node scripts/build-html.js --check` 对照。两张手绘图只在结构关系改变时调整。
4. 跑以上检查及本机 `bash scripts/drift.sh`，按下方清单复核渲染、入口和未覆盖项。授权发布前确认最终提交、目标分支与待发布标签，逐一推送已确认的目标，不要顺带推送其他本地标签。

`check.sh` 的 7 项覆盖示意图结构、题号及判据、版本与交付依赖、生成物、判分标准、变异样本数、示例与规则。`bash scripts/test-check.sh --list` 列出 44 个用例，33 个反例须命中指定错误，4 个 GAP 交人工复核，7 个正例须放行。题号后用点或右括号加空格，全卷写「编号是连续的 1–24」，批次另列。题目与判据首行 `topic` 要随正文移动，机器不能判断语义。

`test-reading.py` 默认无需旧树，按字符统计入口与选段。可选 `--before <目录>` 只接受另存的第一批后、第二批前快照，需要旧回执标题和旧手装锚点。四批合并提交的父提交缺前者，不能代替。没有快照就省略，不据此宣称节省比例。装有 tiktoken 时可加 `--o200k <本地词表文件>` 离线计数。命中证据只说明规则可见。

</details>

### 体检一个装好的 kit：8 项清单

<details>
<summary>人工验收与已知缺口</summary>

| 核查项 | 判据 |
|---|---|
| 仓库和外部 CLI | `check.sh` 七项通过，`drift.sh` 的非零结果已复核并说明 |
| 安装和使用 | 五路径、两个入口、实际会话、知识抽查分开核验，未知项保留 |
| 生成网页 | 抽查复杂表格、转义竖线、行内代码和尖括号，字节同步不能证明渲染正确 |
| 手绘图 | 与地图对照结构和关键枚举，标明可能落后 |
| 瞬时值 | bot、项目、automation 数量和工作区根目录现查 |
| 版本 | 全面核对、CLI 对账、包版本和真实发布状态分别核实 |
| Git | 核对工作区、目标提交与标签，确认无同名冲突 |
| 冻结条款 | 不随意新增检查项，新增须有漏检证据及变异样本 |

</details>

## 这些结论哪来的

[历史评审](docs/reviews/README.md)记录了三轮独立评审、两轮自查和后续探针。历史记录只用于追溯。地图[验收与收尾](docs/orca-map.md#验收与收尾)保留了实测数字无法复现、生成网页表格错位等案例，说明为什么要重跑关键结论。

<details>
<summary>早期安装与口令验证的经验</summary>

- 旧版记录中，要求模型列出技能时曾有 20%–40% 的漏报，还出现过并未注入的技能名。省略命令主语的验证口令也曾仅有 2/9 答对。两者都是当时的样本，不能当作当前准确率。
- Windows 上有读者报告 Git 使用 schannel 时克隆失败。当时本机只复现了推送失败，单次改用 `git -c http.sslBackend=openssl` 后推送成功。克隆问题仍需按实际错误核实，可另用已安装的 `gh repo clone eternaling/orca-bot-kit` 获取副本，不要关闭证书验证。

</details>

## License

[MIT](LICENSE)
