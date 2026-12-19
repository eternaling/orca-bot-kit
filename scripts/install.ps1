# 把 orca-bot-kit 装进一个 Orca bot
# 用法：
#   .\scripts\install.ps1 -BotName "my-bot"
#   .\scripts\install.ps1 -BotName "local-bot" -DocsDir "D:\mydocs\orca-map"
#   .\scripts\install.ps1 -BotName "my-bot" -SkipPiTrust    # 不替你在 pi 的 trust.json 里登记
#   .\scripts\install.ps1 -BotName "my-bot" -GlobalSkills   # 该 agent 没有项目级技能目录时，改它的用户级目录
# 不传 -BotName 时会列出可选的 bot 目录。
#
# 按 bot.json 里的 agent 分派：技能落到「那个 agent 会读的目录」；本包能登记的门只有 pi 一道，
# 并且每次都打印「哪部分是实测、哪部分未核」。agent 对照表见 README 的「支持矩阵」。

[CmdletBinding()]
param(
    [string]$BotName,
    [string]$DocsDir = "$HOME\.orca\docs\orca-map",
    [switch]$SkipPiTrust,
    [switch]$GlobalSkills,
    [switch]$SkipSelfTestKey,
    [switch]$Check,
    [string]$ExpectedVersion,
    [string]$Repo = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
. (Join-Path $PSScriptRoot 'install-files.ps1')
$Repo = (Resolve-Path -LiteralPath $Repo).ProviderPath
$BotsRoot = Join-Path $HOME ".orca\bots"

if (-not $BotName) {
    Write-Host "可用的 bot 目录（在 $BotsRoot 下）：" -ForegroundColor Cyan
    Get-ChildItem -Path $BotsRoot -Directory -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.Name }
    Write-Host "`n用法： .\scripts\install.ps1 -BotName <名字>" -ForegroundColor Yellow
    exit 1
}

$BotDir = Get-KitBotDirectory $BotsRoot $BotName
if ($DocsDir -notmatch '^[a-z]:[\\/]' -or $DocsDir.Substring(2) -match '[:*?"<>|\[\]\x00-\x1f]|[. ]([\\/]|$)') {
    throw "DocsDir 须为无通配符或回退段的本机绝对路径：$DocsDir"
}
$DocsDir = [IO.Path]::GetFullPath($DocsDir).TrimEnd('\')
if ($DocsDir.Length -le 2 -or $DocsDir -eq $HOME) { throw "DocsDir 须为专用子目录" }
foreach ($root in @($Repo, $BotsRoot, (Join-Path $HOME '.pi'))) {
    if ("$DocsDir\".StartsWith("$root\", [StringComparison]::OrdinalIgnoreCase)) {
        throw "DocsDir 不得落在 $root 内"
    }
}
Assert-KitPath $DocsDir -Directory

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

$BotJson = Join-Path $BotDir 'bot.json'
$AgentName = (Read-KitConfig $BotJson).agent
if ($AgentName -isnot [string] -or -not $Plans.Contains($AgentName)) {
    throw "缺少或无法识别 agent，先检查 $BotJson"
}
$Plan = $Plans[$AgentName]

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
    if ($GlobalSkills -or $Check -or $ExpectedVersion) {
        foreach ($rel in $Plan.Gl) {
            [void]$Targets.Add(@{ Rel = $rel; Root = $ProviderHome; Kind = '用户级' })
        }
    } else {
        Write-Host "   $AgentName 在 Orca 里只有用户级技能目录（没有项目级）：$($Plan.Gl -join '、')" -ForegroundColor Yellow
        Write-Host "   本脚本默认不写用户级目录 —— 那会影响本机所有项目的同名 agent。要写就加 -GlobalSkills 再跑一次：" -ForegroundColor DarkGray
        Write-Host "     .\scripts\install.ps1 -BotName $BotName -GlobalSkills" -ForegroundColor DarkGray
    }
}

# 所有读取、配置和目标校验都在第一笔写入之前完成。
$Files = [Collections.Generic.List[hashtable]]::new()
$Entries = [Collections.Generic.List[hashtable]]::new()
$mem = Join-Path $BotDir 'memory'
Write-Host "== 1/5 预检文档 -> $DocsDir" -ForegroundColor Cyan
foreach ($name in 'orca-map.md','orca-map.html','orca-panorama.html','orca-workflow.html','QUIZ.md') {
    Add-KitFile (Join-Path $Repo "docs\$name") (Join-Path $DocsDir $name)
}
if (-not $Check) { Add-KitReviews (Join-Path $Repo 'docs\reviews') (Join-Path $DocsDir 'reviews') }
Write-Host "== 2/5 预检技能 -> $BotDir\skills" -ForegroundColor Cyan
$skillNames = 'orca-map','dispatch-worker'
foreach ($skill in $skillNames) {
    Add-KitFile (Join-Path $Repo "skills\$skill\SKILL.md") (Join-Path $BotDir "skills\$skill\SKILL.md")
}
Write-Host "== 3/5 预检自测判据 -> $mem" -ForegroundColor Cyan
if (-not $SkipSelfTestKey) {
    Add-KitFile (Join-Path $Repo 'templates\self-test-key.md') (Join-Path $mem 'self-test-key.md')
} else { Write-Host '   已跳过答案册（-SkipSelfTestKey）' }
Write-Host "== 4/5 预检判分标准 -> $BotDir\standards" -ForegroundColor Cyan
Add-KitFile (Join-Path $Repo 'standards\grading.md') (Join-Path $BotDir 'standards\grading.md')

Write-Host "== 5/5 预检 $AgentName 技能入口与信任登记" -ForegroundColor Cyan
foreach ($skill in $skillNames) {
    $src = Join-Path $Repo "skills\$skill\SKILL.md"
    $expected = Join-Path $BotDir "skills\$skill"
    $canonical = Join-Path $expected 'SKILL.md'
    foreach ($t in $Targets) {
        $path = Join-Path $t.Root "$($t.Rel)\$skill"
        $kind = Get-KitEntry $path $expected
        if ($kind -eq 'link') { Write-Host "   已有链接（链接未改）：$path" -ForegroundColor DarkGray }
        # 用户级目录须显式授权才能写。已有正确的 junction 会跟随本 bot 的文件更新。
        if ($t.Kind -eq '用户级' -and -not $GlobalSkills -and -not $Check) {
            if ($kind -eq 'missing' -or ($kind -eq 'copy' -and -not (Test-KitText $src (Join-Path $path 'SKILL.md')))) {
                throw "用户级入口缺失或过期，请确认影响范围后用 -GlobalSkills 更新：$path"
            }
        }
        $Entries.Add(@{ Path = $path; Expected = $expected; Source = $src; Kind = $kind })
        if ($kind -eq 'copy' -and -not $Check -and ($t.Kind -eq '项目级' -or $GlobalSkills)) {
            $copy = Join-Path $path 'SKILL.md'
            if ([IO.File]::Exists($copy) -and [IO.File]::ReadAllText($copy) -notmatch "(?m)^name:\s*$skill\s*$" -and
                -not (Test-KitText $canonical $copy)) { throw "未识别的同名技能：$copy" }
            Add-KitFile $src $copy
        }
    }
}

$NeedTrust = $false
$TrustPath = Join-Path $HOME '.pi\agent\trust.json'
if ($Plan.Gate -eq 'pi-trust' -and -not $SkipPiTrust) {
    Assert-KitPath $TrustPath
    if ([IO.Directory]::Exists((Join-Path $HOME '.pi'))) {
        $NeedTrust = $true
        $trust = [ordered]@{}
        if ([IO.File]::Exists($TrustPath)) {
            $config = Read-KitConfig $TrustPath
            foreach ($p in $config.PSObject.Properties) {
                if ($p.Value -isnot [bool]) { throw "信任值必须是布尔值：$TrustPath" }
                if (-not $p.Value -and [IO.Path]::GetFullPath($p.Name).TrimEnd('\') -eq $BotDir) {
                    throw "pi 已明确拒绝信任 $BotDir，保留 false 并中止安装"
                }
                $trust[$p.Name] = $p.Value
            }
        }
        if (-not $trust.Contains($BotDir)) {
            $trust[$BotDir] = $true
            $json = (($trust | ConvertTo-Json) -replace "`r`n", "`n") + "`n"
            $Files.Add(@{ Target = $TrustPath; Text = $json })
        }
    }
}

if ($Check) {
    Assert-KitInstalled
    if (-not $Entries.Count) { Write-Warning "仅核对了内容，$AgentName 无已知技能入口" }
    else { Write-Host "文件与配置的技能入口一致（$AgentName）" }
    return
}
$contentRewriteCount = Invoke-KitInstall
if ($Plan.Ws.Count -eq 0 -and $Plan.Gl.Count -eq 0) {
    $GateResult = '不适用（没有已知技能目录）'
} elseif ($Plan.Gate -eq 'pi-trust') {
    $GateResult = if ($NeedTrust) { "已核验 $TrustPath" } else { "跳过（-SkipPiTrust 或本机未装 pi）" }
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
Write-Host "   agent       $AgentName"
if ($Targets.Count -gt 0) {
    $dirText = ($Targets | ForEach-Object { "$($_.Rel)[$($_.Kind)]" }) -join '、'
    Write-Host "   技能目录    $dirText"
    foreach ($entry in $Entries) {
        Write-Host "   $($entry.Kind)  $($entry.Path)"
    }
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
Write-Host "   实际写入内容 $contentRewriteCount 份（含技能副本，不含链接和信任登记）" -ForegroundColor DarkGray
Write-Host "装好了。剩下三件脚本不替你做：" -ForegroundColor Yellow
Write-Host "  1) 在 $BotDir\SOUL.md 的「派活与交付」小节加一句："
Write-Host "     结构与口径见 $DocsDir\orca-map.md（唯一事实来源）。派活清单见 skills/dispatch-worker。内容不确定时读 md，不要凭记忆。" -ForegroundColor DarkGray
Write-Host "     （技能进不了会话的 agent 靠这一句：它读不到技能，但读得到 SOUL.md）" -ForegroundColor DarkGray
Write-Host "  2) 跑一遍自测：$DocsDir\QUIZ.md 共 24 题，判据在 $mem\self-test-key.md（先答题再看）"
Write-Host "  3) 确认技能真进了会话（脚本只负责「放对地方 + 登记门槛」，生效要新开会话）：见 README「装好了吗」第二步"
