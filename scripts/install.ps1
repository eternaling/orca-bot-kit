# 把 orca-bot-kit 装进一个 Orca bot
# 用法：
#   .\scripts\install.ps1 -BotName "my-bot"
#   .\scripts\install.ps1 -BotName "local-bot" -DocsDir "D:\mydocs\orca-map"
#   .\scripts\install.ps1 -BotName "my-bot" -SkipPiTrust    # 不替你在 pi 的 trust.json 里登记
#   .\scripts\install.ps1 -BotName "my-bot" -GlobalSkills   # 该 agent 没有项目级技能目录时，改它的用户级目录
# 不传 -BotName 时会列出可选的 bot 目录。
#
# 第 5/5 步按 bot.json 里的 agent 分派：技能落到「那个 agent 会读的目录」；本包能登记的门只有 pi 一道，
# 并且每次都打印「哪部分是实测、哪部分未核」。agent 对照表见 README 的「支持矩阵」。

param(
    [string]$BotName,
    [string]$DocsDir = "$HOME\.orca\docs\orca-map",
    [switch]$SkipPiTrust,
    [switch]$GlobalSkills,
    [switch]$SkipSelfTestKey
)

$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
$contentRewriteCount = 0
$Repo = Split-Path -Parent $PSScriptRoot
$BotsRoot = Join-Path $HOME ".orca\bots"

if (-not $BotName) {
    Write-Host "可用的 bot 目录（在 $BotsRoot 下）：" -ForegroundColor Cyan
    Get-ChildItem -Path $BotsRoot -Directory -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.Name }
    Write-Host "`n用法： .\scripts\install.ps1 -BotName <名字>" -ForegroundColor Yellow
    exit 1
}

$BotDir = Join-Path $BotsRoot $BotName
if (-not (Test-Path $BotDir)) {
    Write-Error "找不到 bot 目录：$BotDir"
}

# 失败时不要默默半途而废：自己记下已经落了什么、备份在哪，出错时打出来。
# （本脚本**不回滚**已拷的文件——那要做事务，代价大于收益；但必须告诉你现在是什么状态）
$script:DoneSteps = New-Object System.Collections.ArrayList
$script:Backups = New-Object System.Collections.ArrayList
function Register-Step([string]$text) { [void]$script:DoneSteps.Add($text) }
function Register-Backup([string]$path) { [void]$script:Backups.Add($path) }
trap {
    Write-Host ""
    Write-Host "✗ 安装未完成：$_" -ForegroundColor Red
    Write-Host "  已经落了这些（**不回滚**，看清楚了再决定要不要手工拆）：" -ForegroundColor Yellow
    if ($script:DoneSteps.Count -eq 0) { Write-Host "    （什么都还没写）" -ForegroundColor DarkGray }
    else { foreach ($s in $script:DoneSteps) { Write-Host "    - $s" -ForegroundColor DarkGray } }
    if ($script:Backups.Count -gt 0) {
        Write-Host "  备份（要还原就用它拷回去）：" -ForegroundColor Yellow
        foreach ($b in $script:Backups) { Write-Host "    - $b" -ForegroundColor DarkGray }
    }
    Write-Host "  bot 家目录：$BotDir" -ForegroundColor DarkGray
    Write-Host "  docs 目录： $DocsDir" -ForegroundColor DarkGray
    exit 1
}

Write-Host "== 1/5 事实源与浏览图 -> $DocsDir" -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $DocsDir | Out-Null
Register-Step "docs 五份 -> $DocsDir"
# 注意：刻意不拷 docs\README.md —— 它是仓库里的目录索引，拷过去就成了一份没人校验、会静默过期的副本（v1.11.0 的决定）
foreach ($f in @("orca-map.md","orca-map.html","orca-panorama.html","orca-workflow.html","QUIZ.md")) {
    Copy-Item (Join-Path $Repo "docs\$f") $DocsDir -Force
    $contentRewriteCount++
    Write-Host "   $f"
}
# reviews 作为过程记录一起带上（可选，缺失不影响使用）
if (Test-Path (Join-Path $Repo "docs\reviews")) {
    Copy-Item (Join-Path $Repo "docs\reviews") $DocsDir -Recurse -Force
    $contentRewriteCount += @(Get-ChildItem (Join-Path $Repo "docs\reviews") -File -Recurse).Count
    Write-Host "   reviews\"
    # reviews/ 自己没有「不作依据」声明就会过期：里面的瞬时数字与旧结论都是当时的，不是现在的
    Write-Host "     （历史评审记录，不是判据；可能含过期数字与已被推翻的结论，事实一律看 orca-map.md）" -ForegroundColor DarkGray
}

Write-Host "== 2/5 技能 -> $BotDir\skills" -ForegroundColor Cyan
foreach ($s in @("orca-map","dispatch-worker")) {
    $dst = Join-Path $BotDir "skills\$s"
    New-Item -ItemType Directory -Force -Path $dst | Out-Null
    Copy-Item (Join-Path $Repo "skills\$s\SKILL.md") $dst -Force
    $contentRewriteCount++
    Write-Host "   skills\$s\SKILL.md"
}
Register-Step "两个技能 -> $BotDir\skills"

Write-Host "== 3/5 自测判据 -> $BotDir\memory" -ForegroundColor Cyan
$mem = Join-Path $BotDir "memory"
New-Item -ItemType Directory -Force -Path $mem | Out-Null
if ($SkipSelfTestKey) {
    # 答案册可被 bot 自己读走——自测就先别放进去，答完再放（README「自测」一节有具体做法）
    Write-Host "   跳过（-SkipSelfTestKey）：不装答案册（它会为了答对去读）。仓库里仍有 templates\self-test-key.md，挡不住它看仓库，只降低概率" -ForegroundColor Yellow
} else {
    Copy-Item (Join-Path $Repo "templates\self-test-key.md") $mem -Force
    $contentRewriteCount++
    Write-Host "   memory\self-test-key.md"
    Register-Step "答案册 -> $mem\self-test-key.md"
    Write-Host "     （答题前别让它读这个文件：它会为了答对而去读。自测时用 -SkipSelfTestKey 或先把它挑走）" -ForegroundColor DarkGray
}

Write-Host "== 4/5 判分标准总口径 -> $BotDir\standards" -ForegroundColor Cyan
# skills/dispatch-worker 里写着「总口径见 standards/grading.md」——不装它，技能里那句就是死链
$std = Join-Path $BotDir "standards"
New-Item -ItemType Directory -Force -Path $std | Out-Null
Copy-Item (Join-Path $Repo "standards\grading.md") $std -Force
$contentRewriteCount++
Write-Host "   standards\grading.md"
Register-Step "判分标准 -> $std\grading.md"

Write-Host "== 5/5 让技能真的进会话（按 bot 的 agent 分派）" -ForegroundColor Cyan

# ── 这张表回答两件事：①这个 agent 从哪个目录读技能 ②放进去之后还差什么才会被读到 ─────────────
# 依据只有两处，都能当场复核（Orca 1.4.282 本机安装目录）：
#   A. provider registry：
#      <Orca>\resources\app.asar.unpacked\out\main\chunks\skill-install-providers-*.js
#      每条是 {id, displayName, globalSegments, workspaceSegments, homeEnv?}。
#      globalSegments = 用户级目录；workspaceSegments = 项目级目录；null = 该 agent 在 Orca 里没有那一级目录。
#   B. 技能扫描根：
#      同目录 skill-native-discovery-*.js 里的 home-codex / home-agents / home-opencode / home-pi / home-omp /
#      home-qoder / home-prime-agent / home-muse / home-copilot / home-gemini / home-antigravity-cli，以及
#      仓库级 .codex/.cursor/.github/.qoder/.opencode/.prime/agent 这几条。
#      ⚠ B 只证明「Orca 会去这里扫」，**不证明「那个 agent 会读这里」**——后者要装了它才测得出来。
#
# 证据等级（脚本每次都打印它）。三类依据，可信度递减：
#   实测 = 在该 agent 自己的 CLI 上跑「能列出技能清单」的原生命令，名单里看到探针技能。
#          判据只用原生命令，不靠问模型（问模型会拒答或答错，这条路已证伪）。
#          已实测：pi / claude / codex / opencode / copilot / cline / gemini
#   未核 = 只有以下两类之一，没跑过「列出清单」：
#          ㈡ agent 自身源码：它自己的 bundle / 二进制里出现 <目录>/skills 字面量
#             （只证明「它会读这里」，不证明「放进去真读到了」）
#          ㈢ Orca 依据：registry 的 globalSegments/workspaceSegments，或扫描根的 home-* 项
#   无   = A 说两级目录都是 null、B 里也没有它、agent 自身源码里也没有 → 本包不替它建链接
#          （建了没人读，那叫假装支持）
#
# 这张表与 README「支持矩阵」是同一张表，改一处要同时改另一处（脚本读不了 README）。
function New-AgentPlan {
    param([string[]]$Ws, [string[]]$Gl, [string]$Gate, [string]$Evidence, [string]$Note)
    @{ Ws = @($Ws); Gl = @($Gl); Gate = $Gate; Evidence = $Evidence; Note = $Note }
}

$Plans = [ordered]@{}
# —— 组 A：实测（在该 agent 自己的 CLI 上列出过探针技能）————————————————————————
$Plans['pi']         = New-AgentPlan -Ws @('.agents/skills')     -Gl @()                          -Gate 'pi-trust'  -Evidence '实测' -Note '实测：pi -p 能列出 .agents/skills 里的探针；有信任门，登记在 ~/.pi/agent/trust.json'
$Plans['claude']     = New-AgentPlan -Ws @('.claude/skills')     -Gl @()                          -Gate 'none'      -Evidence '实测' -Note '实测：会话记录里可见 - orca-map:；非交互 -p 也注入项目级 .claude/skills，无门'
$Plans['codex']      = New-AgentPlan -Ws @('.codex/skills')      -Gl @('.codex/skills')           -Gate 'none'      -Evidence '实测' -Note '实测：codex debug prompt-input 同时列出 .agents/skills 与 .codex/skills 两处探针；无门'
$Plans['opencode']   = New-AgentPlan -Ws @('.opencode/skills')   -Gl @('.config/opencode/skills') -Gate 'none'      -Evidence '实测' -Note '实测：opencode debug skill 列出 .opencode/skills、.agents/skills、.claude/skills 三处探针；无门'
$Plans['copilot']    = New-AgentPlan -Ws @('.github/skills')     -Gl @('.copilot/skills')         -Gate 'none'      -Evidence '实测' -Note '实测：copilot skill list 的 Project skills 列出 .github/skills、.agents/skills、.claude/skills；无门'
$Plans['cline']      = New-AgentPlan -Ws @('.agents/skills')     -Gl @()                          -Gate 'none'      -Evidence '实测' -Note '实测：cline skill list；cline.exe 自身也含 /.agents/skills 与 /.claude/skills 字面量，无门'
# —— 组 B：有目录依据，未实测 ————————————————————————————————————————————————
$Plans['cursor']     = New-AgentPlan -Ws @('.cursor/skills')     -Gl @('.cursor/skills')          -Gate 'unknown'   -Evidence '未核' -Note 'Cursor IDE 二进制含 .cursor/skills、.agents/skills、.claude/skills；cursor-agent 无 Windows 版（官方安装脚本只认 linux/darwin）'
$Plans['droid']      = New-AgentPlan -Ws @('.factory/skills')    -Gl @('.factory/skills')         -Gate 'unknown'   -Evidence '未核' -Note 'droid 1.23.0 有 --disable-builtin-skills，二进制含 .factory/skills 与 .claude/skills；无 list 子命令，droid doctor 报 Not logged in'
$Plans['continue']   = New-AgentPlan -Ws @('.continue/skills')   -Gl @('.continue/skills')        -Gate 'unknown'   -Evidence '未核' -Note '@continuedev/cli 的 bin 叫 cn（不叫 continue）；cn 无 skill 子命令；bundle 含 .continue/skills 与 .claude/skills'
$Plans['trae']       = New-AgentPlan -Ws @('.trae/skills')       -Gl @('.trae-cn/skills')         -Gate 'unknown'   -Evidence '未核' -Note 'Trae IDE 已装，bundle 有 ExtHostChatSkills，但未找到 .trae/skills 路径；用户级 .trae-cn 未核；两级不同名'
$Plans['grok']       = New-AgentPlan -Ws @('.grok/skills')       -Gl @('.grok/skills')            -Gate 'unknown'   -Evidence '未核' -Note '本机未安装 grok CLI，无命令可验；registry 有 homeEnv = GROK_HOME'
$Plans['aug']        = New-AgentPlan -Ws @('.augment/skills')    -Gl @('.augment/skills')         -Gate 'unknown'   -Evidence '未核' -Note 'auggie 1.2.3 每个命令都停在授权（No API key found）；--help 有 --skill/--no-skills；bundle 含 .augment/skills 与 .agents/skills'
$Plans['muse']       = New-AgentPlan -Ws @()                     -Gl @('.config/muse/skills')     -Gate 'unknown'   -Evidence '未核' -Note '本机未安装，无 CLI 可验；目录来自 Orca 扫描根 B'
$Plans['zcode']      = New-AgentPlan -Ws @()                     -Gl @('.zcode/skills')           -Gate 'unknown'   -Evidence '未核' -Note '本机未安装，无 CLI 可验；registry 只有用户级'
$Plans['codebuddy']  = New-AgentPlan -Ws @('.codebuddy/skills')  -Gl @('.codebuddy/skills')       -Gate 'unknown'   -Evidence '未核' -Note 'codebuddy 2.187.0 每个命令都停在授权（Authentication required）；bundle 含 .codebuddy/skills、.claude/skills、.agents/skills'
$Plans['kiro']       = New-AgentPlan -Ws @('.kiro/skills')       -Gl @('.kiro/skills')            -Gate 'unknown'   -Evidence '未核' -Note 'Kiro IDE 1.4.154 只有 GUI 启动器（kiro.exe [options] [paths]），无 headless 子命令；app 含 .kiro/skills、.agents/skills、.claude/skills'
$Plans['antigravity']= New-AgentPlan -Ws @()                     -Gl @('.gemini/config/skills')   -Gate 'unknown'   -Evidence '未核' -Note 'Antigravity IDE 已装；app 同时含 .gemini/config/skills、.gemini/skills、.agents/skills、.claude/skills，registry 只登记了 .gemini/config/skills'
$Plans['openclaude'] = New-AgentPlan -Ws @('.openclaude/skills') -Gl @('.openclaude/skills')      -Gate 'unknown'   -Evidence '未核' -Note '本机未安装，无 CLI 可验；registry 有 homeEnv = OPENCLAUDE_CONFIG_DIR'
$Plans['omp']        = New-AgentPlan -Ws @()                     -Gl @('.omp/agent/skills')       -Gate 'unknown'   -Evidence '未核' -Note '本机未安装，无 CLI 可验；目录来自 Orca 扫描根 B'
$Plans['prime-agent']= New-AgentPlan -Ws @('.prime/agent/skills')-Gl @('.prime/agent/skills')    -Gate 'unknown'   -Evidence '未核' -Note '本机未安装，无 CLI 可验；目录来自 Orca 扫描根 B'
$Plans['qoder']      = New-AgentPlan -Ws @('.qoder/skills')      -Gl @('.qoder/skills')           -Gate 'unknown'   -Evidence '未核' -Note 'Qoder IDE 1.31.1 只有 GUI 启动器；app 含 .qoder/skills、.agents/skills、.claude/skills'
$Plans['amp']        = New-AgentPlan -Ws @()                     -Gl @()                          -Gate 'unknown'   -Evidence '未核' -Note 'amp skill list 存在，但直接进 device 登录流程，卡在授权；open skills 标准把 .agents/skills 映射给 Amp'
# —— 组 C：无目录依据（A 两级 null、B 里没有、agent 自身源码也没有）→ 不建链接 ——————————
foreach ($id in @('autohand','goose','crush','command-code','mistral-vibe','qwen-code','rovo','openclaw',
                  'devin','kilo','kimi','opencode2','mimo-code','qoder-cn','codebuff',
                  'freebuff','ante','jcode','dsh')) {
    $Plans[$id] = New-AgentPlan -Ws @() -Gl @() -Gate 'unknown' -Evidence '无' -Note 'Orca registry、扫描根、agent 自身源码里都没有它的技能目录'
}

# 用户级目录会被这几个 agent 的环境变量改写（registry 的 homeEnv 字段）
$HomeEnv = @{
    'claude'     = 'CLAUDE_CONFIG_DIR'
    'grok'       = 'GROK_HOME'
    'kiro'       = 'KIRO_HOME'
    'openclaude' = 'OPENCLAUDE_CONFIG_DIR'
}

$AgentName = ""
$BotJson = Join-Path $BotDir "bot.json"
if (Test-Path $BotJson) {
    try { $AgentName = [string](Get-Content $BotJson -Raw | ConvertFrom-Json).agent } catch { }
}
$AgentGuessed = $false
if (-not $AgentName) { $AgentName = "pi"; $AgentGuessed = $true }

if ($AgentGuessed) {
    Write-Host "   agent = pi（bot.json 里没写 agent，本脚本按 pi 处理：pi 是本包实测过加载路径的 agent 之一）" -ForegroundColor Yellow
    Write-Host "           不是 pi 就把 bot.json 的 agent 补上再跑一次，别按 pi 的结论验收。" -ForegroundColor DarkGray
} else {
    Write-Host "   agent = $AgentName（来源：$BotJson）"
}

$Plan = $Plans[$AgentName]
if (-not $Plan) {
    Write-Host "   $AgentName 不在 Orca 的 provider registry 里（可能是新版本加的、或名字写错了）。" -ForegroundColor Yellow
    $Plan = New-AgentPlan -Ws @() -Gl @() -Gate 'unknown' -Evidence '无' -Note '不在 Orca 的 provider registry 里'
}

# 该 agent 的用户级家目录（有 homeEnv 就听它的）
$ProviderHome = $HOME
if ($HomeEnv.ContainsKey($AgentName)) {
    $envVar = $HomeEnv[$AgentName]
    $envVal = [Environment]::GetEnvironmentVariable($envVar)
    if ($envVal) {
        $ProviderHome = $envVal
        Write-Host "   用户级目录跟着环境变量走：$envVar = $envVal" -ForegroundColor DarkGray
    }
}

# 决定这次要往哪些目录建链接
$Targets = New-Object System.Collections.ArrayList
foreach ($rel in $Plan.Ws) {
    [void]$Targets.Add(@{ Rel = $rel; Root = $BotDir; Kind = '项目级' })
}
if ($Plan.Ws.Count -eq 0 -and $Plan.Gl.Count -gt 0) {
    if ($GlobalSkills) {
        foreach ($rel in $Plan.Gl) {
            [void]$Targets.Add(@{ Rel = $rel; Root = $ProviderHome; Kind = '用户级' })
        }
    } else {
        Write-Host "   $AgentName 在 Orca 里只有用户级技能目录（没有项目级）：$($Plan.Gl -join '、')" -ForegroundColor Yellow
        Write-Host "   本脚本默认不写用户级目录 —— 那会影响本机所有项目的同名 agent。要写就加 -GlobalSkills 再跑一次：" -ForegroundColor DarkGray
        Write-Host "     .\scripts\install.ps1 -BotName $BotName -GlobalSkills" -ForegroundColor DarkGray
    }
}

# 逐个目录 × 逐个技能：缺链接就建 junction，建不了就复制并提示（复制不会随源头更新）
$nKept = 0; $nLinked = 0; $nCopied = 0; $nFailed = 0
foreach ($t in $Targets) {
    $base = Join-Path $t.Root ($t.Rel -replace '/', '\')
    foreach ($skill in @("orca-map", "dispatch-worker")) {
        $link = Join-Path $base $skill
        $target = Join-Path $BotDir "skills\$skill"
        if (Test-Path $link) {
            Write-Host "   已有链接（链接未改）：$($t.Rel)\$skill" -ForegroundColor DarkGray
            $nKept++
            continue
        }
        New-Item -ItemType Directory -Force -Path (Split-Path $link) | Out-Null
        try {
            New-Item -ItemType Junction -Path $link -Target $target -ErrorAction Stop | Out-Null
            Write-Host "   建链接：[$($t.Kind)] $($t.Rel)\$skill -> skills\$skill" -ForegroundColor Green
            $nLinked++
        } catch {
            New-Item -ItemType Directory -Force -Path $link | Out-Null
            Copy-Item (Join-Path $target "SKILL.md") $link -Force
            Write-Host "   建副本（建不了链接，不会随源头更新）：$($t.Rel)\$skill" -ForegroundColor Yellow
            $nCopied++
        }
    }
}

# ── 门槛：放进去 ≠ 会被读到。本包能登记的只有 pi 一道 ————————————————————————
# 另有一类门本包登记不了：gemini 的项目级技能要「工作区信任 + 每个技能按内容 hash 确认」
# （~/.gemini/trustedfolders.json 与 ~/.gemini/acknowledgments/agents.json）。
# gemini 不在 Orca 的 skill-install registry 里，本脚本不负责它；写在这里是为了别把「有门」说成「没门」。
$TrustPath = Join-Path $HOME ".pi\agent\trust.json"
$GateResult = ""
if ($Plan.Ws.Count -eq 0 -and $Plan.Gl.Count -eq 0) {
    # 连目录都没有，就谈不上门槛：别用「未核」把「不支持」说成「可能支持」
    Write-Host "   门槛：不适用 —— 没有技能目录可放，也就没有门槛可过。" -ForegroundColor Yellow
    $GateResult = "不适用（没有技能目录，不假装支持）"
} elseif ($Plan.Gate -eq 'pi-trust') {
    # pi 把 <bot 家目录>\.agents\skills 当「需要项目信任」的资源：cwd 不在 trust.json 里、
    # 会话又没有 UI 可问，就直接判不信任 —— 技能在盘上，但进不了会话（静默、无报错）。
    if ($SkipPiTrust) {
        Write-Host "   pi 信任登记：跳过（-SkipPiTrust）：技能只会躺在盘上，不会进会话。" -ForegroundColor Yellow
        Write-Host "   要用时自己在 $TrustPath 里加 `"$BotDir`": true，或起会话时带 pi -a" -ForegroundColor DarkGray
        $GateResult = "跳过（-SkipPiTrust）：技能进不了会话"
    } elseif (-not (Test-Path (Join-Path $HOME ".pi"))) {
        Write-Host "   本机没有 $HOME\.pi（没装 pi），跳过。装好 pi 后再跑一次本脚本即可。" -ForegroundColor Yellow
        $GateResult = "跳过（本机没装 pi）"
    } else {
        $entries = [ordered]@{}
        if (Test-Path $TrustPath) {
            $raw = Get-Content $TrustPath -Raw
            if ($raw -and $raw.Trim()) {
                try { $existing = $raw | ConvertFrom-Json }
                catch { throw "$TrustPath 不是合法 JSON，先修好它再装（脚本不替你猜）" }
                foreach ($p in $existing.PSObject.Properties) { $entries[$p.Name] = $p.Value }
            }
        } else {
            New-Item -ItemType Directory -Force -Path (Split-Path $TrustPath) | Out-Null
        }

        # 只在真会改动 trust.json 时才备份（之前每次安装都写一份内容相同的 .bak，堆垃圾）
        if ($entries.Contains($BotDir) -and $entries[$BotDir] -eq $true) {
            Write-Host "   pi 信任：已有 $BotDir = true（未改，不备份、不重写）"
            $GateResult = "trust.json 里已有这条（未改，实测过的加载路径）"
        } else {
            $added = -not $entries.Contains($BotDir)
            $entries[$BotDir] = $true
            if (Test-Path $TrustPath) {
                $bak = "$TrustPath.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
                Copy-Item $TrustPath $bak -Force
                Register-Backup $bak
                Write-Host "   备份：$bak"
            }
            if ($added) { Write-Host "   pi 信任：新增 $BotDir = true" }
            else { Write-Host "   pi 信任：把 $BotDir 的值改成 true（原为 $($entries[$BotDir])）" }

            # Windows PowerShell 5.1 的 Set-Content -Encoding UTF8 会写 BOM，pi 读这份 JSON 会整份解析失败；
            # 必须用 .NET 显式写无 BOM 的 UTF-8。ConvertTo-Json 输出 CRLF，统一成 LF，跟 pi 自己写的一致。
            $json = (($entries | ConvertTo-Json -Depth 3) -replace "`r`n", "`n") + "`n"
            $utf8 = New-Object System.Text.UTF8Encoding($false)
            [System.IO.File]::WriteAllText($TrustPath, $json, $utf8)

            $back = (Get-Content $TrustPath -Raw) | ConvertFrom-Json
            if ($back.PSObject.Properties.Name -notcontains $BotDir) {
                throw "登记后回读不到 $BotDir，trust.json 可能没写成：$TrustPath"
            }
            Write-Host "   pi 信任：已写入并回读（$($back.PSObject.Properties.Name.Count) 条）" -ForegroundColor Green
            $GateResult = "已写进 trust.json（实测：不写就静默不加载）"
        }
    }
} elseif ($Plan.Gate -eq 'none') {
    # 这几个 agent 都实测过「无门」：Claude Code 看会话记录、codex 用 codex debug prompt-input、
    # opencode 用 opencode debug skill、copilot 用 copilot skill list、cline 用 cline skill list。
    Write-Host "   门槛：不用登记。$AgentName 实测过没有 pi 那道项目信任门（判据命令见 README 支持矩阵）。" -ForegroundColor Green
    $GateResult = "无需登记（实测）"
} else {
    Write-Host "   门槛：未核。本包不知道 $AgentName 有没有 pi 那种「项目信任」门。" -ForegroundColor Yellow
    Write-Host "   所以「盘上有链接」不等于「会话里看得见」：若新会话列不出技能，先按 README「没装好怎么查」逐步排查，" -ForegroundColor DarkGray
    Write-Host "   别急着断定装坏了 —— 也可能是门槛没登记，而本包还没有它的登记方法。" -ForegroundColor DarkGray
    $GateResult = "未核（不知道有没有同类信任门，本包没有它的登记方法）"
}

# ── 小结：这个 bot 到底做了什么、哪些有依据、哪些没有 ────────────────────────
Write-Host "   ── 这次对你这个 bot 做了什么 ──────────────────────────" -ForegroundColor Cyan
Write-Host "   agent       $AgentName$(if ($AgentGuessed) { '（猜的：bot.json 没写）' } else { '' })"
if ($Targets.Count -gt 0) {
    $dirText = ($Targets | ForEach-Object { "$($_.Rel)[$($_.Kind)]" }) -join '、'
    Write-Host "   技能目录    $dirText"
    Write-Host "   链接        $nLinked 条新建 / $nKept 条已存在 / $nCopied 条复制 / $nFailed 条失败"
} else {
    Write-Host "   技能目录    无（本包不建链接）" -ForegroundColor Yellow
}
Write-Host "   门槛        $GateResult"

if ($Plan.Evidence -eq '实测') {
    Write-Host "   证据等级    实测 —— $AgentName：$($Plan.Note)" -ForegroundColor Green
    Write-Host "               验证：新开会话让它「列出你能看到的全部 skill 名字」，名单里必须有 orca-map 与 dispatch-worker" -ForegroundColor DarkGray
} elseif ($Plan.Evidence -eq '未核') {
    Write-Host "   证据等级    未核 —— 技能目录来自 Orca 源码（registry / 扫描根），本包没在装了 $AgentName 的机器上跑过。" -ForegroundColor Yellow
    Write-Host "               依据细节：$($Plan.Note)" -ForegroundColor DarkGray
    Write-Host "               所以「目录建好了」只保证盘上有链接，不保证它会读。要确认只有一条路：装上 $AgentName，新开会话列技能名单。" -ForegroundColor DarkGray
} else {
    Write-Host "   证据等级    无 —— Orca registry 的 globalSegments 与 workspaceSegments 都是 null，扫描根里也没有它。" -ForegroundColor Yellow
    Write-Host "               本包不为它建链接：建了没人读，那叫假装支持。" -ForegroundColor DarkGray
    Write-Host "               只能用文本兜底：让 SOUL.md 里那句指针（见下面第 1 件）替你把 bot 引到 md 上。" -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "装好了。剩下三件脚本不替你做：" -ForegroundColor Yellow
Write-Host "   内容已覆盖重写（$contentRewriteCount 份；不含未执行的可选项）" -ForegroundColor DarkGray
Write-Host "  1) 在 $BotDir\SOUL.md 的「派活与交付」小节加一句："
Write-Host "     结构与口径见 $DocsDir\orca-map.md（唯一事实来源）。派活清单见 skills/dispatch-worker。内容不确定时读 md，不要凭记忆。" -ForegroundColor DarkGray
Write-Host "     （技能进不了会话的 agent 靠这一句：它读不到技能，但读得到 SOUL.md）" -ForegroundColor DarkGray
Write-Host "  2) 跑一遍自测：$DocsDir\QUIZ.md 共 24 题，判据在 $mem\self-test-key.md（先答题再看）"
Write-Host "  3) 确认技能真进了会话（第 5 步只负责「放对地方 + 登记门槛」，生效要新开会话）：见 README「装好了吗」第二步"
