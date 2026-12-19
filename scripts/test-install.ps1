# 仅在一次性 HOME、两份无 .git 的临时包上运行，不修改宿主安装。
[CmdletBinding()]
param([string]$Sandbox)
$ErrorActionPreference = 'Stop'
if (-not $Sandbox) {
    $temp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
    $dir = Join-Path $temp ("orca-kit-" + [guid]::NewGuid())
    [void][IO.Directory]::CreateDirectory($dir)
    $original = $env:USERPROFILE
    try {
        $env:USERPROFILE = Join-Path $dir 'profile'
        [void][IO.Directory]::CreateDirectory("$env:USERPROFILE\AppData\Local")
        Push-Location -LiteralPath $dir
        try {
            & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Sandbox $dir
        } finally { Pop-Location }
        if ($LASTEXITCODE) { throw "隔离测试失败，退出码 $LASTEXITCODE" }
    } finally {
        $env:USERPROFILE = $original
        $resolved = (Resolve-Path -LiteralPath $dir).ProviderPath
        if ($resolved -eq $dir -and $resolved.StartsWith($temp) -and
            [IO.Path]::GetFileName($resolved) -match '^orca-kit-[a-f0-9-]{36}$') {
            foreach ($rel in 'skills','.agents\skills\orca-map','.agents\skills\dispatch-worker',
                              '.codex\skills\orca-map','.codex\skills\dispatch-worker') {
                $link = Join-Path $resolved "profile\.orca\bots\tester\$rel"
                $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
                if ($item -and $item.LinkType -eq 'Junction') { [IO.Directory]::Delete($link, $false) }
            }
            $globalLink = Join-Path $resolved 'profile\.config\muse\skills\dispatch-worker'
            if ((Get-Item -LiteralPath $globalLink -ErrorAction SilentlyContinue).LinkType -eq 'Junction') {
                [IO.Directory]::Delete($globalLink, $false)
            }
            [IO.Directory]::Delete($resolved, $true)
        }
    }
    return
}
if ($HOME -ne (Join-Path $Sandbox 'profile') -or (Test-Path -LiteralPath "$HOME\.orca") -or (Test-Path -LiteralPath "$HOME\.pi")) {
    throw "未进入空白隔离目录，停止测试 $HOME $Sandbox"
}

function Assert-Test($condition, $message) { if (-not $condition) { throw $message } }
function Write-Fixture($path, $value) {
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
    [IO.File]::WriteAllText($path, $value)
}
function Get-TreeSnapshot($path) {
    foreach ($item in Get-ChildItem -Force -LiteralPath $path | Sort-Object FullName) {
        if ($item.Name -in 'backups','AppData') { continue }
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { "$($item.FullName) -> $($item.Target)" }
        elseif ($item.PSIsContainer) { $item.FullName; Get-TreeSnapshot $item.FullName }
        else { "$($item.FullName) $((Get-FileHash -LiteralPath $item.FullName).Hash)" }
    }
}
function Assert-Rejected($action, $pattern, [switch]$Rollback) {
    $before = (Get-TreeSnapshot $HOME) -join "`n"
    $errorText = ''
    try { & $action *> $null } catch { $errorText = $_.Exception.Message }
    Assert-Test ($errorText -match $pattern) "预期失败 $pattern，收到 [$errorText]"
    Assert-Test (((Get-TreeSnapshot $HOME) -join "`n") -ceq $before) "失败后安装树不一致：$pattern"
    if (-not $Rollback) { Assert-Test (-not [IO.Directory]::Exists("$HOME\.orca\backups")) '预检前不应备份' }
}

$a = Join-Path $Sandbox 'source A'
$b = Join-Path $Sandbox 'source B'
$root = Split-Path $PSScriptRoot
foreach ($repo in $a,$b) {
    [void][IO.Directory]::CreateDirectory("$repo\scripts")
    foreach ($name in 'docs','templates','standards','skills','VERSION') {
        Copy-Item -LiteralPath (Join-Path $root $name) -Destination $repo -Recurse
    }
    foreach ($name in 'install-files.ps1','install.ps1','update.ps1') {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination "$repo\scripts"
    }
}
$install = "$a\scripts\install.ps1"
$update = "$a\scripts\update.ps1"
$bot = "$HOME\.orca\bots\tester"
$cfg = "$bot\bot.json"
$trust = "$HOME\.pi\agent\trust.json"
$docs = "$HOME\.orca\docs\orca-map"
$entry = "$bot\.agents\skills\orca-map"
$opts = @{ Repo = $b; BotName = 'tester'; NoPull = $true }
[void][IO.Directory]::CreateDirectory($bot)
foreach ($bad in '..','..\tester','sub/tester','*','test[er]','D:\bad','tester.','tester:ads',' NUL') {
    Assert-Rejected { & $install -BotName $bad } 'BotName'
}
Assert-Rejected { & $update -BotName '..' -NoPull } 'BotName'
Assert-Rejected { & $install -BotName tester -DocsDir "$HOME\..\bad" } 'DocsDir'
Assert-Rejected { & $install -BotName tester } 'bot.json'
foreach ($bad in '', '{','[]','{}','{"agent":null}','{"agent":"pi",}','{"agent":["pi"]}','{"agent":"unknown"}','{"agent":"codex","agent":"pi"}') {
    Write-Fixture $cfg $bad
    Assert-Rejected { & $install -BotName tester } 'bot.json'
}
Write-Fixture $cfg '{"agent":"pi"}'
$k = $bot | ConvertTo-Json -Compress
foreach ($bad in '', '[]','{','null','{"x":1}',"{$k`:""false""}","{$k`:false}","{$k`:false,$k`:true}") {
    Write-Fixture $trust $bad
    Assert-Rejected { & $install -BotName tester } '配置异常|布尔值|拒绝'
}
Write-Fixture $trust (('{"' + $bot.Replace('\','/') + '/":false}').ToUpperInvariant().Replace('FALSE','false'))
Assert-Rejected { & $install -BotName tester } '拒绝'
Write-Fixture $trust '{"other":false}'
$foreign = "$HOME\foreign"
Write-Fixture "$foreign\SKILL.md" 'foreign'
New-Item -ItemType Junction -Path "$bot\skills" -Target $foreign | Out-Null
Assert-Rejected { & $install -BotName tester } '重解析点'
[IO.Directory]::Delete("$bot\skills")
Write-Host 'PASS 路径、坏配置与显式拒绝均未写入'

# 比对随包交付的三个位置，防止入口清单和判据仍引导另开写手。
foreach ($file in 'docs\orca-map.md','skills\dispatch-worker\SKILL.md','templates\self-test-key.md') {
    $text = [IO.File]::ReadAllText((Join-Path $a $file))
    foreach ($pattern in '同机.*复用','远程.*重述.*--on','跨机.*--worktree','failed.*(不能证明|只表示)','closed_agent_terminal','stop_unknown','停机未知.*第二写手') {
        Assert-Test ($text -match $pattern) "规则不同步 $file $pattern"
    }
}
Write-Host 'PASS 地图、技能和判据的重试与停机规则同步'
& $install -BotName tester 6>$null
& $update -BotName tester -Check 6>$null
$repeat = & $install -BotName tester 6>&1 | Out-String
Assert-Test ($repeat -match '实际写入内容 0 份' -and $repeat -match '已有链接（链接未改）') '重复安装的写入报告不符'
$values = [IO.File]::ReadAllText($trust) | ConvertFrom-Json
Assert-Test ($values.$bot -and $values.other -eq $false) '信任登记未保留其他项'
Assert-Test ((Get-Item -LiteralPath $entry).LinkType -eq 'Junction') '未创建预期 junction'
[IO.Directory]::Delete($entry)
New-Item -ItemType Junction -Path $entry -Target $foreign | Out-Null
Assert-Rejected { & $update -BotName tester -Check } '链接指向异常' -Rollback
Assert-Rejected { & $install -BotName tester } '链接指向异常' -Rollback
[IO.Directory]::Delete($entry)
Assert-Rejected { & $update -BotName tester -Check } '未通过' -Rollback
Write-Fixture "$entry\SKILL.md" "---`nname: orca-map`n---`nold"
Assert-Rejected { & $update -BotName tester -Check } '未通过' -Rollback
Write-Host 'PASS 错指、缺失入口和旧副本均能检出'

Write-Fixture "$a\scripts\check.sh" 'exit 51'
Write-Fixture "$b\VERSION" '9.9.9'
Write-Fixture "$b\docs\orca-map.md" 'B docs'
Write-Fixture "$b\docs\reviews\new.md" 'new review'
Write-Fixture "$b\skills\orca-map\SKILL.md" "---`nname: orca-map`n---`nB skill"
Write-Fixture "$b\standards\grading.md" 'B grading'
Write-Fixture "$b\scripts\check.sh" 'exit 52'
Assert-Rejected { & $update @opts } '预检失败.*52' -Rollback
Write-Fixture "$b\scripts\check.sh" 'test "$(cat VERSION)" = "9.9.9"'
[IO.File]::Move("$b\standards\grading.md","$b\saved")
Assert-Rejected { & $update @opts } '缺少源文件' -Rollback
[IO.File]::Move("$b\saved","$b\standards\grading.md")
$lock = [IO.File]::Open("$bot\standards\grading.md",'Open','Read','Read')
try { Assert-Rejected { & $update @opts } '已回退.*Replace' -Rollback }
finally { $lock.Dispose() }

# 只在临时 B 的最终核验处注入异常，保证已写入 trust、补建链接和新文件。
Write-Fixture $trust '{"other":false}'
[IO.Directory]::Delete("$bot\.agents\skills\dispatch-worker")
$engine = "$b\scripts\install-files.ps1"
$original = [IO.File]::ReadAllText($engine)
$modified = $original.Replace('function Assert-KitInstalled {', "function Assert-KitInstalled { throw 'fault-postcheck'`n")
[IO.File]::WriteAllText($engine, $modified, [Text.UTF8Encoding]::new($true))
Assert-Rejected { & $update @opts } '已回退.*fault-postcheck' -Rollback
[IO.File]::WriteAllText($engine, $original, [Text.UTF8Encoding]::new($true))
Write-Host 'PASS 预检、缺源、文件锁和最终核验失败均恢复原树'

$result = & $update @opts 6>&1 | Out-String
Assert-Test ($result -match '已安装版本：v9.9.9') "版本不符 $result"
Assert-Test ($result -match '实际写入内容 5 份') "文档、评审、技能、旧副本和判分标准应各写一份 $result"
& $update @opts -Check 6>$null
Assert-Test ([IO.File]::ReadAllText("$docs\orca-map.md") -eq 'B docs') '文档来自错误的仓库'
Assert-Test ([IO.File]::ReadAllText("$entry\SKILL.md") -match 'B skill') '旧副本未更新'
Assert-Test ([IO.File]::Exists("$docs\reviews\new.md")) '未安装 reviews'
Assert-Test (@(Get-ChildItem "$HOME\.orca\backups" -Filter manifest.json -Recurse).Count -ge 3) '缺少回退备份'
Write-Host 'PASS 双仓升级与失败后恢复'
Write-Fixture "$bot\memory\self-test-key.md" 'local key'
& $update @opts -SkipSelfTestKey -Check 6>$null
Assert-Rejected { & $update @opts -Check } '未通过' -Rollback
Write-Fixture $cfg '{"agent":"codex"}'
Assert-Rejected { & $update @opts -SkipSelfTestKey -Check } '未通过' -Rollback
& $update @opts -SkipSelfTestKey *> $null
& $update @opts -SkipSelfTestKey -Check 6>$null
Assert-Test ([IO.File]::ReadAllText("$bot\memory\self-test-key.md") -ceq 'local key') '跳过的文件被覆盖'
Assert-Test ([IO.File]::Exists("$bot\.codex\skills\dispatch-worker\SKILL.md")) '未按 codex 校验'
Write-Host 'PASS 切换 agent 与跳过判据册'
Write-Fixture $cfg '{"agent":"muse"}'
$globalCopy = "$HOME\.config\muse\skills\orca-map\SKILL.md"
Write-Fixture $globalCopy "---`nname: orca-map`n---`nold"
Assert-Rejected { & $update @opts } 'GlobalSkills' -Rollback
& $update @opts -GlobalSkills *> $null
& $update @opts -Check 6>$null
Assert-Test ([IO.File]::ReadAllText($globalCopy) -match 'B skill') '用户级副本未更新'
Write-Host 'PASS 用户级入口需显式允许才写入'
