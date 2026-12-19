# 安装与 -Check 共用清单。只允许技能入口本身是指向本 bot 的 junction。
function Assert-KitPath([string]$Path, [switch]$Directory) {
    $current = $Path
    while ($current) {
        try {
            $attr = [IO.File]::GetAttributes($current)
            if ($attr -band [IO.FileAttributes]::ReparsePoint) { throw "路径经过重解析点：$current" }
            $isDir = [bool]($attr -band [IO.FileAttributes]::Directory)
            if ($isDir -ne ($Directory -or $current -ne $Path)) { throw "路径类型不符：$current" }
        } catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] {
            # 允许未创建的目录，仍要检查每一级祖先。
        }
        $current = [IO.Path]::GetDirectoryName($current)
    }
}

function Get-KitBotDirectory([string]$Root, [string]$Name) {
    if ([string]::IsNullOrWhiteSpace($Name) -or $Name -ne $Name.Trim() -or
        $Name -match '[\\/:*?"<>|\[\]\x00-\x1f]|\.$|^(CON|PRN|AUX|NUL|COM\d|LPT\d)(\.|$)') {
        throw "BotName 只能是 bots 下的单个目录名：$Name"
    }
    $dir = [IO.Path]::GetFullPath([IO.Path]::Combine($Root, $Name))
    if ([IO.Path]::GetDirectoryName($dir) -ne $Root) { throw "BotName 越界：$Name" }
    Assert-KitPath $dir -Directory
    if (-not [IO.Directory]::Exists($dir)) { throw "找不到 bot 目录：$dir" }
    return $dir
}

function Read-KitConfig([string]$Path) {
    Assert-KitPath $Path
    try {
        $raw = [IO.File]::ReadAllText($Path, [Text.UTF8Encoding]::new($false, $true))
        if ($raw -notmatch '^\s*\{') { throw '须为 JSON 对象' }
        # 两套 PowerShell 都可能接受尾逗号；先去掉字符串内容，避免误判路径和描述。
        if (($raw -replace '"(?:[^"\\]|\\.)*"', '""') -match ',\s*[\]}]') { throw '不允许尾逗号' }
        $config = ConvertFrom-Json -InputObject $raw
        # ConvertFrom-Json 会合并重复键，不能让后面的 true 掩盖 false。
        Add-Type -AssemblyName System.Runtime.Serialization
        $reader = [Runtime.Serialization.Json.JsonReaderWriterFactory]::CreateJsonReader(
            [Text.Encoding]::UTF8.GetBytes($raw), [Xml.XmlDictionaryReaderQuotas]::Max)
        $doc = [xml]::new()
        try { $doc.Load($reader) } finally { $reader.Dispose() }
        if ($doc.DocumentElement.ChildNodes.Count -ne @($config.PSObject.Properties | ForEach-Object Name).Count) {
            throw '重复或无法识别的配置项'
        }
        return $config
    } catch { throw "配置异常 $Path，$($_.Exception.Message)" }
}

function Add-KitFile([string]$Source, [string]$Target) {
    Assert-KitPath $Source
    Assert-KitPath $Target
    if (-not [IO.File]::Exists($Source)) { throw "缺少源文件：$Source" }
    if ($Target -eq $Source) { throw "安装位置与源文件重叠：$Source" }
    $Files.Add(@{ Source = $Source; Target = $Target })
}

function Add-KitReviews([string]$Source, [string]$Target) {
    Assert-KitPath $Source -Directory
    if (-not [IO.Directory]::Exists($Source)) { return }
    foreach ($item in Get-ChildItem -LiteralPath $Source -Force) {
        $dest = Join-Path $Target $item.Name
        if ($item.PSIsContainer) { Add-KitReviews $item.FullName $dest }
        else { Add-KitFile $item.FullName $dest }
    }
}

function Get-KitEntry([string]$Path, [string]$Expected) {
    Assert-KitPath ([IO.Path]::GetDirectoryName($Path)) -Directory
    try { $attr = [IO.File]::GetAttributes($Path) }
    catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] { return 'missing' }
    if (-not ($attr -band [IO.FileAttributes]::Directory)) { throw "技能入口必须是目录：$Path" }
    if ($attr -band [IO.FileAttributes]::ReparsePoint) {
        $link = Get-Item -Force -LiteralPath $Path
        if ($link.LinkType -ne 'Junction' -or @($link.Target).Count -ne 1 -or
            [IO.Path]::GetFullPath([string]$link.Target).TrimEnd('\') -ne $Expected) {
            throw "技能链接指向异常：$Path -> $($link.Target)，应指向 $Expected"
        }
        return 'link'
    }
    Assert-KitPath (Join-Path $Path 'SKILL.md')
    return 'copy'
}

function Test-KitText([string]$Source, [string]$Target) {
    if (-not [IO.File]::Exists($Target)) { return $false }
    $a = [IO.File]::ReadAllText($Source) -replace "`r`n?", "`n"
    $b = [IO.File]::ReadAllText($Target) -replace "`r`n?", "`n"
    return [string]::Equals($a, $b, [StringComparison]::Ordinal)
}

function Assert-KitInstalled {
    $stale = 0
    foreach ($file in $Files) {
        if ($file.Source -and -not (Test-KitText $file.Source $file.Target)) {
            Write-Host "过期  $($file.Target)"
            $stale++
        }
    }
    foreach ($entry in $Entries) {
        $kind = Get-KitEntry $entry.Path $entry.Expected
        $entry.Kind = $kind
        if ($kind -eq 'missing' -or -not (Test-KitText $entry.Source (Join-Path $entry.Path 'SKILL.md'))) {
            Write-Host "过期或缺失的技能入口  $($entry.Path)"
            $stale++
        }
    }
    if ($NeedTrust) {
        $saved = Read-KitConfig $TrustPath
        if ($saved.$BotDir -isnot [bool] -or -not $saved.$BotDir) { throw "未登记 pi 信任：$BotDir" }
    }
    if ($ExpectedVersion -and [IO.File]::ReadAllText((Join-Path $Repo 'VERSION')).Trim() -ne $ExpectedVersion) {
        throw '核验期间仓库版本改变'
    }
    if ($stale) { throw "$stale 项未通过安装核验" }
}

# 只撤销本次成功写入的对象。非递归删除新目录，避免沿 junction 删除目标。
function New-KitDirectory([string]$Path) {
    if ([IO.Directory]::Exists($Path)) { return }
    New-KitDirectory ([IO.Path]::GetDirectoryName($Path))
    [void][IO.Directory]::CreateDirectory($Path)
    $Undo.Push(@{ Directory = $Path })
}

function Set-KitFile($File) {
    $parent = [IO.Path]::GetDirectoryName($File.Target)
    New-KitDirectory $parent
    $tmp = Join-Path $parent ([IO.Path]::GetRandomFileName())
    try {
        if ($File.Source) { [IO.File]::Copy($File.Source, $tmp) }
        else { [IO.File]::WriteAllText($tmp, $File.Text, [Text.UTF8Encoding]::new($false)) }
        if ($File.Backup) {
            [IO.File]::Replace($tmp, $File.Target, [System.Management.Automation.Language.NullString]::Value)
        } else {
            [IO.File]::Move($tmp, $File.Target)
        }
        $Undo.Push($File)
    } finally { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } }
}

function Invoke-KitInstall {
    $changes = @($Files | Where-Object { -not $_.Source -or -not (Test-KitText $_.Source $_.Target) })
    $existing = @($changes | Where-Object { [IO.File]::Exists($_.Target) })
    if ($existing.Count) {
        $backup = Join-Path $HOME ('.orca\backups\orca-bot-kit\' + [guid]::NewGuid())
        Assert-KitPath $backup -Directory
        [void][IO.Directory]::CreateDirectory($backup)
        Write-Host "备份目录：$backup"
        $i = 0
        foreach ($file in $existing) {
            $file.Backup = Join-Path $backup "$i.bak"
            [IO.File]::Copy($file.Target, $file.Backup)
            $i++
        }
        $existing | Select-Object @{n='Target';e={$_.Target}}, @{n='Backup';e={$_.Backup}} |
            ConvertTo-Json | Set-Content -LiteralPath (Join-Path $backup 'manifest.json') -Encoding UTF8
    }

    $Undo = [Collections.Stack]::new()
    try {
        foreach ($file in $changes) { Set-KitFile $file }
        foreach ($entry in $Entries) {
            if ($entry.Kind -ne 'missing') { continue }
            New-KitDirectory ([IO.Path]::GetDirectoryName($entry.Path))
            try {
                New-Item -ItemType Junction -Path $entry.Path -Target $entry.Expected -ErrorAction Stop | Out-Null
                $Undo.Push(@{ Directory = $entry.Path })
            } catch {
                if ((Get-KitEntry $entry.Path $entry.Expected) -ne 'missing') { throw }
                Write-Host "无法建链接，安装独立副本：$($entry.Path)" -ForegroundColor Yellow
                Set-KitFile @{ Source = $entry.Source; Target = Join-Path $entry.Path 'SKILL.md' }
            }
        }
        Assert-KitInstalled
        # 只数本次实际落盘的内容，包括建链接失败时写入的副本。
        return @($Undo | Where-Object { $_.Source }).Count
    } catch {
        $cause = $_
        $errors = @()
        while ($Undo.Count) {
            $step = $Undo.Pop()
            try {
                if ($step.Directory) { [IO.Directory]::Delete($step.Directory, $false) }
                elseif ($step.Backup) { [IO.File]::Copy($step.Backup, $step.Target, $true) }
                else { [IO.File]::Delete($step.Target) }
            } catch { $errors += $_.Exception.Message }
        }
        if ($errors.Count) { throw "安装失败：$cause。回退不完整：$errors。备份：$backup" }
        throw "安装失败，已回退全部安装改动：$cause"
    }
}
