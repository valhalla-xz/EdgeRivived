# Writes a text report for a GitHub issue. Nothing is sent. No user name, PC name, addresses of visited pages or file paths are included.
param([string]$OutFile = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'EdgeRevived-report.txt'), [int]$Days = 7)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'src\System.ps1')
$r = New-Object Collections.Generic.List[string]
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$r.Add("EdgeRevived report"); $r.Add("Windows: $($cv.CurrentBuildNumber).$($cv.UBR) $($cv.DisplayVersion) $($cv.EditionID) $env:PROCESSOR_ARCHITECTURE, language $((Get-UICulture).Name)")
$s = Read-State; $r.Add("Setup: $(if ($s) { "$($s.Stage), ISO language $($s.Language), restart setting made here $($s.DevOverrideSet)" } else { 'no record' }); DevOverrideEnable=$(Get-DevOverride)")
$p = Get-AppxPackage -Name 'Microsoft.MicrosoftEdge' | Where-Object { $_.Publisher -eq $script:Publisher }
$r.Add("Package: $(if ($p) { "$($p.Version) status $($p.Status)" } else { 'not installed' })")
if ($p) { $l = Join-Path $p.InstallLocation 'microsoft.system.package.metadata\Application.Local'; $r.Add("Private DLLs: $((Get-ChildItem -LiteralPath $l -ErrorAction SilentlyContinue | ForEach-Object Name) -join ', ')") }
$r.Add(''); $r.Add('System files (version, start of SHA-256):')
foreach ($n in 'dcomp.dll', 'windows.storage.dll', 'Windows.UI.Xaml.dll', 'Windows.ApplicationModel.Core.dll', 'twinapi.appcore.dll', 'twinapi.dll', 'rpcrt4.dll', 'combase.dll') {
    $f = Get-Item -LiteralPath "$env:WINDIR\System32\$n" -ErrorAction SilentlyContinue
    if ($f) { $v = $f.VersionInfo; $r.Add("  $n $($v.FileMajorPart).$($v.FileMinorPart).$($v.FileBuildPart).$($v.FilePrivatePart) $((Get-FileHash -LiteralPath $f.FullName).Hash.Substring(0, 16))") }
}
$r.Add(''); $r.Add("Crashes of the old Edge in the last $Days days:")
$events = @(Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'Application Error', 'Application Hang'; StartTime = (Get-Date).AddDays(-$Days) } -ErrorAction SilentlyContinue)
$count = 0
foreach ($e in $events) {
    $d = @($e.Properties | ForEach-Object { "$($_.Value)" }); if ($d.Count -lt 1 -or $d[0] -notin $script:Programs) { continue }
    # Only fixed fields are taken: program, module names and versions, code and offset. Paths in the event are left out.
    if ($e.ProviderName -eq 'Application Hang') { $r.Add("  $($e.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss')) HANG $($d[0])") }
    else { $r.Add("  $($e.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss')) $($d[0]) module $($d[3]) $($d[4]) code $($d[6]) offset $($d[7])") }
    $count++; if ($count -ge 40) { break }
}
if (-not $count) { $r.Add('  none recorded') }
$text = $r -join "`r`n"
foreach ($x in $env:USERNAME, $env:COMPUTERNAME) { if ($x -and $x.Length -ge 3) { $text = $text -replace [regex]::Escape($x), '<removed>' } }
$text = $text -replace 'S-1-(5-21|15-2)-[-0-9]+', '<SID>'
Set-Content -LiteralPath $OutFile -Value $text -Encoding UTF8
Write-Host $text
Write-Host ''
Write-Host ((T '保存しました。内容を確認してから Issue に貼ってください: ' 'Saved. Read it before you paste it into an issue: ') + $OutFile)
Write-Host (T 'ダンプファイル（.dmp）には閲覧内容が含まれることがあります。Issue に添付しないでください。' 'Dump files (.dmp) can contain what you browsed. Do not attach them to an issue.') -ForegroundColor Yellow
