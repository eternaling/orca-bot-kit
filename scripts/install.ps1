# 把 orca-bot-kit 装进一个 Orca bot
# 用法：
#   .\scripts\install.ps1 -BotName "my-bot"
#   .\scripts\install.ps1 -BotName "local-bot" -DocsDir "D:\mydocs\orca-map"
#   .\scripts\install.ps1 -BotName "my-bot" -SkipPiTrust    # 不替你在 pi 的 trust.json 里登记
#   .\scripts\install.ps1 -BotName "my-bot" -GlobalSkills   # 该 agent 没有项目级技能目录时，改它的用户级目录
# 不传 -BotName 时会列出可选的 bot 目录。
#
# 按 bot.json 里的 agent 分派：技能落到「有依据的候选目录」；本包能登记的门只有 pi 一道，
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
    [string]$Repo
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
. (Join-Path $PSScriptRoot 'install-files.ps1')
# Windows PowerShell 5.1 用 -File 启动时，绑定参数默认值期间 $PSScriptRoot 可能仍为空。
if (-not $Repo) { $Repo = Split-Path -Parent $PSScriptRoot }
$Repo = (Resolve-Path -LiteralPath $Repo).ProviderPath
# -Check 只执行调用包的代码。版本号相同也可能对应不同清单或目标策略。
if ($Check) {
    foreach ($name in 'install.ps1','install-files.ps1','update.ps1') {
        $other = Join-Path $Repo "scripts\$name"
        Assert-KitPath $other
        $local = Join-Path $PSScriptRoot $name
        if (-not [IO.File]::Exists($other) -or
            (Get-FileHash -LiteralPath $other -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $local -Algorithm SHA256).Hash) {
            throw "跨包核验脚本不一致：$name，请从可信目标包运行 update.ps1 -Check"
        }
    }
}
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

# providers:begin 由 scripts/providers.py --write 生成
$Plans = @{}
$Plans['codex'] = @{ Ws=@('.codex/skills'); Gl=@(); Gate='none'; Evidence='实测'; Note='codex debug prompt-input' }
$Plans['claude'] = @{ Ws=@('.claude/skills'); Gl=@(); Gate='none'; Evidence='实测'; Note='会话记录 - orca-map:' }
$Plans['cursor'] = @{ Ws=@('.cursor/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='项目扫描根' }
$Plans['gemini'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='历史用户级探针不授权写入共享目录，项目加载有门槛' }
$Plans['droid'] = @{ Ws=@('.factory/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='项目扫描根' }
$Plans['continue'] = @{ Ws=@('.continue/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='registry' }
$Plans['trae'] = @{ Ws=@('.trae/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='registry' }
$Plans['grok'] = @{ Ws=@('.grok/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='registry' }
$Plans['aug'] = @{ Ws=@('.augment/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='registry' }
$Plans['muse'] = @{ Ws=@(); Gl=@('.config/muse/skills'); Gate='unknown'; Evidence='未核'; Note='home-muse，仅默认配置根' }
$Plans['zcode'] = @{ Ws=@(); Gl=@('.zcode/skills'); Gate='unknown'; Evidence='未核'; Note='registry' }
$Plans['codebuddy'] = @{ Ws=@('.codebuddy/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='registry，CODEBUDDY_CONFIG_DIR 仅影响 Orca 用户级目标，本包只用项目入口' }
$Plans['kiro'] = @{ Ws=@('.kiro/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='registry' }
$Plans['antigravity'] = @{ Ws=@(); Gl=@('.gemini/config/skills'); Gate='unknown'; Evidence='未核'; Note='registry' }
$Plans['openclaude'] = @{ Ws=@('.openclaude/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='registry' }
$Plans['autohand'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['goose'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['crush'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['command-code'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['mistral-vibe'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['qwen-code'] = @{ Ws=@('.qwen/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='项目扫描根' }
$Plans['rovo'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['openclaw'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['devin'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['opencode'] = @{ Ws=@('.opencode/skills'); Gl=@(); Gate='none'; Evidence='实测'; Note='opencode debug skill' }
$Plans['pi'] = @{ Ws=@('.agents/skills'); Gl=@(); Gate='pi-trust'; Evidence='实测'; Note='pi -p，需项目信任' }
$Plans['amp'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='amp skill list 需登录，无核定目录' }
$Plans['kilo'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['cline'] = @{ Ws=@('.agents/skills'); Gl=@(); Gate='none'; Evidence='实测'; Note='cline skill list' }
$Plans['kimi'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['copilot'] = @{ Ws=@('.github/skills'); Gl=@(); Gate='none'; Evidence='实测'; Note='copilot skill list' }
$Plans['opencode2'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['mimo-code'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['minimax-code'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['omp'] = @{ Ws=@('.omp/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='项目扫描根' }
$Plans['prime-agent'] = @{ Ws=@('.prime/agent/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='项目扫描根' }
$Plans['qoder'] = @{ Ws=@('.qoder/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='项目扫描根' }
$Plans['qoder-cn'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['codebuff'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['freebuff'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['ante'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['jcode'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
$Plans['dsh'] = @{ Ws=@('.dsh/skills'); Gl=@(); Gate='unknown'; Evidence='未核'; Note='项目扫描根' }
$Plans['reasonix'] = @{ Ws=@(); Gl=@(); Gate='unknown'; Evidence='无'; Note='无已核定目标' }
# providers:end

$BotJson = Join-Path $BotDir 'bot.json'
$AgentName = (Read-KitConfig $BotJson).agent
if ($AgentName -isnot [string] -or -not $Plans.Contains($AgentName)) {
    throw "缺少或无法识别 agent，先检查 $BotJson"
}
$Plan = $Plans[$AgentName]

# 对自定义配置根不做目录推断，也不回落到默认路径。
if ($AgentName -eq 'muse' -and $env:XDG_CONFIG_HOME -and ($GlobalSkills -or $Check -or $ExpectedVersion)) {
    throw 'Muse 设置了 XDG_CONFIG_HOME，用户级入口需人工核定'
}

# 决定这次要往哪些目录建链接
$Targets = New-Object System.Collections.ArrayList
foreach ($rel in $Plan.Ws) {
    [void]$Targets.Add(@{ Rel = $rel; Root = $BotDir; Kind = '项目级' })
}
if ($Plan.Ws.Count -eq 0 -and $Plan.Gl.Count -gt 0) {
    if ($GlobalSkills -or $Check -or $ExpectedVersion) {
        foreach ($rel in $Plan.Gl) {
            [void]$Targets.Add(@{ Rel = $rel; Root = $HOME; Kind = '用户级' })
        }
    } else {
        Write-Host "   $AgentName 本包只核定了用户级候选目录：$($Plan.Gl -join '、')" -ForegroundColor Yellow
        Write-Host "   本脚本默认不写用户级目录 —— 那会影响本机所有项目的同名 agent。要写就加 -GlobalSkills 再跑一次：" -ForegroundColor DarkGray
        Write-Host "     .\scripts\install.ps1 -BotName $BotName -GlobalSkills" -ForegroundColor DarkGray
    }
}

# 所有读取、配置和目标校验都在第一笔写入之前完成。
$Files = [Collections.Generic.List[hashtable]]::new()
$Entries = [Collections.Generic.List[hashtable]]::new()
$mem = Join-Path $BotDir 'memory'
Write-Host "== 1/5 预检文档 -> $DocsDir" -ForegroundColor Cyan
foreach ($name in 'orca-map.md','orca-map.html','orca-panorama.html','orca-workflow.html','QUIZ.md','read-map.py') {
    Add-KitFile (Join-Path $Repo "docs\$name") (Join-Path $DocsDir $name)
}
if (-not $Check) { Add-KitReviews (Join-Path $Repo 'docs\reviews') (Join-Path $DocsDir 'reviews') }
Write-Host "== 2/5 预检技能 -> $BotDir\skills" -ForegroundColor Cyan
# 自定义目录只改安装文本。源文件、junction 之外的独立副本与核验共用同一份预期文本。
$SkillTexts = @{}
$skillNames = 'orca-map','dispatch-worker'
foreach ($skill in $skillNames) {
    $src = Join-Path $Repo "skills\$skill\SKILL.md"
    Add-KitFile $src (Join-Path $BotDir "skills\$skill\SKILL.md")
    if ($DocsDir -ne (Join-Path $HOME '.orca\docs\orca-map')) {
        $text = Read-KitText $src
        $anchor = '~/.orca/docs/orca-map/orca-map.md'
        if (-not $text.Contains(('`' + $anchor + '`'))) { throw "技能缺少自定义地图路径锚点：$src" }
        $path = Join-Path $DocsDir 'orca-map.md'
        # 路径含反引号时选用更长的 Markdown 代码分隔符。
        $fence = '`'
        while ($path.Contains($fence)) { $fence += '`' }
        $SkillTexts[$src] = $text.Replace(('`' + $anchor + '`'), ($fence + $path + $fence))
    }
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
        $project = $t.Kind -eq '项目级'
        $kind = Get-KitEntry $path $expected -Project:$project
        if ($kind -in 'link','root-link') { Write-Host "   已有链接（链接未改）：$path" -ForegroundColor DarkGray }
        # 用户级目录须显式授权才能写。已有正确的 junction 会跟随本 bot 的文件更新。
        if ($t.Kind -eq '用户级' -and -not $GlobalSkills -and -not $Check) {
            if ($kind -eq 'missing' -or ($kind -eq 'copy' -and -not (Test-KitText $src (Join-Path $path 'SKILL.md')))) {
                throw "用户级入口缺失或过期，请确认影响范围后用 -GlobalSkills 更新：$path"
            }
        }
        $Entries.Add(@{ Path = $path; Expected = $expected; Source = $src; Kind = $kind; Project = $project })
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
        $saved = Read-KitTrust $TrustPath $BotDir
        if (-not $saved.Registered) {
            $Files.Add(@{ Target = $TrustPath; Text = $saved.Text })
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
    Write-Host "   证据等级    未核 —— 技能目录来自 Orca 源码（registry / 扫描根），尚未确认 $AgentName 会加载。" -ForegroundColor Yellow
    Write-Host "               依据细节：$($Plan.Note)" -ForegroundColor DarkGray
    Write-Host "               所以「目录建好了」只保证盘上有链接，不保证它会读。要确认只有一条路：装上 $AgentName，新开会话列技能名单。" -ForegroundColor DarkGray
} else {
    Write-Host "   证据等级    无 —— $($Plan.Note)" -ForegroundColor Yellow
    Write-Host "               本包不为它建链接，未判定其是否支持技能。" -ForegroundColor DarkGray
    Write-Host "               只能用文本兜底：让 SOUL.md 里那句指针（见下面第 1 件）替你把 bot 引到 md 上。" -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "   实际写入内容 $contentRewriteCount 份（含技能副本，不含链接和信任登记）" -ForegroundColor DarkGray
Write-Host "内容已安装。剩下三件脚本不替你做：" -ForegroundColor Yellow
Write-Host "  1) 在 $BotDir\SOUL.md 的「派活与交付」小节加一句："
Write-Host "     结构与口径见 $DocsDir\orca-map.md（唯一事实来源）。按 skills/orca-map 或 skills/dispatch-worker 的场景读取，依据不足读完整 md。" -ForegroundColor DarkGray
Write-Host "     （技能进不了会话的 agent 靠这一句：它读不到技能，但读得到 SOUL.md）" -ForegroundColor DarkGray
Write-Host "  2) 跑一遍自测：$DocsDir\QUIZ.md 共 24 题，判据在 $mem\self-test-key.md（先答题再看）"
Write-Host "  3) 确认技能真进了会话（脚本只负责「放对地方 + 登记门槛」，生效要新开会话）：见 README「装好了吗」第二步"
