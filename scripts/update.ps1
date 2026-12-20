# 更新已安装的 orca-bot-kit 副本；Windows PowerShell 5.1 compatible.
[CmdletBinding()]
param(
    [string]$BotName,
    [string]$Repo,
    [string]$DocsDir = "$HOME\.orca\docs\orca-map",
    [switch]$NoPull,
    [switch]$Check,
    [switch]$SkipSelfTestKey,
    [switch]$GlobalSkills,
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

. (Join-Path $PSScriptRoot 'install-files.ps1')
$BotName = Get-BotName
$BotDir = Get-KitBotDirectory $BotsRoot $BotName
$Repo = (Resolve-Path -LiteralPath $Repo).ProviderPath
$VersionFile = Join-Path $Repo 'VERSION'
Assert-KitPath $VersionFile
$beforeVersion = [IO.File]::ReadAllText($VersionFile).Trim()
if ($beforeVersion -notmatch '^\d+\.\d+\.\d+$') { throw "无效版本：$beforeVersion" }
Write-Host "Bot：$BotName ($BotDir)，仓库：$Repo，VERSION：$beforeVersion"
$installArgs = @{
    BotName = $BotName; DocsDir = $DocsDir; Repo = $Repo
    SkipSelfTestKey = $SkipSelfTestKey; SkipPiTrust = $SkipPiTrust; GlobalSkills = $GlobalSkills
}

if ($Check) {
    # 只读模式不执行外部仓库里的代码，尤其不能让旧版安装脚本忽略 -Check。
    & (Join-Path $PSScriptRoot 'install.ps1') @installArgs -Check -ExpectedVersion $beforeVersion
    Write-Host "所选核验范围一致（v$beforeVersion），实际加载需另验"
    return
}

# 在 git pull 和仓库脚本可能写入之前先读本机配置。安装器仍会独立重读。
$agent = (Read-KitConfig (Join-Path $BotDir 'bot.json')).agent
if ($agent -isnot [string] -or [string]::IsNullOrWhiteSpace($agent)) { throw 'bot.json 缺少有效 agent' }
if ($agent -eq 'pi' -and -not $SkipPiTrust) {
    $null = Read-KitTrust (Join-Path $HOME '.pi\agent\trust.json') $BotDir
}

# Windows 上 PATH 中的 bash 可能是 WSL 启动器，优先使用 Git for Windows 自带的 bash。
$bash = 'bash'
$git = Get-Command git.exe -ErrorAction SilentlyContinue
if ($git) {
    $gitBash = Join-Path (Split-Path (Split-Path $git.Source)) 'bin\bash.exe'
    if ([IO.File]::Exists($gitBash)) { $bash = $gitBash }
}
# 在拉取之前检查同一个 Bash 里的运行时。旧版 -Repo 也可能跳过缺依赖的检查。
& $bash -c 'python --version 2>&1 | grep -q ^Python[[:space:]]3[.] || exit 31; node --version >/dev/null 2>&1 || exit 32'
if ($LASTEXITCODE -eq 31) { throw '预检需要 Git Bash 可用的 Python 3 (python)' }
if ($LASTEXITCODE -eq 32) { throw '预检需要 Git Bash 可用的 Node.js (node)' }
if ($LASTEXITCODE -ne 0) { throw "运行时预检失败（退出码 $LASTEXITCODE）" }

if (-not $NoPull) {
    $isGit = $false
    if (Test-Path -LiteralPath (Join-Path $Repo '.git')) {
        & git -C $Repo rev-parse --is-inside-work-tree *> $null
        $isGit = ($LASTEXITCODE -eq 0)
    }
    if ($isGit) {
        Write-Host '步骤 1/3：git pull --ff-only'
        & git -C $Repo pull --ff-only
        if ($LASTEXITCODE -ne 0) { throw "git pull --ff-only 失败（退出码 $LASTEXITCODE）。" }
    } else {
        Write-Host '步骤 1/3：跳过 git pull（Repo 不是 git 仓库；使用当前文件）' -ForegroundColor Yellow
    }
} else {
    Write-Host '步骤 1/3：按 -NoPull 跳过 git pull（使用当前文件）' -ForegroundColor Yellow
}

$version = [IO.File]::ReadAllText($VersionFile).Trim()
if ($version -notmatch '^\d+\.\d+\.\d+$') { throw "无效版本：$version" }
Write-Host "步骤 2/3：预检 $Repo（v$version）"
$installer = Join-Path $Repo 'scripts\install.ps1'
Assert-KitPath $installer
Assert-KitPath (Join-Path $Repo 'scripts\check.sh')
if (-not (Get-Command -Name $installer).Parameters.ContainsKey('ExpectedVersion')) {
    throw "目标仓库缺少支持指定来源和回退的安装脚本：$installer"
}
Push-Location -LiteralPath $Repo
try {
    & $bash ./scripts/check.sh
    if ($LASTEXITCODE -ne 0) { throw "scripts/check.sh 预检失败（退出码 $LASTEXITCODE）" }
} finally { Pop-Location }
if ([IO.File]::ReadAllText($VersionFile).Trim() -ne $version) { throw '预检期间仓库版本改变' }

Write-Host '步骤 3/3：备份、安装并核验实际入口'
& $installer @installArgs -ExpectedVersion $version
if (-not $?) { throw "安装脚本失败：$installer" }
Write-Host "已安装版本：v$version"
