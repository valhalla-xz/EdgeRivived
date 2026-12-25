<#
EdgeRevived installer. Contains no Microsoft files: they are taken from YOUR Windows 10 version 1507 (build 10240, x64) ISO.
Put the ISO in the same folder as this script (any file name), then run:  .\Install.ps1
Options for developers:
  -WindowsFolder  Windows folder of an image that is already mounted, instead of an ISO
  -ToolFolder  folder with makeappx.exe, makepri.exe and signtool.exe (Windows SDK). Otherwise they are downloaded from Microsoft's NuGet package.
#>
[CmdletBinding()]
param([string]$WindowsFolder, [string]$ToolFolder, [switch]$Continue, [string]$ForUser)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
. (Join-Path $PSScriptRoot 'src\System.ps1')
$sdkVersion = '10.0.28000.3231'
$tested = '26100', '26200', '26300'

function Stop-Setup([string]$Message) { Write-Host $Message -ForegroundColor Yellow; if ($Continue) { Read-Host (T 'Enter キーで閉じます' 'Press Enter to close') | Out-Null }; exit 1 }

if ($PSVersionTable.PSVersion.Major -ne 5 -or -not [Environment]::Is64BitProcess -or -not (Test-Admin)) {
    # Start again: Windows PowerShell 5.1, 64-bit, elevated.
    $list = @('-NoExit', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-ForUser', [Security.Principal.WindowsIdentity]::GetCurrent().User.Value)
    foreach ($n in 'WindowsFolder', 'ToolFolder') { $v = $PSBoundParameters[$n]; if ($v) { $list += "-$n", "`"$((Resolve-Path -LiteralPath $v).ProviderPath.TrimEnd('\'))`"" } }
    Start-Process "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe" -Verb RunAs -ArgumentList $list
    return
}
$user = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
if ($ForUser -and $ForUser -ne $user) { Stop-Setup (T '別の管理者アカウントで昇格されています。使う本人が管理者のアカウントで実行してください。' 'This was elevated with a different account. Run it from an account that is itself an administrator.') }

function Get-Tools([string]$To) {
    if ($ToolFolder) { Copy-Item -Path (Join-Path $ToolFolder '*') -Destination $To -Recurse -Force }
    else {
        Write-Host (T 'Microsoft 公式の Windows SDK Build Tools（約21 MB）を nuget.org から取得します。使用条件: https://aka.ms/WinSDKLicenseURL' "Microsoft's Windows SDK Build Tools (about 21 MB) will be downloaded from nuget.org. License: https://aka.ms/WinSDKLicenseURL")
        if (-not (Confirm-Step (T '使用条件に同意してダウンロードしますか？' 'Do you accept the license and want to download it?'))) { throw 'Cancelled.' }
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $zip = Join-Path $To 'tools.zip'; $id = 'microsoft.windows.sdk.buildtools'
        Invoke-WebRequest "https://api.nuget.org/v3-flatcontainer/$id/$sdkVersion/$id.$sdkVersion.nupkg" -OutFile $zip -UseBasicParsing
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $z = [IO.Compression.ZipFile]::OpenRead($zip)
        try { foreach ($e in $z.Entries) { if ($e.FullName -match '^bin/[^/]+/x64/([^/]+)$') { [IO.Compression.ZipFileExtensions]::ExtractToFile($e, (Join-Path $To $Matches[1]), $true) } } } finally { $z.Dispose() }
        Remove-Item -LiteralPath $zip
    }
    foreach ($n in 'makeappx.exe', 'makepri.exe', 'signtool.exe') {
        $s = Get-AuthenticodeSignature -LiteralPath (Join-Path $To $n)
        if ($s.Status -ne 'Valid' -or $s.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') { throw "$n is missing or not signed by Microsoft." }
    }
}

# Runs -IsoAction with the drive root of an ISO. The name must differ from the -Do of Use-RtmImage: a block that is passed in sees the variables of this function first. An ISO that was not mounted before is closed again.
function Use-Iso([string]$Iso, [scriptblock]$IsoAction) {
    $was = (Get-DiskImage -ImagePath $Iso).Attached
    if (-not $was) { Mount-DiskImage -ImagePath $Iso -Access ReadOnly | Out-Null }
    try { & $IsoAction "$((Get-DiskImage -ImagePath $Iso | Get-Volume).DriveLetter):\" } finally { if (-not $was) { Dismount-DiskImage -ImagePath $Iso | Out-Null } }
}

# Looks at the content, not the name, of every ISO next to this script. Returns the first one with Windows 10 build 10240 x64.
function Find-RtmIso([string]$Folder) {
    $all = @(Get-ChildItem -LiteralPath $Folder -Filter *.iso -File | Sort-Object Name)
    if (-not $all) { throw (T "ISO が見つかりません。Windows 10 バージョン1507（ビルド10240、x64）の ISO を、このフォルダーに置いてください: $Folder" "No ISO found. Put the Windows 10 version 1507 (build 10240, x64) ISO in this folder: $Folder") }
    foreach ($i in $all) {
        Write-Host ((T 'ISO を確認しています: ' 'Checking ISO: ') + $i.Name)
        try {
            $hit = Use-Iso $i.FullName { param($root)
                foreach ($f in 'sources\install.wim', 'sources\install.esd', 'x64\sources\install.wim', 'x64\sources\install.esd') {
                    if (-not (Test-Path -LiteralPath "$root$f")) { continue }
                    foreach ($x in Get-WindowsImage -ImagePath "$root$f") {
                        $d = Get-WindowsImage -ImagePath "$root$f" -Index $x.ImageIndex
                        if ($d.Version -like '10.0.10240*' -and $d.Architecture -eq 9) { return [pscustomobject]@{ Iso = $i.FullName; File = $f; Index = $x.ImageIndex } }
                    }
                }
            }
        } catch { Write-Warning "$($i.Name): $($_.Exception.Message)"; continue }
        if ($hit) { return $hit }
    }
    throw (T "フォルダー内の ISO（$($all.Count) 個）に、Windows 10 バージョン1507（ビルド10240、x64）のものがありません。" "None of the $($all.Count) ISO file(s) in the folder is Windows 10 version 1507 (build 10240) x64.")
}

# Opens the image read-only, runs -Do with its Windows folder, always closes it again.
function Use-RtmImage($Source, [string]$Work, [scriptblock]$Do) {
    if ($WindowsFolder) { & $Do $WindowsFolder; return }
    Use-Iso $Source.Iso { param($root)
        $mount = Join-Path $Work 'image'; $mounted = $false; $dism = "$env:WINDIR\System32\dism.exe"; $file = "$root$($Source.File)"; $index = $Source.Index
        New-Item -ItemType Directory -Path $mount | Out-Null
        try {
            if ($file -like '*.esd') {   # an ESD cannot be mounted: turn the one image into a WIM first
                Write-Host (T 'install.esd を変換しています（数分かかります）' 'Converting install.esd (this takes some minutes)')
                & $dism /Export-Image "/SourceImageFile:$file" "/SourceIndex:$index" "/DestinationImageFile:$Work\install.wim" /Compress:fast /English | Out-Null
                if ($LASTEXITCODE) { throw "DISM export failed ($LASTEXITCODE)." }; $file = "$Work\install.wim"; $index = 1
            }
            Write-Host (T 'DISM で ISO の中身を読み取り専用で開いています' 'Opening the image read-only with DISM')
            & $dism /Mount-Image "/ImageFile:$file" "/Index:$index" "/MountDir:$mount" /ReadOnly /English | Out-Null
            if ($LASTEXITCODE) { throw "DISM mount failed ($LASTEXITCODE)." }; $mounted = $true
            & $Do (Join-Path $mount 'Windows')
        } finally {
            if ($mounted) { & $dism /Unmount-Image "/MountDir:$mount" /Discard /English | Out-Null; if ($LASTEXITCODE) { Write-Warning "DISM could not close $mount ($LASTEXITCODE). Run: dism /Cleanup-Mountpoints" } }
        }
    }
}

function Complete-Setup($State) {
    Write-Host (T 'パッケージを登録しています' 'Installing the package')
    $State.Stage = 'installing'; Save-State $State
    Import-Certificate -FilePath (Join-Path $script:HomeFolder 'package\EdgeRevived.cer') -CertStoreLocation Cert:\LocalMachine\TrustedPeople | Out-Null
    Add-AppxPackage -Path (Join-Path $script:HomeFolder 'package\EdgeRevived.msix')
    $pkg = Get-AppxPackage -Name 'Microsoft.MicrosoftEdge' | Where-Object { $_.PackageFamilyName -eq $State.Family }
    if (-not $pkg) { throw 'The package was not registered.' }
    Copy-ApplicationLocal (Join-Path $script:HomeFolder 'package\Application.Local') $pkg.InstallLocation
    $before = Get-BrokerPermission; $after = Edit-BrokerPermission $before $State.PackageSid
    $State.BrokerBefore = [Convert]::ToBase64String($before); $State.BrokerAfter = [Convert]::ToBase64String($after); Save-State $State
    Set-BrokerPermission $after
    $State.DumpKeys = @($script:Programs | Where-Object { -not (Test-Path -LiteralPath (Join-Path $script:DumpRoot $_)) }); Save-State $State   # recorded first, so a failure can be undone
    [void](Enable-CrashDumps $State.DumpFolder); $State.Stage = 'installed'; Save-State $State
    Write-Host (T 'インストールできました。スタートメニューの「EdgeRevived (EdgeHTML 12)」から起動してください。' 'Installed. Start "EdgeRevived (EdgeHTML 12)" from the Start menu.') -ForegroundColor Green
    Write-Host (T '2015年のブラウザです。更新は提供されていません。ログインや個人情報の入力には使わないでください。' 'This is a browser from 2015 without security updates. Do not sign in or enter personal data with it.') -ForegroundColor Yellow
}

try {
    if ($Continue) {
        Unregister-Continue   # first, so that a failure cannot repeat at every sign-in
        $state = Read-State; if (-not $state -or $state.Stage -ne 'restart') { throw 'There is no setup to continue.' }
        if ($state.UserSid -ne $user) { throw 'Setup was started by another user.' }
        Complete-Setup $state; Read-Host (T 'Enter キーで閉じます' 'Press Enter to close') | Out-Null; return
    }
    # ---- checks: nothing is changed
    if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') { throw 'Only x64 Windows is supported.' }
    $old = Read-State; if ($old) { throw (T "前回の導入（$($old.Stage)）が残っています。先に Uninstall.ps1 を実行してください。" "A previous setup ($($old.Stage)) is present. Run Uninstall.ps1 first.") }
    if (Get-Process MicrosoftEdge, MicrosoftEdgeCP, EdgeRevivedPage, browser_broker -ErrorAction SilentlyContinue) { throw (T '旧 Edge が起動中です。閉じてからやり直してください。' 'The original Edge is running. Close it first.') }
    if ((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -ErrorAction SilentlyContinue).VerifiedAndReputablePolicyState -eq 1) { throw (T 'Smart App Control が有効な PC では動きません。何も変更していません。' 'This does not work on a PC with Smart App Control turned on. Nothing was changed.') }
    [void](Get-BrokerPermission)
    . (Join-Path $PSScriptRoot 'src\Build.ps1'); foreach ($f in 'eModel.dll', 'MicrosoftEdge.exe', 'F12AppFrame2.dll') { [void](Get-HostEdits $f) }
    $build = "$([Environment]::OSVersion.Version.Build)"
    if ($build -notin $tested) { Write-Host (T "このWindowsのビルド $build では未確認です。動かない可能性があります。" "Windows build $build has not been tested. It may not work.") -ForegroundColor Yellow }

    $source = if (-not $WindowsFolder) { Find-RtmIso $PSScriptRoot }
    if ($source) { Write-Host ((T '使用する ISO: ' 'Using ISO: ') + (Split-Path $source.Iso -Leaf)) }

    Write-Host (T @'
v0.5.0-alpha（.107）はページの隔離が弱くなります。 ページとブラウザー本体が同じ AppContainer で動きます。ページの処理が乗っ取られると、子コンテナで制限されていた本体側のリソースにアクセスされるおそれがあります。2015年版のエンジンはセキュリティ更新が終了しています。信頼できるローカルページでの試験に限定し、ログインや個人情報の入力、外部サイトの閲覧は避けてください。
この PC に次の変更をします。Uninstall.ps1 で元に戻せます。
 1. このPCで作った証明書を1つ信頼します（ローカルコンピューターの「信頼されたユーザー」）。秘密鍵は署名後すぐ削除します。
 2. DevOverrideEnable を有効にします。PC 全体の設定です。アプリが専用の DLL を読み込めるようになる一方、DLL の差し替えを防ぐ保護が弱まります。
 3. 旧 Edge のブローカーの起動許可に、このパッケージだけを追加します。
 4. 旧 Edge のクラッシュ記録を、この PC の中だけに保存します。自動送信はしません。
'@ @'
v0.5.0-alpha (.107) reduces page isolation. Web pages run in the browser’s AppContainer. A compromised page process could access resources available to the browser that a separate child container would restrict. This 2015 engine receives no security fixes. Use trusted local test pages only. Avoid sign-ins, personal data and untrusted sites.
This PC will be changed as follows. Uninstall.ps1 undoes it.
 1. One certificate made on this PC becomes trusted (Local Computer, Trusted People). Its private key is deleted right after signing.
 2. DevOverrideEnable is turned on. This is machine-wide: it lets apps load private DLLs, and weakens a protection against replaced DLLs.
 3. This package alone is added to the launch permission of the old Edge broker.
 4. Crash dumps of the old Edge are kept on this PC only. Nothing is sent.
'@)
    $needRestart = (Get-DevOverride) -ne 1
    if ($needRestart) { Write-Host (T ' 途中で PC の再起動が1回必要です。再起動の前に、もう一度確認します。' ' One restart is needed. You will be asked again before it happens.') -ForegroundColor Yellow }
    if (-not (Confirm-Step (T '続けますか？' 'Continue?'))) { Write-Host (T '中止しました。何も変更していません。' 'Cancelled. Nothing was changed.'); return }

    # ---- build
    New-ProtectedFolder $script:HomeFolder
    $state = [pscustomobject]@{ Stage = 'building'; UserSid = $user; Family = ''; PackageSid = ''; Thumbprint = ''; DevOverrideSet = $false; DevOverrideBefore = Get-DevOverride; BrokerBefore = ''; BrokerAfter = ''; DumpKeys = @(); DumpFolder = Join-Path $env:LOCALAPPDATA 'EdgeRevived-CrashDumps'; Language = '' }
    Save-State $state
    $work = Join-Path $script:HomeFolder 'work'; $out = Join-Path $script:HomeFolder 'package'; $tools = Join-Path $work 'tools'
    foreach ($d in $work, $out) { if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force } }
    New-Item -ItemType Directory -Path $tools, $out | Out-Null
    Get-Tools $tools
    $built = $null
    Use-RtmImage $source $work { param($win) Write-Host (T 'パッケージを組み立てています' 'Building the package'); $script:built = New-EdgePackage $win (Join-Path $work 'build') $tools $script:Publisher $user }
    $built = $script:built; $state.Family = $built.Family; $state.PackageSid = $built.PackageSid; $state.Language = $built.Language
    $cert = New-SelfSignedCertificate -Type Custom -Subject $script:Publisher -KeyUsage DigitalSignature -KeyExportPolicy NonExportable -CertStoreLocation Cert:\CurrentUser\My -NotAfter (Get-Date).AddYears(5) -TextExtension '2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}'
    $state.Thumbprint = $cert.Thumbprint; Save-State $state
    try { Invoke-Tool (Join-Path $tools 'signtool.exe') @('sign', '/fd', 'SHA256', '/sha1', $cert.Thumbprint, $built.Package) }
    finally { Export-Certificate -Cert $cert -FilePath (Join-Path $out 'EdgeRevived.cer') | Out-Null; Remove-Item -LiteralPath "Cert:\CurrentUser\My\$($cert.Thumbprint)" -DeleteKey }
    Move-Item -LiteralPath $built.Package -Destination $out; Move-Item -LiteralPath $built.Local -Destination $out
    Remove-Item -LiteralPath $work -Recurse -Force
    $setup = Join-Path $script:HomeFolder 'setup'; if (Test-Path -LiteralPath $setup) { Remove-Item -LiteralPath $setup -Recurse -Force }
    New-Item -ItemType Directory -Path $setup | Out-Null
    foreach ($n in 'Install.ps1', 'Uninstall.ps1', 'Report.ps1', 'patches.json', 'src') { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $n) -Destination $setup -Recurse }

    # ---- loader setting and restart
    if ($needRestart) {
        Write-Host (T '次に DevOverrideEnable を有効にし、PC を再起動します。サインインすると、続きが自動で始まります。作業中のファイルを保存してください。' 'Next, DevOverrideEnable is turned on and the PC restarts. Setup continues by itself after you sign in. Save your work now.') -ForegroundColor Yellow
        if (-not (Confirm-Step (T '今すぐ再起動しますか？（いいえ: ここまでの変更を元に戻します）' 'Restart now? (No: everything done so far is undone)'))) { throw 'Cancelled.' }
        $state.DevOverrideSet = $true; $state.Stage = 'restart'; Save-State $state
        Set-ItemProperty -LiteralPath $script:IfeoKey -Name DevOverrideEnable -Value 1 -Type DWord
        Register-Continue (Join-Path $setup 'Install.ps1')
        Restart-Computer; return
    }
    Complete-Setup $state
} catch {
    $message = $_.Exception.Message
    if ($state) {
        $undo = Undo-All (Read-State)
        if ($undo.Problems.Count) { $message += "`n" + (T '元に戻せなかった項目（Uninstall.ps1 を実行してください）: ' 'Not undone (run Uninstall.ps1): ') + ($undo.Problems -join '; ') }
        else { Remove-Item -LiteralPath $script:HomeFolder -Recurse -Force -ErrorAction SilentlyContinue; $message += "`n" + (T '変更は元に戻しました。' 'The changes were undone.') }
        if ($undo.Restart) { $message += ' ' + (T 'PC を再起動すると完全に元に戻ります。' 'Restart the PC to complete this.') }
    }
    Stop-Setup $message
}
