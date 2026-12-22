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
                              '.codebuddy\skills\orca-map','.codebuddy\skills\dispatch-worker',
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

# 不继承宿主的用户级技能根。
$env:CODEBUDDY_CONFIG_DIR = $null
$env:XDG_CONFIG_HOME = $null
function Assert-Test($condition, $message) { if (-not $condition) { throw $message } }
function Write-Fixture($path, $value) {
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
    [IO.File]::WriteAllText($path, $value)
}
function Get-TreeSnapshot($path, [switch]$IncludeBackups) {
    foreach ($item in Get-ChildItem -Force -LiteralPath $path | Sort-Object FullName) {
        if ($item.Name -eq 'AppData' -or ($item.Name -eq 'backups' -and -not $IncludeBackups)) { continue }
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { "$($item.FullName) -> $($item.Target)" }
        elseif ($item.PSIsContainer) { $item.FullName; Get-TreeSnapshot $item.FullName -IncludeBackups:$IncludeBackups }
        else { "$($item.FullName) $((Get-FileHash -LiteralPath $item.FullName).Hash)" }
    }
}
function Assert-Rejected($action, $pattern, [switch]$Rollback, [switch]$IncludeBackups) {
    $before = (Get-TreeSnapshot $HOME -IncludeBackups:$IncludeBackups) -join "`n"
    $errorText = ''
    try { & $action *> $null } catch { $errorText = $_.Exception.Message }
    Assert-Test ($errorText -match $pattern) "预期失败 $pattern，收到 [$errorText]"
    Assert-Test (((Get-TreeSnapshot $HOME -IncludeBackups:$IncludeBackups) -join "`n") -ceq $before) "失败后安装树不一致：$pattern"
    if (-not $Rollback) { Assert-Test (-not [IO.Directory]::Exists("$HOME\.orca\backups")) '预检前不应备份' }
}

function Assert-StandaloneInstall([int]$Expected) {
    $state = (Get-TreeSnapshot $HOME -IncludeBackups) -join "`n"
    $ErrorActionPreference = 'Continue'
    & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File $install -BotName tester *> $null
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    Assert-Test ($code -eq $Expected) "独立安装预期退出 $Expected，收到 $code"
    Assert-Test (((Get-TreeSnapshot $HOME -IncludeBackups) -join "`n") -ceq $state) '独立安装改写了安装树'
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
# 此时没有安装内容或备份。三条入口均须在执行包检查或写入任何目标前拒绝。
function Assert-ConfigRejected($pattern, $TestBot = 'tester') {
    Assert-Rejected { & $install -BotName $TestBot -DocsDir "$HOME\fresh" } $pattern
    Assert-Rejected { & $update -BotName $TestBot -NoPull -DocsDir "$HOME\fresh" } $pattern
    Assert-Rejected { & $update -BotName $TestBot -Check } $pattern
}
# 单盘 CI 也用不同于进程当前盘的虚拟卷对照。只算路径，不创建盘符或访问 UNC。
. "$a\scripts\install-files.ps1"
$volume = if ([Environment]::CurrentDirectory -like 'Z:*') { 'Y:' } else { 'Z:' }
$base = "$volume\bots\tester"
foreach ($pair in @(
    @('\bots\tester', $base), @('/bots/tester/', $base), @('\', "$volume\"),
    @('..\tester', $base), @('.', $base), @('../peer', "$volume\bots\peer"),
    @('C:/other/../tools', 'C:\tools'), @('\\server\share\dir', '\\server\share\dir'),
    @('//server/share/../../dir', '\\server\share\dir')
)) {
    Assert-Test ((Resolve-KitTrustKey $base $pair[0]) -ceq $pair[1]) "信任路径解析错误：$pair"
}
foreach ($badKey in 'C:','D:other','\\server','///server/share','\\.\pipe\name','\\?\C:\dir','bad"name','x:ads','dir. ') {
    Assert-Rejected { Resolve-KitTrustKey $base $badKey } '人工确认'
}
foreach ($folder in $bot,(Split-Path $bot)) {
    foreach ($sep in '\','/') {
        $name = $folder.Substring(2).Replace('\',$sep)
        Write-Fixture $trust (ConvertTo-Json -InputObject @{ $name = $false })
        Assert-ConfigRejected '拒绝信任'
    }
}
$rooted = $bot.Substring(2).Replace('\','/')
Write-Fixture $trust (ConvertTo-Json -InputObject @{ $rooted = $false; $bot = $true })
Assert-ConfigRejected '决定冲突'
foreach ($text in '{"D:other":false}','{"C:":null}','{"\\\\host":true}','{"bad\"name":true}') {
    Write-Fixture $trust $text
    Assert-ConfigRejected '人工确认'
}
Write-Host 'PASS 信任路径按 bot 卷解析，单根、父级、冲突和歧义键三入口拒写'
# 直接与继承均按 JS 小写匹配。不要用 PowerShell 字典构造这组键，避免样本先被合并。
$unicodeName = '中文Straße'
$unicodeBot = Join-Path (Split-Path $bot) $unicodeName
Write-Fixture "$unicodeBot\bot.json" '{"agent":"pi"}'
$quoted = ConvertTo-Json -InputObject $unicodeBot -Compress
$alias = $quoted.Replace('Straße', 'STRA\u1e9eE')
Write-Fixture $trust ('{' + $alias + ':false}')
Assert-ConfigRejected '拒绝信任' $unicodeName
Assert-Rejected { Read-KitTrust $trust "$unicodeBot\child" } '拒绝信任'
Write-Fixture $trust ('{' + $quoted + ':true,' + $alias + ':false}')
Assert-ConfigRejected '决定冲突' $unicodeName
Write-Fixture $trust ('{' + $alias + ':true}')
Assert-Test ((Read-KitTrust $trust $unicodeBot).Registered) '未识别原有 Unicode 授权'
foreach ($pair in @(@('İ','i\u0307'),@('K','k'),@('ΟΣ','ος'),@('中文','\u4e2d\u6587'))) {
    # 相对键从 bot 自身起算，因此用完整路径验证大小写。
    $keyPath = (Split-Path $bot).Replace('\','\\') + '\\' + $pair[1]
    Write-Fixture $trust ('{"' + $keyPath + '":false}')
    Assert-Rejected { Read-KitTrust $trust (Join-Path (Split-Path $bot) $pair[0]) } '拒绝信任'
}
Write-Host 'PASS Unicode 直接及父级拒绝、大小写冲突与已有授权'
$valid = '{' + $k + ':true}'
$parentKey = (Split-Path $bot) | ConvertTo-Json -Compress
foreach ($encoding in [Text.Encoding]::Unicode,[Text.Encoding]::BigEndianUnicode,[Text.Encoding]::UTF32) {
    [IO.File]::WriteAllText($cfg, '{"agent":"pi"}', $encoding)
    Assert-ConfigRejected '配置异常.*bot.json'
    Write-Fixture $cfg '{"agent":"pi"}'
    foreach ($text in $valid,'{"other":false}') {
        [IO.File]::WriteAllText($trust, $text, $encoding)
        Assert-ConfigRejected '配置异常.*trust.json'
    }
}
# 坏字节放在键内，使用替换字符的解码器会误认成合法 JSON。
$invalid = [Text.Encoding]::UTF8.GetBytes('{"bad":true}')
$invalid[2] = 0xff
[IO.File]::WriteAllBytes($trust, $invalid)
Assert-ConfigRejected '配置异常.*trust.json'
foreach ($text in ([string][char]0xfeff + [char]0xfeff + $valid),("{`"x`"$([char]0):false}"),
        '{"x":false,}', '{"x":true/*comment*/}', "{'x':true}", '{x:true}', '{"x":True}',
        '{"x":NULL}', '{"\x41":false}', '{"x":false,"\u0078":true}', '{"x":[]}', '{"x":{}}',
        '{"x":0}', '{"x":"true"}', '{"x":false}{}',("{`"x`":$([char]0xa0)true}")) {
    Write-Fixture $trust $text
    Assert-ConfigRejected '配置异常|布尔值'
}
foreach ($text in ('{' + $k + ':false}'), ('{' + $parentKey + ':false}'),
        ('{' + $k + ':null,' + $parentKey + ':false}'),
        ('{' + $k + ':true,"' + $bot.Replace('\','/') + '/":false}')) {
    Write-Fixture $trust $text
    Assert-ConfigRejected '拒绝'
}
Write-Host 'PASS 双向 UTF-16、UTF-32、非法 UTF-8、坏 JSON、重复键及拒绝决定，安装、更新、核验均零写入'
[IO.File]::WriteAllText($cfg, '{"agent":"pi","x":[{},null,-1.2e+3,"a,}"]}', [Text.UTF8Encoding]::new($true))
Write-Fixture $trust '{"other":false,"empty":null}'
Assert-Rejected { & $update -BotName tester -Check } '未登记 pi 信任'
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
Assert-Test ('empty' -in $values.PSObject.Properties.Name -and $null -eq $values.empty) '无关 null 被删除或改写'
# 有完整安装时，坏配置不能被当成正常登记。含备份目录做全树比对。
$good = [IO.File]::ReadAllText($trust)
[IO.File]::WriteAllText($trust, $good, [Text.Encoding]::Unicode)
Assert-StandaloneInstall 1
foreach ($action in { & $install -BotName tester },{ & $update -BotName tester -NoPull },{ & $update -BotName tester -Check }) {
    Assert-Rejected $action '配置异常.*trust.json' -Rollback -IncludeBackups
}
& $update -BotName tester -SkipPiTrust -Check 6>$null
foreach ($bom in $false,$true) {
    [IO.File]::WriteAllText($trust, $good, [Text.UTF8Encoding]::new($bom))
    $state = (Get-TreeSnapshot $HOME -IncludeBackups) -join "`n"
    & $install -BotName tester 6>$null
    & $update -BotName tester -Check 6>$null
    Assert-Test (((Get-TreeSnapshot $HOME -IncludeBackups) -join "`n") -ceq $state) "重复登记或改写，BOM=$bom"
}
foreach ($key in $bot,$rooted) {
    $allow = ConvertTo-Json -InputObject @{ $key = $true; (Split-Path $bot) = $false }
    Write-Fixture $trust $allow
    & $install -BotName tester 6>$null
    & $update -BotName tester -Check 6>$null
    Assert-Test ([IO.File]::ReadAllText($trust) -ceq $allow) '本 bot 的 true 优先于父级 false，不得重复登记'
}
$inherited = '{' + $k + ':null,' + $parentKey + ':true}'
Write-Fixture $trust $inherited
& $install -BotName tester 6>$null
& $update -BotName tester -Check 6>$null
Assert-Test ([IO.File]::ReadAllText($trust) -ceq $inherited) '继承的 true 被固化'
# ſ 与 s、ς 与 σ、ß 与 ss、预组与分解重音在 JS 小写后仍不同。
$others = '{"teſter":false,"a":true,"A":true,"stra\u00dfe":false,"STRASSE":true,"ς":true,"σ":false,"é":false,"e\u0301":true,"中文":null}'
$others = $others.Replace('teſter', $bot.Replace('\','\\').Replace('tester','teſter'))
Write-Fixture $trust $others
& $install -BotName tester 6>$null
& $update -BotName tester -Check 6>$null
$expected = $others.TrimEnd('}') + ',' + $k + ':true}'
Assert-Test ([string]::Equals([IO.File]::ReadAllText($trust), $expected, [StringComparison]::Ordinal)) '补信任改动了无关原键'
Write-Host 'PASS 不等价键分开判断，写回保留原始大小写、转义及其他决定'
Write-Fixture $trust $good
Assert-StandaloneInstall 0
Write-Host 'PASS 独立 -File 成功与拒读均无额外写入'
Write-Host 'PASS 缺本 bot 时只读拒绝、安装补齐并保留其他 false/null，已有 UTF-8 与 BOM 幂等，UTF-16 不误过'
Assert-Test ((Get-Item -LiteralPath $entry).LinkType -eq 'Junction') '未创建预期 junction'
# 在真实模板尚未被 B 测试夹具替换前，执行默认和自定义入口指向的相邻工具。
$alt = Join-Path $HOME '独立 `docs $path'
& $install -BotName tester -DocsDir $alt 6>$null
& $update -BotName tester -DocsDir $alt -Check 6>$null
foreach ($name in 'dispatch-worker','orca-map') {
    $body = [IO.File]::ReadAllText("$bot\.agents\skills\$name\SKILL.md")
    Assert-Test ($body.Contains("$alt\orca-map.md") -and $body.Contains('read-map.py')) "技能路径错误 $name"
}
# 目标编码不正确必须能检出和修复。源文件不合格必须先拒绝。
foreach ($name in 'read-map.py','orca-map.md') {
    $src = "$a\docs\$name"
    $target = "$alt\$name"
    $raw = [IO.File]::ReadAllBytes($src)
    $text = [IO.File]::ReadAllText($src)
    $crlf = $text.Replace("`r`n","`n").Replace("`n","`r`n")
    [IO.File]::WriteAllText($target, $crlf, [Text.UTF8Encoding]::new($true))
    & $update -BotName tester -DocsDir $alt -Check 6>$null
    foreach ($mode in 'utf16','invalid') {
        if ($mode -eq 'utf16') { [IO.File]::WriteAllText($target, $text, [Text.Encoding]::Unicode) }
        else { [IO.File]::WriteAllBytes($target, [byte[]](0xc3,0x28)) }
        Assert-Rejected { & $update -BotName tester -DocsDir $alt -Check } '未通过' -Rollback
        [IO.File]::Copy($target, $src, $true)
        try { Assert-Rejected { & $install -BotName tester -DocsDir $alt } '源文件须为 UTF-8' -Rollback }
        finally { [IO.File]::WriteAllBytes($src, $raw) }
        & $install -BotName tester -DocsDir $alt 6>$null
        & $update -BotName tester -DocsDir $alt -Check 6>$null
        & python -I -X utf8 "$alt\read-map.py" start > $null
        Assert-Test ($LASTEXITCODE -eq 0) "修复后无法读取 $name"
    }
}
Write-Host 'PASS UTF-8 BOM 和 CRLF，拒绝坏源并修复 UTF-16 与非法 UTF-8 副本'
# 默认文档与自定义文档同时存在。改变默认文件，不能影响自定义路径的结果。
Write-Fixture "$docs\orca-map.md" 'wrong-default'
$chunk = & python -I -X utf8 "$alt\read-map.py" receipt | Out-String
Assert-Test ($LASTEXITCODE -eq 0 -and $chunk.Contains('outcome_unknown') -and -not $chunk.Contains('retryOfDispatchId')) '自定义目录未返回回执选段'
Write-Fixture "$alt\read-map.py" 'raise Exception("old")'
Assert-Rejected { & $update -BotName tester -DocsDir $alt -Check } '未通过' -Rollback
& $install -BotName tester -DocsDir $alt 6>$null
& $update -BotName tester -DocsDir $alt -Check 6>$null
[IO.File]::Delete("$docs\read-map.py")
& $install -BotName tester 6>$null
& $update -BotName tester -Check 6>$null
$chunk = & python -I -X utf8 "$docs\read-map.py" recover | Out-String
Assert-Test ($LASTEXITCODE -eq 0 -and $chunk.Contains('retryOfDispatchId') -and -not $chunk.Contains('waitingOnHuman')) '默认目录未返回恢复选段'
Write-Host 'PASS 已安装工具、特字符 DocsDir、旧副本修复与缺工具升级'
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
# 隔离 PATH 只供本次测试子进程使用，保留 Git for Windows 及系统命令。
$oldPath = $env:Path
$gitDir = Split-Path (Get-Command git.exe).Source
$pythonDir = Split-Path (Get-Command python.exe).Source
try {
    $env:Path = "$gitDir;$env:SystemRoot\System32;$env:SystemRoot"
    Write-Fixture "$b\scripts\check.sh" 'exit 0'
    Assert-Rejected { & $update @opts } '预检需要.*Python' -Rollback
    $env:Path = "$pythonDir;$env:Path"
    Assert-Rejected { & $update @opts } '预检需要.*Node' -Rollback
} finally { $env:Path = $oldPath }
Write-Host 'PASS 缺 Python 或 Node 时旧版无条件成功检查也不得放行'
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

# B 的旧副本与 junction 并存。默认 docs 保留时，两处技能均须指向自定义目录。
$custom = "$HOME\独立 docs"
$originalSkill = [IO.File]::ReadAllText("$b\skills\orca-map\SKILL.md")
Assert-Rejected { & $update @opts -DocsDir $custom } '路径锚点' -Rollback
Write-Fixture "$b\skills\orca-map\SKILL.md" ($originalSkill + "`n" + '`~/.orca/docs/orca-map/orca-map.md`')
& $update @opts -DocsDir $custom 6>$null
& $update @opts -DocsDir $custom -Check 6>$null
foreach ($skill in 'orca-map','dispatch-worker') {
    foreach ($rootDir in "$bot\skills","$bot\.agents\skills") {
        $body = [IO.File]::ReadAllText("$rootDir\$skill\SKILL.md")
        Assert-Test ($body.Contains("$custom\orca-map.md") -and -not $body.Contains('~/.orca/docs/orca-map')) "自定义入口路径错误：$skill"
    }
}
Assert-Test ([IO.File]::Exists("$custom\orca-map.md")) '自定义地图未安装'
Assert-Rejected { & $update @opts -Check } '未通过' -Rollback
$repeat = & $update @opts -DocsDir $custom 6>&1 | Out-String
Assert-Test ($repeat -match '实际写入内容 0 份') '重复安装自定义目录不幂等'
Write-Fixture "$entry\SKILL.md" $originalSkill
Assert-Rejected { & $update @opts -DocsDir $custom -Check } '未通过' -Rollback
& $update @opts -DocsDir $custom 6>$null
& $update @opts -DocsDir $custom -Check 6>$null
Write-Fixture "$b\skills\orca-map\SKILL.md" $originalSkill
& $update @opts 6>$null
& $update @opts -Check 6>$null
Write-Host 'PASS 自定义 DocsDir、入口、回到默认目录与重复更新'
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

$env:XDG_CONFIG_HOME = "$HOME\custom"
Assert-Rejected { & $install -BotName tester -GlobalSkills } '人工核定' -Rollback
$env:XDG_CONFIG_HOME = $null
foreach ($id in 'gemini','amp','minimax-code','reasonix') {
    Write-Fixture $cfg ('{"agent":"' + $id + '"}')
    $report = & $install -BotName tester -GlobalSkills 6>&1 | Out-String
    Assert-Test ($report -match '无（本包不建链接）') "$id 不得推断目录"
}
foreach ($id in 'hermes','aider','claude-agent-teams') {
    Write-Fixture $cfg ('{"agent":"' + $id + '"}')
    Assert-Rejected { & $install -BotName tester } '无法识别 agent' -Rollback
}
foreach ($id in 'omp','dsh','qwen-code') {
    Write-Fixture $cfg ('{"agent":"' + $id + '"}')
    $dirName = if ($id -eq 'qwen-code') { '.qwen' } else { ".$id" }
    foreach ($skill in 'orca-map','dispatch-worker') {
        Write-Fixture "$bot\$dirName\skills\$skill\SKILL.md" "---`nname: $skill`n---`nold"
    }
    & $install -BotName tester -GlobalSkills 6>$null
    & $install -BotName tester -Check 6>$null
    Assert-Test ([IO.File]::ReadAllText("$bot\$dirName\skills\orca-map\SKILL.md") -match '按问题查地图') "$id 项目级入口未更新"
    Assert-Test (-not (Test-Path -LiteralPath "$HOME\$dirName")) "$id 误写用户级目录"
}
Write-Host 'PASS 补充项目扫描根、未知全局根、无目标及非 Provider'

# 同版跨包内容可不同，但安装清单和核验逻辑必须相同，不执行外部包的脚本。
foreach ($id in 'dsh','omp') {
    Write-Fixture $cfg ('{"agent":"' + $id + '"}')
    & $install -BotName tester -DocsDir $alt 6>$null
    & $update -BotName tester -Repo $a -DocsDir $alt -Check 6>$null
    foreach ($file in 'install.ps1','install-files.ps1','update.ps1') {
        $target = "$a\scripts\$file"
        $raw = [IO.File]::ReadAllBytes($target)
        try {
            # 只改变传入的目标包，调用者使用 B。
            Write-Fixture $target 'throw "external code ran"'
            Assert-Rejected { & "$b\scripts\update.ps1" -Repo $a -BotName tester -DocsDir $alt -Check } '跨包核验' -Rollback
        } finally { [IO.File]::WriteAllBytes($target,$raw) }
        & "$b\scripts\update.ps1" -Repo $a -BotName tester -DocsDir $alt -Check 6>$null
    }
    [IO.File]::Delete("$bot\.$id\skills\orca-map\SKILL.md")
    Assert-Rejected { & "$b\scripts\update.ps1" -Repo $a -BotName tester -DocsDir $alt -Check } '未通过' -Rollback
}
Write-Host 'PASS dsh、omp 自定义路径与跨包策略差异拒绝核验'

# CodeBuddy 的 homeEnv 只影响 Orca 用户级目标。本包有项目入口，不能切换到用户级。
Write-Fixture $cfg '{"agent":"codebuddy"}'
$projectRoot = "$bot\.codebuddy"
$override = "$HOME\custom config"
$sentinel = "$override\skills\orca-map\SKILL.md"
Write-Fixture $sentinel "---`nname: orca-map`n---`nuntouched"
$untouched = (Get-TreeSnapshot $override) -join "`n"
& $install -BotName tester 6>$null
& $update -BotName tester -Check 6>$null
foreach ($skill in 'orca-map','dispatch-worker') {
    $path = "$projectRoot\skills\$skill"
    Assert-Test ((Get-Item -LiteralPath $path).LinkType -eq 'Junction') "CodeBuddy 缺少项目链接 $skill"
    [IO.Directory]::Delete($path)
}
$env:CODEBUDDY_CONFIG_DIR = $override
& $install -BotName tester 6>$null
& $update -BotName tester -Check 6>$null
[IO.Directory]::Delete("$projectRoot\skills\orca-map")
Assert-Rejected { & $update -BotName tester -Check -GlobalSkills } '未通过' -Rollback
& $update @opts -GlobalSkills 6>$null
& $update @opts -Check 6>$null
& $install -BotName tester 6>$null
$stable = (Get-TreeSnapshot $Sandbox) -join "`n"
foreach ($value in $override,'relative','   ',$HOME,"$HOME\..","$HOME\foreign\SKILL.md") {
    $env:CODEBUDDY_CONFIG_DIR = $value
    & $install -BotName tester -GlobalSkills 6>$null
    & $update -BotName tester -Check 6>$null
    foreach ($skill in 'orca-map','dispatch-worker') {
        Assert-Test ([IO.File]::Exists("$projectRoot\skills\$skill\SKILL.md")) "缺失 CodeBuddy 项目入口 $skill"
    }
}
Assert-Test (((Get-TreeSnapshot $Sandbox) -join "`n") -ceq $stable) '异常根或显式授权引起额外写入'
Assert-Test (-not (Test-Path -LiteralPath "$HOME\.codebuddy")) '误写 CodeBuddy 默认用户目录'
Assert-Test (((Get-TreeSnapshot $override) -join "`n") -ceq $untouched) '误写 CodeBuddy 自定义用户目录'
$env:CODEBUDDY_CONFIG_DIR = $override
$badLink = "$projectRoot\skills\orca-map"
[IO.Directory]::Delete($badLink)
New-Item -ItemType Junction -Path $badLink -Target $foreign | Out-Null
Assert-Rejected { & $install -BotName tester -GlobalSkills } '链接指向异常' -Rollback
Assert-Rejected { & $update -BotName tester -Check } '链接指向异常' -Rollback
Write-Host 'PASS CodeBuddy 默认、自定义及异常用户根不改变项目入口，显式授权也拒绝错链'

# 独立 bot，A 为真实模板，B 为上面构造的升级包。恢复 B 的自定义路径锚点。
Write-Fixture "$b\skills\orca-map\SKILL.md" ($originalSkill + "`n" + '`~/.orca/docs/orca-map/orca-map.md`')
$homeBot = "$HOME\.orca\bots\merged"
$real = "$homeBot\skills"
$aliasRoot = "$homeBot\.agents\skills"
$merged = @{ BotName='merged'; DocsDir="$HOME\merged docs"; SkipPiTrust=$true }
Write-Fixture "$homeBot\bot.json" '{"agent":"pi"}'
Write-Fixture "$real\other\SKILL.md" 'unrelated'
[void][IO.Directory]::CreateDirectory("$homeBot\.agents")
New-Item -ItemType Junction -Path $aliasRoot -Target $real | Out-Null
try {
    # 文件和目录都缺时只能写真实路径。检查在安装前须失败，补齐后入口可读。
    Assert-Rejected { & $update @merged -Check } '未通过' -Rollback -IncludeBackups
    & $install @merged 6>$null
    & $update @merged -Check 6>$null
    foreach ($skill in 'orca-map','dispatch-worker') {
        Assert-Test (-not (Get-Item -LiteralPath "$real\$skill").LinkType) '创建了自指链接'
        Assert-Test ([IO.File]::ReadAllText("$aliasRoot\$skill\SKILL.md").Contains("$($merged.DocsDir)\orca-map.md")) '专用地图路径未渲染'
    }
    $repeat = & $install @merged 6>&1 | Out-String
    Assert-Test ($repeat -match 'root-link' -and $repeat -match '实际写入内容 0 份') '根链接重复安装不幂等'
    [IO.File]::Delete("$real\dispatch-worker\SKILL.md")
    Assert-Rejected { & $update @merged -Check } '未通过' -Rollback -IncludeBackups
    & $install @merged 6>$null

    # 故意在写完后失败。回退及清单只能涉及真实文件，不能覆盖或拆掉 junction。
    $engine = "$b\scripts\install-files.ps1"
    $raw = [IO.File]::ReadAllBytes($engine)
    try {
        [IO.File]::WriteAllText($engine, $modified, [Text.UTF8Encoding]::new($true))
        Assert-Rejected { & $update @merged -Repo $b -NoPull } '已回退.*fault-postcheck' -Rollback
    } finally { [IO.File]::WriteAllBytes($engine, $raw) }
    & $update @merged -Check 6>$null
    & $update @merged -Repo $b -NoPull 6>$null
    & $update @merged -Repo $b -Check 6>$null
    $manifests = Get-ChildItem "$HOME\.orca\backups" -Filter manifest.json -Recurse
    $targets = foreach ($m in $manifests) {
        foreach ($record in ([IO.File]::ReadAllText($m.FullName) | ConvertFrom-Json)) {
            if ($record.Target.StartsWith("$homeBot\")) { $record.Target }
        }
    }
    Assert-Test (@($targets -eq "$real\orca-map\SKILL.md").Count -eq 2) '升级和回退前各应备份一次真实技能'
    Assert-Test (-not ($targets -like "$aliasRoot\*")) '备份不应经过根链接'
    Assert-Test ([IO.File]::ReadAllText("$real\other\SKILL.md") -ceq 'unrelated') '非套件技能被改写'
    Assert-Test ((Get-Item -LiteralPath $aliasRoot).LinkType -eq 'Junction') '原根链接被替换'
} finally { [IO.Directory]::Delete($aliasRoot) }
Write-Host 'PASS 项目根 junction 初装、缺件、幂等、升级、清单及失败回退'

Write-Fixture "$homeBot\bot.json" '{"agent":"claude"}'
$aliasRoot = "$homeBot\.claude\skills"
& $install @merged 6>$null
foreach ($skill in 'orca-map','dispatch-worker') {
    $item = Get-Item -LiteralPath "$aliasRoot\$skill"
    Assert-Test ($item.LinkType -eq 'Junction') '合并前缺少逐项链接'
    [IO.Directory]::Delete($item.FullName)
}
[IO.Directory]::Delete($aliasRoot)
New-Item -ItemType Junction -Path $aliasRoot -Target $real | Out-Null
try {
    & $update @merged -Check 6>$null
    Write-Fixture "$real\orca-map\SKILL.md" 'stale'
    Assert-Rejected { & $update @merged -Check } '未通过' -Rollback -IncludeBackups
    & $install @merged 6>$null
    & $update @merged -Check 6>$null
} finally { [IO.Directory]::Delete($aliasRoot) }
Write-Host 'PASS Claude 逐项入口合并为根链接，过期内容仍检出'

function Assert-RootRejected([string]$Pattern) {
    Assert-Rejected { & $install @merged } $Pattern -Rollback -IncludeBackups
    Assert-Rejected { & $update @merged -Repo $b -NoPull } $Pattern -Rollback -IncludeBackups
    Assert-Rejected { & $update @merged -Check } $Pattern -Rollback -IncludeBackups
}
$relay = "$homeBot\relay"
New-Item -ItemType Junction -Path $relay -Target $real | Out-Null
try {
    foreach ($bad in "$bot\skills",$foreign,$relay,"$real\orca-map") {
        New-Item -ItemType Junction -Path $aliasRoot -Target $bad | Out-Null
        try { Assert-RootRejected '根链接指向异常' }
        finally { [IO.Directory]::Delete($aliasRoot) }
    }
} finally { [IO.Directory]::Delete($relay) }
[IO.Directory]::Delete("$homeBot\.claude")
New-Item -ItemType Junction -Path "$homeBot\.claude" -Target $foreign | Out-Null
try { Assert-RootRejected '重解析点' }
finally { [IO.Directory]::Delete("$homeBot\.claude") }
[void][IO.Directory]::CreateDirectory("$homeBot\.claude")
New-Item -ItemType Junction -Path $aliasRoot -Target $real | Out-Null
try {
    [IO.Directory]::Move($real,"$homeBot\moved")
    try {
        Assert-RootRejected '根链接指向异常'
        New-Item -ItemType Junction -Path $real -Target "$homeBot\moved" | Out-Null
        try { Assert-RootRejected '重解析点' }
        finally { [IO.Directory]::Delete($real) }
    } finally { [IO.Directory]::Move("$homeBot\moved",$real) }
    [IO.Directory]::Move("$real\orca-map","$homeBot\saved")
    New-Item -ItemType Junction -Path "$real\orca-map" -Target "$homeBot\saved" | Out-Null
    try { Assert-RootRejected '重解析点' }
    finally { [IO.Directory]::Delete("$real\orca-map") }
    [IO.Directory]::Move("$homeBot\saved","$real\orca-map")
    New-Item -ItemType HardLink -Path "$homeBot\duplicate" -Target "$real\orca-map\SKILL.md" | Out-Null
    try { Assert-RootRejected '硬链接' }
    finally { [IO.File]::Delete("$homeBot\duplicate") }
} finally { [IO.Directory]::Delete($aliasRoot) }
Write-Fixture "$homeBot\bot.json" '{"agent":"zcode"}'
[void][IO.Directory]::CreateDirectory("$HOME\.zcode")
$globalRoot = "$HOME\.zcode\skills"
New-Item -ItemType Junction -Path $globalRoot -Target $real | Out-Null
try {
    $merged.GlobalSkills = $true
    Assert-RootRejected '重解析点'
} finally { [IO.Directory]::Delete($globalRoot) }
Write-Host 'PASS 跨 bot、错根、中转、父级链接、嵌套链接、硬链接及用户级根拒写'
