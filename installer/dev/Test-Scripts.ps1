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
$t = Join-Path $env:TEMP "edgerevived-report-$PID.txt"; & (Join-Path $root 'Report.ps1') -OutFile $t 6>$null | Out-Null; $r = Get-Content -LiteralPath $t -Raw -Encoding UTF8
Check 'report: no user name, PC name, path or SID' (-not ($r -match [regex]::Escape($env:COMPUTERNAME) -or $r -match '(?i)[a-z]:\\' -or $r -match 'S-1-5-21' -or $r -match "(?i)\b$([regex]::Escape($env:USERNAME))\b"))
$r; Remove-Item -LiteralPath $t; "FAILED: $bad"; exit $bad
