# Removes EdgeRevived and undoes every change recorded by Install.ps1.
[CmdletBinding()] param([string]$ForUser)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'src\System.ps1')
$me = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
if ($PSVersionTable.PSVersion.Major -ne 5 -or -not [Environment]::Is64BitProcess -or -not (Test-Admin)) {
    Start-Process "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe" -Verb RunAs -ArgumentList '-NoExit', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-ForUser', $me
    return
}
if ($ForUser -and $ForUser -ne $me) { Write-Warning (T '別の管理者アカウントで昇格されています。インストールした本人のアカウントで実行してください。' 'This was elevated with a different account. Run it as the user who installed it.'); return }
$state = Read-State
$pkg = Get-AppxPackage -Name 'Microsoft.MicrosoftEdge' | Where-Object { $_.Publisher -eq $script:Publisher }
if (-not $state -and -not $pkg) { Write-Host (T 'インストールされていません。' 'Not installed.'); return }
if ($state -and $state.UserSid -ne $me) { Write-Warning (T 'インストールした本人のアカウントで実行してください。' 'Run this as the user who installed it.'); return }
Write-Host (T '旧 Edge のパッケージ、お気に入りや履歴などのデータ、証明書、起動許可、クラッシュ記録の設定を取り除きます。' 'This removes the package with its data (favorites, history), the certificate, the launch permission and the crash dump setting.')
if ($state -and $state.DevOverrideSet) { Write-Host (T 'DevOverrideEnable も元に戻します。反映には PC の再起動が必要です。' 'DevOverrideEnable is restored too. That needs a restart to take effect.') -ForegroundColor Yellow }
if (-not (Confirm-Step (T 'アンインストールしますか？' 'Uninstall?'))) { return }
if ($pkg) { Get-Process MicrosoftEdge, MicrosoftEdgeCP, EdgeRevivedPage, browser_broker -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($pkg.InstallLocation, [StringComparison]::OrdinalIgnoreCase) } | Stop-Process -Force }
$undo = Undo-All $state
if ($undo.Problems.Count) {
    Write-Warning ((T '元に戻せなかった項目があります。記録は残しました。もう一度実行してください: ' 'Some items could not be undone. The record was kept, so you can run this again: ') + "`n - " + ($undo.Problems -join "`n - ")); return
}
Set-Location -LiteralPath $env:SystemRoot
if (Test-Path -LiteralPath $script:HomeFolder) { Remove-Item -LiteralPath $script:HomeFolder -Recurse -Force }
if ($state -and (Test-Path -LiteralPath $state.DumpFolder)) { Write-Host ((T 'クラッシュ記録は残しています。不要なら削除してください: ' 'Crash dumps were kept. Delete them if you do not need them: ') + $state.DumpFolder) }
Write-Host (T 'アンインストールしました。' 'Uninstalled.') -ForegroundColor Green
if ($undo.Restart -and (Confirm-Step (T '設定を反映するため、今すぐ PC を再起動しますか？作業中のファイルは先に保存してください。' 'Restart the PC now to finish? Save your work first.'))) { Restart-Computer }
