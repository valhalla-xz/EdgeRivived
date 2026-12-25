# Developer check without administrator rights: syntax, permission arithmetic and the report. Changes nothing on the PC.
$ErrorActionPreference = 'Stop'; $root = Split-Path $PSScriptRoot; $bad = 0
function Check([string]$Name, [bool]$Ok, [string]$Info = '') { "$(if ($Ok) { 'ok  ' } else { 'FAIL' }) $Name $Info"; if (-not $Ok) { $script:bad++ } }
foreach ($f in Get-ChildItem -LiteralPath $root -Recurse -Filter *.ps1) { $e = $null; [void][Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$null, [ref]$e); Check "syntax $($f.Name)" (-not $e) "$($e | Select-Object -First 1)" }
$ast = @(Get-ChildItem -LiteralPath $root -Recurse -Filter *.ps1 | ForEach-Object { [Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$null, [ref]$null) })
$own = @($ast | ForEach-Object { $_.FindAll({ $args[0] -is [Management.Automation.Language.FunctionDefinitionAst] }, $true) } | ForEach-Object { $_.Name })
$calls = @($ast | ForEach-Object { $_.FindAll({ $args[0] -is [Management.Automation.Language.CommandAst] }, $true) } | ForEach-Object { $_.GetCommandName() } | Where-Object { $_ } | Sort-Object -Unique)
$lost = @($calls | Where-Object { $_ -notin $own -and -not (Get-Command $_ -ErrorAction SilentlyContinue) }); Check "every called command exists ($($calls.Count))" (-not $lost) ($lost -join ', ')
. (Join-Path $root 'src\System.ps1')
$sid = 'S-1-15-2-1-2-3-4-5-6-7'; $a = Get-BrokerPermission; $b = Edit-BrokerPermission $a $sid; $c = Edit-BrokerPermission $b $sid -Remove
$x = New-Object Security.AccessControl.RawSecurityDescriptor $a, 0; $y = New-Object Security.AccessControl.RawSecurityDescriptor $b, 0; $z = New-Object Security.AccessControl.RawSecurityDescriptor $c, 0
Check 'permission: one entry added' ($y.DiscretionaryAcl.Count -eq $x.DiscretionaryAcl.Count + 1)
$ace = $y.DiscretionaryAcl[$y.DiscretionaryAcl.Count - 1]; Check 'permission: right entry' ($ace.SecurityIdentifier.Value -eq $sid -and $ace.AccessMask -eq 0x0B)
Check 'permission: adding twice changes nothing' ([Convert]::ToBase64String((Edit-BrokerPermission $b $sid)) -eq [Convert]::ToBase64String($b))
Check 'permission: removal gives the old rules' ($z.GetSddlForm('All') -eq $x.GetSddlForm('All'))
# The ISO path of Install.ps1 with stand-ins: no ISO, no DISM and no administrator rights are needed.
& {
    $box = Join-Path $env:TEMP "edgerevived-iso-$PID"; $keep = $env:WINDIR; New-Item -ItemType Directory -Path "$box\win\System32", "$box\iso" -Force | Out-Null
    Add-Type -OutputType ConsoleApplication -OutputAssembly "$box\win\System32\dism.exe" -TypeDefinition 'using System; using System.IO; class P { static int Main(string[] a) { File.AppendAllText(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "log.txt"), a[0] + "\n"); foreach (var x in a) { if (a[0] == "/Mount-Image" && x.StartsWith("/MountDir:")) Directory.CreateDirectory(Path.Combine(x.Substring(10), "Windows")); if (x.StartsWith("/DestinationImageFile:")) File.WriteAllText(x.Substring(22), ""); } return 0; } }'
    $script:attached = $false
    function Get-DiskImage { [CmdletBinding()] param($ImagePath) [pscustomobject]@{ Attached = $script:attached } }
    function Mount-DiskImage { param($ImagePath, $Access) $script:attached = $true }
    function Dismount-DiskImage { param($ImagePath) $script:attached = $false }
    function Get-Volume { param([Parameter(ValueFromPipeline)]$In) process { [pscustomobject]@{ DriveLetter = 'Q' } } }
    function Test-Path { param($LiteralPath) if ($LiteralPath -like 'Q:\*') { return $LiteralPath -eq "Q:\$script:has" }; Microsoft.PowerShell.Management\Test-Path -LiteralPath $LiteralPath }
    function Get-WindowsImage { param($ImagePath, $Index) if ($Index) { [pscustomobject]@{ Version = '10.0.10240.16384'; Architecture = 9 * ($Index -eq 2) } } else { 1, 2 | ForEach-Object { [pscustomobject]@{ ImageIndex = $_ } } } }
    $tree = [Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'Install.ps1'), [ref]$null, [ref]$null)
    foreach ($n in 'Use-Iso', 'Find-RtmIso', 'Use-RtmImage') { . ([scriptblock]::Create($tree.Find({ $args[0] -is [Management.Automation.Language.FunctionDefinitionAst] -and $args[0].Name -eq $n }, $true).Extent.Text)) }
    Set-Content -LiteralPath "$box\iso\any name.iso" -Value ''; $WindowsFolder = ''
    foreach ($case in @('sources\install.wim', '/Mount-Image /Unmount-Image'), @('x64\sources\install.esd', '/Export-Image /Mount-Image /Unmount-Image')) {
        $script:has = $case[0]; $work = Join-Path $box ([IO.Path]::GetExtension($case[0])); New-Item -ItemType Directory -Path $work | Out-Null
        $script:seen = @(); $problem = ''; $env:WINDIR = "$box\win"; Remove-Item -LiteralPath "$box\win\System32\log.txt" -ErrorAction SilentlyContinue
        try { $found = Find-RtmIso "$box\iso" 6>$null; Use-RtmImage $found $work { param($win) $script:seen += $win } 6>$null } catch { $problem = $_.Exception.Message } finally { $env:WINDIR = $keep }
        $log = (Get-Content -LiteralPath "$box\win\System32\log.txt" -ErrorAction SilentlyContinue) -join ' '
        Check "ISO with $($case[0]): image found" ($found.File -eq $case[0] -and $found.Index -eq 2)
        Check "ISO with $($case[0]): build runs once, everything is closed" ($script:seen.Count -eq 1 -and $script:seen[0] -eq "$work\image\Windows" -and $log -eq $case[1] -and -not $script:attached) "$problem [$log]"
    }
    Remove-Item -LiteralPath $box -Recurse -Force
}
$t = Join-Path $env:TEMP "edgerevived-report-$PID.txt"; & (Join-Path $root 'Report.ps1') -OutFile $t 6>$null | Out-Null; $r = Get-Content -LiteralPath $t -Raw -Encoding UTF8
Check 'report: no user name, PC name, path or SID' (-not ($r -match [regex]::Escape($env:COMPUTERNAME) -or $r -match '(?i)[a-z]:\\' -or $r -match 'S-1-5-21' -or $r -match "(?i)\b$([regex]::Escape($env:USERNAME))\b"))
$r; Remove-Item -LiteralPath $t; "FAILED: $bad"; exit $bad
