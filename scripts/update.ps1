# 更新已安装的 orca-bot-kit 副本；Windows PowerShell 5.1 compatible.
[CmdletBinding()]
param(
    [string]$BotName,
    [string]$Repo,
    [string]$DocsDir = "$HOME\.orca\docs\orca-map",
    [switch]$NoPull,
    [switch]$Check,
    [switch]$SkipSelfTestKey,
    [switch]$SkipPiTrust
)

$ErrorActionPreference = 'Stop'
if (-not $Repo) { $Repo = Split-Path -Parent $PSScriptRoot }
$BotsRoot = Join-Path $HOME '.orca\bots'

function Get-BotName {
    if ($BotName) { return $BotName }
    if (-not (Test-Path -LiteralPath $BotsRoot -PathType Container)) {
        throw "无法推断 BotName：bot 根目录不存在：$BotsRoot；请传 -BotName。"
    }
    $candidates = @(Get-ChildItem -LiteralPath $BotsRoot -Directory | Where-Object {
        Test-Path -LiteralPath (Join-Path $_.FullName 'bot.json')
    })
    if ($candidates.Count -eq 1) { return $candidates[0].Name }
    if ($candidates.Count -eq 0) {
        throw "无法从 bot.json 推断 BotName：$BotsRoot 下没有带 bot.json 的 bot；请传 -BotName。"
    }
    throw "找到 $($candidates.Count) 个带 bot.json 的 bot，无法唯一推断；请传 -BotName。"
}

function Normalize-Text([string]$Text) {
    return $Text -replace "`r`n?", "`n"
}

try {
    $BotName = Get-BotName
    $BotDir = Join-Path $BotsRoot $BotName
    if (-not (Test-Path -LiteralPath $BotDir -PathType Container)) {
        throw "目标家目录校验失败：找不到 bot 目录 $BotDir"
    }
    if (-not (Test-Path -LiteralPath $Repo -PathType Container)) {
        throw "仓库目录校验失败：$Repo 不存在。"
    }
    $Repo = (Resolve-Path -LiteralPath $Repo).Path
    $VersionFile = Join-Path $Repo 'VERSION'
    if (-not (Test-Path -LiteralPath $VersionFile -PathType Leaf)) {
        throw "版本检查失败：仓库缺少 $VersionFile"
    }
    $beforeVersion = (Get-Content -LiteralPath $VersionFile -Raw -Encoding UTF8).Trim()
    Write-Host "Bot：$BotName ($BotDir)"
    Write-Host "更新前仓库 VERSION：$beforeVersion"

    $files = @(
        @{ Label = 'docs/orca-map.md'; Source = 'docs/orca-map.md'; Target = (Join-Path $DocsDir 'orca-map.md') },
        @{ Label = 'docs/orca-map.html'; Source = 'docs/orca-map.html'; Target = (Join-Path $DocsDir 'orca-map.html') },
        @{ Label = 'docs/orca-panorama.html'; Source = 'docs/orca-panorama.html'; Target = (Join-Path $DocsDir 'orca-panorama.html') },
        @{ Label = 'docs/orca-workflow.html'; Source = 'docs/orca-workflow.html'; Target = (Join-Path $DocsDir 'orca-workflow.html') },
        @{ Label = 'docs/QUIZ.md'; Source = 'docs/QUIZ.md'; Target = (Join-Path $DocsDir 'QUIZ.md') },
        @{ Label = 'skills/orca-map/SKILL.md'; Source = 'skills/orca-map/SKILL.md'; Target = (Join-Path $BotDir 'skills\orca-map\SKILL.md') },
        @{ Label = 'skills/dispatch-worker/SKILL.md'; Source = 'skills/dispatch-worker/SKILL.md'; Target = (Join-Path $BotDir 'skills\dispatch-worker\SKILL.md') },
        @{ Label = 'templates/self-test-key.md'; Source = 'templates/self-test-key.md'; Target = (Join-Path $BotDir 'memory\self-test-key.md') },
        @{ Label = 'standards/grading.md'; Source = 'standards/grading.md'; Target = (Join-Path $BotDir 'standards\grading.md') }
    )

    if ($Check) {
        $stale = 0
        foreach ($file in $files) {
            $sourcePath = Join-Path $Repo $file.Source
            if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
                throw "检查失败：仓库源文件不存在：$sourcePath"
            }
            $same = $false
            if (Test-Path -LiteralPath $file.Target -PathType Leaf) {
                $sourceText = Normalize-Text (Get-Content -LiteralPath $sourcePath -Raw -Encoding UTF8)
                $targetText = Normalize-Text (Get-Content -LiteralPath $file.Target -Raw -Encoding UTF8)
                $same = [string]::Equals($sourceText, $targetText, [StringComparison]::Ordinal)
            }
            if ($same) { Write-Host "一致  $($file.Label)" -ForegroundColor Green }
            else { Write-Host "过期  $($file.Label)" -ForegroundColor Yellow; $stale++ }
        }
        if ($stale -eq 0) { Write-Host "全部一致（v$beforeVersion）" -ForegroundColor Green; exit 0 }
        Write-Host "$stale 份过期，跑 scripts/update.ps1 更新。" -ForegroundColor Yellow
        exit 1
    }

    if (-not $NoPull) {
        $isGit = $false
        if (Test-Path -LiteralPath (Join-Path $Repo '.git')) {
            & git -C $Repo rev-parse --is-inside-work-tree *> $null
            $isGit = ($LASTEXITCODE -eq 0)
        }
        if ($isGit) {
            Write-Host '步骤 1/4：git pull --ff-only'
            & git -C $Repo pull --ff-only
            if ($LASTEXITCODE -ne 0) { throw "git pull --ff-only 失败（退出码 $LASTEXITCODE）。" }
        } else {
            Write-Host '步骤 1/4：跳过 git pull（Repo 不是 git 仓库；使用当前文件）' -ForegroundColor Yellow
        }
    } else {
        Write-Host '步骤 1/4：按 -NoPull 跳过 git pull（使用当前文件）' -ForegroundColor Yellow
    }
    $afterVersion = (Get-Content -LiteralPath $VersionFile -Raw -Encoding UTF8).Trim()
    Write-Host "更新后仓库 VERSION：$afterVersion"

    Write-Host '步骤 2/4：调用 install.ps1（覆盖式拷贝）'
    $installScript = Join-Path $PSScriptRoot 'install.ps1'
    if (-not (Test-Path -LiteralPath $installScript -PathType Leaf)) { throw "安装脚本缺失：$installScript" }
    $installArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $installScript, '-BotName', $BotName, '-DocsDir', $DocsDir)
    if ($SkipSelfTestKey) { $installArgs += '-SkipSelfTestKey' }
    if ($SkipPiTrust) { $installArgs += '-SkipPiTrust' }
    & powershell.exe @installArgs
    if ($LASTEXITCODE -ne 0) { throw "install.ps1 失败（退出码 $LASTEXITCODE）。" }

    Write-Host '步骤 3/4：scripts/check.sh'
    $checkScript = Join-Path $PSScriptRoot 'check.sh'
    & bash $checkScript
    if ($LASTEXITCODE -ne 0) { throw "scripts/check.sh 失败（退出码 $LASTEXITCODE）。" }

    Write-Host '步骤 4/4：更新完成'
    Write-Host "已安装版本：v$afterVersion"
    Write-Host '覆盖范围：docs 五份、两个技能 SKILL.md、自测判据册（除非 -SkipSelfTestKey）、standards/grading.md；并按 install.ps1 处理技能链接/门槛。'
    Write-Host "下一步：新开 bot 会话；建议运行 .\scripts\update.ps1 -BotName `"$BotName`" -Check，并完成 README 中的装好了吗 / 自测步骤。"
    exit 0
} catch {
    Write-Error "更新失败：$_"
    exit 1
}
