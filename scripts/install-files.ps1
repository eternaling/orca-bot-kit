# 安装与 -Check 共用清单。项目技能根的特例只在 Get-KitEntry 中处理。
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
        $raw = Read-KitText $Path
        # PowerShell 可能接受注释、单引号和尾逗号。先遮掉符合 JSON 语法的字符串，
        # 再由内向外把完整对象、数组折成一个值，最后仍做原解析与重复键检查。
        $shape = $raw -creplace '"(?:[^"\\\x00-\x1f]|\\(?:["\\/bfnrt]|u[0-9a-fA-F]{4}))*"', '""'
        $ws = '[ \t\r\n]*'
        if ($shape -cnotmatch "\A$ws\{") { throw '须为 JSON 对象' }
        $value = '(?:""|true|false|null|-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?)' + $ws
        $pair = '""' + $ws + ':' + $ws + $value
        $nested = "\{$ws(?:$pair(?:,$ws$pair)*)?\}|\[$ws(?:$value(?:,$ws$value)*)?\]"
        do {
            $previous = $shape
            $shape = $shape -creplace $nested, 'null'
        } until ($shape -ceq $previous)
        if ($shape -cnotmatch "\A$($ws)null$ws\z") { throw 'JSON 语法无效' }
        $config = ConvertFrom-Json -InputObject $raw
        # bot.json 的重复顶层键也要拒绝。信任表使用下方独立的逐键解析。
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

# ReadAllText 会自动识别 UTF-16，安装的 Python 工具只接受 UTF-8。
function Read-KitText([string]$Path) {
    $bytes = [IO.File]::ReadAllBytes($Path)
    $text = [Text.UTF8Encoding]::new($false, $true).GetString($bytes)
    if ($text.StartsWith([string][char]0xFEFF, [StringComparison]::Ordinal)) { $text = $text.Substring(1) }
    if ($text.Contains([char]0) -or $text.Contains([char]0xFEFF)) { throw "包含空字节或多余的 BOM" }
    return $text
}

# pi 1.9.0 的 pathsEqual 按 node:path.win32.resolve 比较。模拟在 bot 目录启动，
# 只做字符串归一，不借用安装进程的当前盘、每盘工作目录或访问网络共享。
function Resolve-KitTrustKey([string]$BotDir, [string]$Name) {
    $path = $Name.Replace('/', '\')
    $invalid = 'pi 信任路径无效或有歧义，请人工确认并使用完整绝对路径'
    if ([string]::IsNullOrWhiteSpace($path) -or $path -match '[*?"<>|\x00-\x1f]') { throw $invalid }
    if ($path -cmatch '^[A-Za-z]:(?!\\)') { throw "盘符相对路径无法可靠解析，$invalid" }
    if ($path.StartsWith('\\', [StringComparison]::Ordinal)) {
        # UNC 的服务器和共享名共同构成根。拒绝不完整的 UNC、设备路径和多余前导斜杠。
        if ($path -notmatch '^\\\\([^\\:]+)\\([^\\:]+)(?:\\|$)' -or
            $Matches[1] -match '[. ]$' -or $Matches[2] -match '[. ]$') { throw $invalid }
        $root = $Matches[0].TrimEnd('\')
        $tail = $path.Substring($root.Length)
    } elseif ($path -cmatch '^[A-Za-z]:\\') {
        $root = $path.Substring(0,2)
        $tail = $path.Substring(2)
    } else {
        $root = [IO.Path]::GetPathRoot($BotDir).TrimEnd('\')
        if ($path[0] -eq '\') { $tail = $path }
        else { $tail = $BotDir.Substring($root.Length) + '\' + $path }
    }
    $parts = [Collections.Generic.List[string]]::new()
    foreach ($part in $tail.Split('\')) {
        if ($part.Length -eq 0 -or $part.Equals('.')) { continue }
        if ($part.Equals('..')) {
            if ($parts.Count) { $parts.RemoveAt($parts.Count - 1) }
        } else {
            if ($part -match ':|[. ]$') { throw $invalid }
            $parts.Add($part)
        }
    }
    return $root + '\' + ($parts -join '\')
}

# pi 的 getPathComparisonKey 对整条路径做 JS toLowerCase，不做 Unicode 规范化。
# ASCII 与基本汉字无特殊映射。其他字符一次性交给 Node，避免依赖两版 .NET 的大小写表。
function Get-KitTrustComparisonKeys([string[]]$Paths) {
    # Resolve-KitTrustKey 已排除路径内的控制字符。LF 分隔，传输过程不用 shell 或控制台编码。
    $inputText = $Paths -join "`n"
    if ($inputText -cnotmatch '[^\x00-\x7f\u3400-\u4dbf\u4e00-\u9fff]') {
        return ,$inputText.ToLowerInvariant().Split("`n")
    }
    $node = Get-Command node.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $node) { throw 'pi 信任路径预检需要 Node.js (node.exe) 核对 Unicode 大小写，请人工确认' }
    $utf8 = [Text.UTF8Encoding]::new($false, $true)
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $node.Source
    $info.Arguments = '-e "const s=require(''fs'').readFileSync(0,''utf8'');process.stdout.write(s.split(''\n'').map(p=>p.toLowerCase()).join(''\n''))"'
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardInput = $true
    $info.RedirectStandardOutput = $true
    $info.StandardOutputEncoding = $utf8
    foreach ($name in 'NODE_OPTIONS','NODE_COMPILE_CACHE','NODE_V8_COVERAGE') { $info.EnvironmentVariables.Remove($name) }
    $bytes = $utf8.GetBytes($inputText)
    $process = [Diagnostics.Process]::Start($info)
    try {
        $process.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
        $process.StandardInput.BaseStream.Close()
        $keys = $process.StandardOutput.ReadToEnd().Split("`n")
        $process.WaitForExit()
        if ($process.ExitCode -ne 0 -or $keys.Length -ne $Paths.Length -or $keys -contains '') {
            throw '无法可靠核对 pi 信任路径，请人工确认 Node.js'
        }
        return ,$keys
    } finally { $process.Dispose() }
}

# pi 1.9.0 只接受扁平的布尔值或 null 表。逐项保留原始键和值的位置，
# 不让 ConvertFrom-Json、PSObject 或默认字典在判断前合并大小写、重音或转义不同的键。
function Read-KitTrust([string]$Path, [string]$BotDir) {
    Assert-KitPath $Path
    try {
        $raw = if ([IO.File]::Exists($Path)) { Read-KitText $Path } else { '{}' }
        $ws = '[ \t\r\n]*'
        $name = '"(?<key>(?:[^"\\\x00-\x1f]|\\(?:["\\/bfnrt]|u[0-9a-fA-F]{4}))*)"'
        $pair = $name + $ws + ':' + $ws + '(?<value>true|false|null)' + $ws
        $table = [regex]::Match($raw, "\A$ws\{$ws(?:$pair(?:,$ws$pair)*)?\}$ws\z")
        if (-not $table.Success) { throw '信任表须为 JSON 对象，值只能是布尔值或 null' }
        $names = $table.Groups['key'].Captures
        $values = $table.Groups['value'].Captures
        $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        $paths = [Collections.Generic.List[string]]::new()
        $strict = [Text.UTF8Encoding]::new($false, $true)
        $botValue = $null
        for ($i = 0; $i -lt $names.Count; $i++) {
            # 已严格限制为 JSON 转义，解码一次，包括 \uXXXX 与转义的反斜杠。
            $key = [regex]::Unescape($names[$i].Value)
            $null = $strict.GetByteCount($key)
            if (-not $seen.Add($key)) { throw '重复的信任键' }
            if ($key.Equals($BotDir, [StringComparison]::Ordinal)) { $botValue = $values[$i] }
            $paths.Add((Resolve-KitTrustKey $BotDir $key))
        }
        for ($dir = $BotDir; $dir; $dir = [IO.Path]::GetDirectoryName($dir)) { $paths.Add($dir) }
        $keys = Get-KitTrustComparisonKeys $paths.ToArray()
    } catch { throw "配置异常 $Path，$($_.Exception.Message)" }

    $decisions = [hashtable]::new([StringComparer]::Ordinal)
    $hasBotEntry = $false
    for ($i = 0; $i -lt $names.Count; $i++) {
        $key = $keys[$i]
        if ($key.Equals($keys[$names.Count], [StringComparison]::Ordinal)) { $hasBotEntry = $true }
        $value = $values[$i].Value
        if ($value -ceq 'null') { continue }
        if ($decisions.ContainsKey($key) -and $decisions[$key] -cne $value) {
            throw "pi 信任决定冲突，保留拒绝：$($paths[$i])"
        }
        $decisions[$key] = $value
    }
    for ($i = $names.Count; $i -lt $keys.Length; $i++) {
        if (-not $decisions.ContainsKey($keys[$i])) { continue }
        if ($decisions[$keys[$i]] -ceq 'false') { throw "pi 已明确拒绝信任 $($paths[$i])，保留 false 并中止安装" }
        if ($hasBotEntry) { return @{ Registered = $true } }
        break
    }
    # 只替换完全同名的 null 或追加一个新成员。原键、顺序、转义和其他值均不经重序列化。
    if ($null -ne $botValue) {
        $text = $raw.Remove($botValue.Index, $botValue.Length).Insert($botValue.Index, 'true')
    } else {
        $comma = if ($names.Count) { ',' } else { '' }
        $member = $comma + '"' + $BotDir.Replace('\','\\') + '":true'
        $text = $raw.Insert($raw.LastIndexOf('}'), $member)
    }
    return @{ Registered = $false; Text = $text }
}

function Add-KitFile([string]$Source, [string]$Target) {
    Assert-KitPath $Source
    Assert-KitPath $Target
    if (-not [IO.File]::Exists($Source)) { throw "缺少源文件：$Source" }
    if ($Target -eq $Source) { throw "安装位置与源文件重叠：$Source" }
    try { $null = Read-KitText $Source }
    catch { throw "源文件须为 UTF-8：$Source，$($_.Exception.Message)" }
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

# Windows PowerShell 5.1 没有目录文件 ID API。仅遇到项目根 junction 时加载，
# 从句柄核对卷、文件 ID 及文件链接数，不能只信链接显示名或路径字符串。
function Assert-KitSameItem([string]$AliasPath, [string]$RealPath) {
    if (-not ('OrcaBotKit.FileIdentity' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;

namespace OrcaBotKit {
    public static class FileIdentity {
        [StructLayout(LayoutKind.Sequential)]
        struct Info {
            public uint Attributes;
            public System.Runtime.InteropServices.ComTypes.FILETIME Created, Accessed, Written;
            public uint Volume, SizeHigh, SizeLow, Links, IndexHigh, IndexLow;
        }
        [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
        static extern SafeFileHandle CreateFile(string name, uint access, uint share,
            IntPtr security, uint creation, uint flags, IntPtr template);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern bool GetFileInformationByHandle(SafeFileHandle file, out Info info);

        static Info Read(string path) {
            // OPEN_EXISTING + FILE_FLAG_BACKUP_SEMANTICS，跟随入口，只取元数据。
            using (var h = CreateFile(path, 0, 7, IntPtr.Zero, 3, 0x02000000, IntPtr.Zero)) {
                Info info;
                if (h.IsInvalid || !GetFileInformationByHandle(h, out info))
                    throw new Win32Exception(Marshal.GetLastWin32Error());
                return info;
            }
        }
        public static bool Same(string alias, string real) {
            Info a = Read(alias), b = Read(real);
            return (b.IndexHigh != 0 || b.IndexLow != 0) && a.Volume == b.Volume &&
                a.IndexHigh == b.IndexHigh && a.IndexLow == b.IndexLow &&
                ((b.Attributes & 16) != 0 || (a.Links == 1 && b.Links == 1));
        }
    }
}
'@
    }
    if (-not [OrcaBotKit.FileIdentity]::Same($AliasPath, $RealPath)) {
        throw "项目技能入口与真实路径身份不符或存在硬链接：$AliasPath"
    }
}

function Get-KitEntry([string]$Path, [string]$Expected, [switch]$Project) {
    $root = [IO.Path]::GetDirectoryName($Path)
    if ($Project) {
        Assert-KitPath ([IO.Path]::GetDirectoryName($root)) -Directory
        try { $rootAttr = [IO.File]::GetAttributes($root) }
        catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] { return 'missing' }
        if ($rootAttr -band [IO.FileAttributes]::ReparsePoint) {
            # Expected 来自本 bot 的固定清单。拒绝中转、路径折叠、悬空和其他重解析点。
            $real = [IO.Path]::GetDirectoryName($Expected)
            Assert-KitPath $real -Directory
            if (-not [IO.Directory]::Exists($real)) { throw "项目技能根链接指向异常：缺少 $real" }
            $link = Get-Item -LiteralPath $root -Force
            if (-not $link.PSIsContainer -or $link.LinkType -ne 'Junction' -or
                @($link.Target).Count -ne 1 -or
                -not [string]::Equals([string]$link.Target, $real, [StringComparison]::OrdinalIgnoreCase)) {
                throw "项目技能根链接指向异常：$root，应直达 $real"
            }
            Assert-KitSameItem $root $real
            Assert-KitPath $Expected -Directory
            $file = Join-Path $Expected 'SKILL.md'
            Assert-KitPath $file
            if ([IO.Directory]::Exists($Expected)) { Assert-KitSameItem $Path $Expected }
            if ([IO.File]::Exists($file)) { Assert-KitSameItem (Join-Path $Path 'SKILL.md') $file }
            # 缺件也只由真实 skills 清单补齐，绝不能在别名下建副本或自指链接。
            return 'root-link'
        }
    }
    Assert-KitPath $root -Directory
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
    $expectedText = if ($SkillTexts.ContainsKey($Source)) { $SkillTexts[$Source] } else { Read-KitText $Source }
    $a = $expectedText -replace "`r`n?", "`n"
    try { $actual = Read-KitText $Target } catch { return $false }
    $b = $actual -replace "`r`n?", "`n"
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
        $kind = Get-KitEntry $entry.Path $entry.Expected -Project:$entry.Project
        $entry.Kind = $kind
        if ($kind -eq 'missing' -or -not (Test-KitText $entry.Source (Join-Path $entry.Path 'SKILL.md'))) {
            Write-Host "过期或缺失的技能入口  $($entry.Path)"
            $stale++
        }
    }
    if ($NeedTrust) {
        $saved = Read-KitTrust $TrustPath $BotDir
        if (-not $saved.Registered) { throw "未登记 pi 信任：$BotDir" }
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
    Assert-KitPath $File.Target
    $parent = [IO.Path]::GetDirectoryName($File.Target)
    New-KitDirectory $parent
    $tmp = Join-Path $parent ([IO.Path]::GetRandomFileName())
    try {
        if ($File.Source -and -not $SkillTexts.ContainsKey($File.Source)) {
            [IO.File]::Copy($File.Source, $tmp)
        } else {
            $text = if ($File.Source) { $SkillTexts[$File.Source] } else { $File.Text }
            [IO.File]::WriteAllText($tmp, $text, [Text.UTF8Encoding]::new($false))
        }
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
            Assert-KitPath $file.Target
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
            Assert-KitPath ([IO.Path]::GetDirectoryName($entry.Path)) -Directory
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
                if ($step.Directory) {
                    Assert-KitPath ([IO.Path]::GetDirectoryName($step.Directory)) -Directory
                    [IO.Directory]::Delete($step.Directory, $false)
                } else {
                    Assert-KitPath $step.Target
                    if ($step.Backup) { [IO.File]::Copy($step.Backup, $step.Target, $true) }
                    else { [IO.File]::Delete($step.Target) }
                }
            } catch { $errors += $_.Exception.Message }
        }
        if ($errors.Count) { throw "安装失败：$cause。回退不完整：$errors。备份：$backup" }
        throw "安装失败，已回退全部安装改动：$cause"
    }
}
