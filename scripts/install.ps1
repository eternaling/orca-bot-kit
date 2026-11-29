# 把 orca-bot-kit 装进一个 Orca bot
# 用法：
#   .\scripts\install.ps1 -BotName "my-bot"
#   .\scripts\install.ps1 -BotName "local-bot" -DocsDir "D:\mydocs\orca-map"
#   .\scripts\install.ps1 -BotName "my-bot" -SkipPiTrust   # 不替你在 pi 的 trust.json 里登记
# 不传 -BotName 时会列出可选的 bot 目录。

param(
    [string]$BotName,
    [string]$DocsDir = "$HOME\.orca\docs\orca-map",
    [switch]$SkipPiTrust
)

$ErrorActionPreference = "Stop"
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

Write-Host "== 1/4 事实源与浏览图 -> $DocsDir" -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $DocsDir | Out-Null
# 注意：刻意不拷 docs\README.md —— 它是仓库里的目录索引，拷过去就成了一份没人校验、会静默过期的副本（v1.11.0 的决定）
foreach ($f in @("orca-map.md","orca-map.html","orca-panorama.html","orca-workflow.html","QUIZ.md")) {
    Copy-Item (Join-Path $Repo "docs\$f") $DocsDir -Force
    Write-Host "   $f"
}
# reviews 作为过程记录一起带上（可选，缺失不影响使用）
if (Test-Path (Join-Path $Repo "docs\reviews")) {
    Copy-Item (Join-Path $Repo "docs\reviews") $DocsDir -Recurse -Force
    Write-Host "   reviews\"
    # reviews/ 自己没有「不作依据」声明就会过期：里面的瞬时数字与旧结论都是当时的，不是现在的
    Write-Host "     （历史评审记录，不是判据；可能含过期数字与已被推翻的结论，事实一律看 orca-map.md）" -ForegroundColor DarkGray
}

Write-Host "== 2/4 技能 -> $BotDir\skills" -ForegroundColor Cyan
foreach ($s in @("orca-map","dispatch-worker")) {
    $dst = Join-Path $BotDir "skills\$s"
    New-Item -ItemType Directory -Force -Path $dst | Out-Null
    Copy-Item (Join-Path $Repo "skills\$s\SKILL.md") $dst -Force
    Write-Host "   skills\$s\SKILL.md"
}

Write-Host "== 3/4 自测判据 -> $BotDir\memory" -ForegroundColor Cyan
$mem = Join-Path $BotDir "memory"
New-Item -ItemType Directory -Force -Path $mem | Out-Null
Copy-Item (Join-Path $Repo "templates\self-test-key.md") $mem -Force
Write-Host "   memory\self-test-key.md"

Write-Host "== 4/4 判分标准总口径 -> $BotDir\standards" -ForegroundColor Cyan
# skills/dispatch-worker 里写着「总口径见 standards/grading.md」——不装它，技能里那句就是死链
$std = Join-Path $BotDir "standards"
New-Item -ItemType Directory -Force -Path $std | Out-Null
Copy-Item (Join-Path $Repo "standards\grading.md") $std -Force
Write-Host "   standards\grading.md"

Write-Host "== 5/5 让 pi 真的加载技能（项目信任）" -ForegroundColor Cyan
# pi 把 <bot 家目录>\.agents\skills 当作「需要项目信任」的资源：cwd 不在 trust.json 里、
# 会话又没有 UI 可问，就直接判不信任 —— 技能在盘上，但进不了会话（静默、无报错）。
# 判据：新会话里它列不出 orca-map / dispatch-worker。实测 pi 1.6.1；其他 agent 未核。
$AgentName = ""
$BotJson = Join-Path $BotDir "bot.json"
if (Test-Path $BotJson) {
    try { $AgentName = (Get-Content $BotJson -Raw | ConvertFrom-Json).agent } catch { }
}
$TrustPath = Join-Path $HOME ".pi\agent\trust.json"

if ($SkipPiTrust) {
    Write-Host "   跳过（-SkipPiTrust）：技能只会躺在盘上，不会进会话。" -ForegroundColor Yellow
    Write-Host "   要用时自己在 $TrustPath 里加 `"$BotDir`": true，或起会话时带 pi -a" -ForegroundColor DarkGray
} elseif ($AgentName -and $AgentName -ne "pi") {
    Write-Host "   bot 的 agent 是 '$AgentName'，不是 pi：这一道门不适用（本包没核过其他 agent 的加载条件）" -ForegroundColor DarkGray
} elseif (-not (Test-Path (Join-Path $HOME ".pi"))) {
    Write-Host "   本机没有 $HOME\.pi（没装 pi），跳过。装好 pi 后再跑一次本脚本即可。" -ForegroundColor Yellow
} else {
    $entries = [ordered]@{}
    if (Test-Path $TrustPath) {
        $raw = Get-Content $TrustPath -Raw
        if ($raw -and $raw.Trim()) {
            try { $existing = $raw | ConvertFrom-Json }
            catch { throw "$TrustPath 不是合法 JSON，先修好它再装（脚本不替你猜）" }
            foreach ($p in $existing.PSObject.Properties) { $entries[$p.Name] = $p.Value }
        }
        $bak = "$TrustPath.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        Copy-Item $TrustPath $bak -Force
        Write-Host "   备份：$bak"
    } else {
        New-Item -ItemType Directory -Force -Path (Split-Path $TrustPath) | Out-Null
    }

    if ($entries.Contains($BotDir)) {
        Write-Host "   已有 $BotDir = $($entries[$BotDir])（未改）"
    } else {
        $entries[$BotDir] = $true
        Write-Host "   新增 $BotDir = true"
    }

    # Windows PowerShell 5.1 的 Set-Content -Encoding UTF8 会写 BOM，pi 读这份 JSON 会整份解析失败；
    # 必须用 .NET 显式写无 BOM 的 UTF-8。ConvertTo-Json 会输出 CRLF，这里统一成 LF，跟 pi 自己写的一致。
    $json = (($entries | ConvertTo-Json -Depth 3) -replace "`r`n", "`n") + "`n"
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($TrustPath, $json, $utf8)

    # 写完立刻回读：写不进去等于没装
    $back = (Get-Content $TrustPath -Raw) | ConvertFrom-Json
    if ($back.PSObject.Properties.Name -notcontains $BotDir) {
        throw "登记后回读不到 $BotDir，trust.json 可能没写成：$TrustPath"
    }
    Write-Host "   已写入并回读（文件层面）：$($back.PSObject.Properties.Name.Count) 条" -ForegroundColor Green
    Write-Host "   是否真的生效，看新会话的技能名单（见下一行）" -ForegroundColor DarkGray
    Write-Host "   验证：新开会话让它「列出你能看到的全部 skill 名字」，名单里必须有 orca-map 与 dispatch-worker" -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "装好了。剩下三件脚本不替你做：" -ForegroundColor Yellow
Write-Host "  1) 在 $BotDir\SOUL.md 的「派活与交付」小节加一句："
Write-Host "     结构与口径见 $DocsDir\orca-map.md（唯一事实来源）。派活清单见 skills/dispatch-worker。内容不确定时读 md，不要凭记忆。" -ForegroundColor DarkGray
Write-Host "  2) 跑一遍自测：$DocsDir\QUIZ.md 共 23 题，判据在 $mem\self-test-key.md（先答题再看）"
Write-Host "  3) 确认技能真进了会话（第 5 步只是登记，生效要新开会话）：见 README「装好了吗」"
