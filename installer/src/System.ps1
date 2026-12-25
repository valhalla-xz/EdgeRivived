# Dot-source this file. Every machine change made by the installer is here, next to the code that undoes it.
$script:HomeFolder = Join-Path $env:ProgramData 'EdgeRevived'
$script:StatePath = Join-Path $script:HomeFolder 'state.json'
$script:TaskName = 'EdgeRevived-ContinueSetup'
$script:Publisher = 'CN=EdgeRevived Local Build'
$script:IfeoKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options'
$script:DumpRoot = 'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps'
$script:Programs = 'MicrosoftEdge.exe', 'MicrosoftEdgeCP.exe', 'EdgeRevivedPage.exe', 'browser_broker.exe'
$script:BrokerAppId = 'SOFTWARE\Classes\AppID\{DD9C53BC-8441-4B94-BD0E-36E6E02A6D61}'

function T([string]$Ja, [string]$En) { if ((Get-UICulture).TwoLetterISOLanguageName -eq 'ja') { $Ja } else { $En } }
function Test-Admin { ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) }
function Confirm-Step([string]$Question) { (Read-Host "$Question [y/N]") -match '^\s*(y|yes)\s*$' }

if (-not ('EdgeRevived.Backup' -as [type])) {
    Add-Type -TypeDefinition @'
using System; using System.ComponentModel; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
namespace EdgeRevived { public static class Backup {
    [StructLayout(LayoutKind.Sequential, Pack = 4)] struct Tp { public uint Count; public long Luid; public uint Attributes; }
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool OpenProcessToken(IntPtr p, uint access, out IntPtr t);
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool LookupPrivilegeValue(string s, string n, out long luid);
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool AdjustTokenPrivileges(IntPtr t, bool all, ref Tp n, uint len, IntPtr prev, IntPtr ret);
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode)] static extern int RegCreateKeyEx(UIntPtr root, string key, int r, string cls, uint options, uint access, IntPtr sa, out SafeRegistryHandle h, out uint disposition);
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode)] static extern int RegSetValueEx(SafeRegistryHandle h, string name, int r, uint type, byte[] data, int size);
    static void Privilege(string name, bool on) {
        IntPtr t; if (!OpenProcessToken(GetCurrentProcess(), 0x28, out t)) throw new Win32Exception();
        try {
            var p = new Tp { Count = 1, Attributes = on ? 2u : 0u }; long l; if (!LookupPrivilegeValue(null, name, out l)) throw new Win32Exception(); p.Luid = l;
            AdjustTokenPrivileges(t, false, ref p, 0, IntPtr.Zero, IntPtr.Zero); int e = Marshal.GetLastWin32Error(); if (e != 0) throw new Win32Exception(e);
        } finally { CloseHandle(t); }
    }
    // Writes one binary value in an existing HKLM key with the restore privilege. Owner and access list of the key stay as they are.
    public static void SetBinary(string key, string name, byte[] data) {
        Privilege("SeBackupPrivilege", true); Privilege("SeRestorePrivilege", true);
        try {
            SafeRegistryHandle h; uint d; int e = RegCreateKeyEx((UIntPtr)0x80000002u, key, 0, null, 4, 0x20106, IntPtr.Zero, out h, out d); if (e != 0) throw new Win32Exception(e);
            using (h) { if (d != 2) throw new InvalidOperationException("The registry key did not exist: " + key); e = RegSetValueEx(h, name, 0, 3, data, data.Length); if (e != 0) throw new Win32Exception(e); }
        } finally { Privilege("SeRestorePrivilege", false); Privilege("SeBackupPrivilege", false); }
    } } }
'@
}

# ---- installer folder and state
function New-ProtectedFolder([string]$Path) {
    # Setup continues elevated after a restart, so only administrators may be able to change these files.
    if (Test-Path -LiteralPath $Path) {
        $o = (Get-Acl -LiteralPath $Path).GetOwner([Security.Principal.SecurityIdentifier]).Value
        if ($o -notin 'S-1-5-32-544', 'S-1-5-18') { throw "$Path already exists and was not made by this installer. Look at it and remove it first." }
    } else { New-Item -ItemType Directory -Path $Path | Out-Null }
    $acl = New-Object Security.AccessControl.DirectorySecurity
    $acl.SetSecurityDescriptorSddlForm('O:BAG:BAD:PAI(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)(A;OICI;0x1200a9;;;BU)')
    Set-Acl -LiteralPath $Path -AclObject $acl
}
function Save-State($State) { $State | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $script:StatePath -Encoding UTF8 }
function Read-State { if (Test-Path -LiteralPath $script:StatePath) { Get-Content -LiteralPath $script:StatePath -Raw -Encoding UTF8 | ConvertFrom-Json } }

# ---- machine-wide loader setting (needs a restart)
function Get-DevOverride { (Get-ItemProperty -LiteralPath $script:IfeoKey -Name DevOverrideEnable -ErrorAction SilentlyContinue).DevOverrideEnable }
function Undo-DevOverride($State) {   # returns true if a restart is needed
    if (-not $State.DevOverrideSet) { return $false }
    if ($null -eq $State.DevOverrideBefore) { Remove-ItemProperty -LiteralPath $script:IfeoKey -Name DevOverrideEnable -ErrorAction SilentlyContinue }
    else { Set-ItemProperty -LiteralPath $script:IfeoKey -Name DevOverrideEnable -Value ([int]$State.DevOverrideBefore) -Type DWord }
    $true
}

# ---- continue after the restart
function Register-Continue([string]$Script) {
    $u = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $a = New-ScheduledTaskAction -Execute "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$Script`" -Continue"
    $s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 1)
    $p = New-ScheduledTaskPrincipal -UserId $u -LogonType Interactive -RunLevel Highest
    Register-ScheduledTask -TaskName $script:TaskName -Action $a -Trigger (New-ScheduledTaskTrigger -AtLogOn -User $u) -Settings $s -Principal $p -Force | Out-Null
}
function Unregister-Continue { if (Get-ScheduledTask -TaskName $script:TaskName -ErrorAction SilentlyContinue) { Unregister-ScheduledTask -TaskName $script:TaskName -Confirm:$false } }

# ---- permission to start the 2015 BrowserBroker: one entry for this package only
function Get-BrokerPermission {
    $r = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
    try {
        $k = $r.OpenSubKey($script:BrokerAppId); if (-not $k) { throw 'This Windows has no BrowserBroker registration. It is not supported.' }
        try { $v = $k.GetValue('LaunchPermission'); if (-not $v) { throw 'The BrowserBroker registration has no LaunchPermission. It is not supported.' }; return , [byte[]]$v } finally { $k.Dispose() }
    } finally { $r.Dispose() }
}
function Edit-BrokerPermission([byte[]]$Bytes, [string]$PackageSid, [switch]$Remove) {
    $sd = New-Object Security.AccessControl.RawSecurityDescriptor $Bytes, 0; $acl = $sd.DiscretionaryAcl
    for ($i = $acl.Count - 1; $i -ge 0; $i--) { if ($acl[$i].SecurityIdentifier.Value -eq $PackageSid) { if ($Remove) { $acl.RemoveAce($i) } else { return , $Bytes } } }
    if (-not $Remove) { $acl.InsertAce($acl.Count, (New-Object Security.AccessControl.CommonAce 'None', 'AccessAllowed', 0x0B, (New-Object Security.Principal.SecurityIdentifier $PackageSid), $false, $null)) }
    $out = New-Object byte[] $sd.BinaryLength; $sd.GetBinaryForm($out, 0); return , $out
}
function Set-BrokerPermission([byte[]]$Bytes) {
    [EdgeRevived.Backup]::SetBinary($script:BrokerAppId, 'LaunchPermission', $Bytes)
    if ([Convert]::ToBase64String((Get-BrokerPermission)) -ne [Convert]::ToBase64String($Bytes)) { throw 'The BrowserBroker permission was not written correctly.' }
}
function Undo-BrokerPermission($State) {
    if (-not $State.BrokerBefore) { return }
    $now = Get-BrokerPermission
    # Unchanged since the installation: put back the exact old bytes. Otherwise take out only this package's entry.
    if ([Convert]::ToBase64String($now) -eq $State.BrokerAfter) { Set-BrokerPermission ([Convert]::FromBase64String($State.BrokerBefore)) }
    else { Set-BrokerPermission (Edit-BrokerPermission $now $State.PackageSid -Remove) }
}

# ---- private DLL folder inside the installed package
function Copy-ApplicationLocal([string]$From, [string]$InstallLocation) {
    $meta = Join-Path $InstallLocation 'microsoft.system.package.metadata'
    if (-not (Test-Path -LiteralPath $meta)) { throw 'The installed package has no metadata folder.' }
    $to = Join-Path $meta 'Application.Local'
    & "$env:WINDIR\System32\robocopy.exe" $From $to /E /B /COPY:DT /R:1 /W:1 /NP /NJH /NJS /NDL /NFL | Out-Null   # /B: no owner or permission change
    if ($LASTEXITCODE -ge 8) { throw "Copying the private DLLs failed ($LASTEXITCODE)." }
    foreach ($f in Get-ChildItem -LiteralPath $From -File -Recurse) { if ((Get-FileHash -LiteralPath $f.FullName).Hash -ne (Get-FileHash -LiteralPath (Join-Path $to $f.FullName.Substring($From.TrimEnd('\').Length + 1))).Hash) { throw "Private DLL differs after copying: $($f.Name)" } }
}

# ---- crash dumps, kept on this PC only. Returns the program names that were set up here.
function Enable-CrashDumps([string]$Folder) {
    New-Item -ItemType Directory -Path $Folder -Force | Out-Null
    foreach ($p in $script:Programs) {
        $k = Join-Path $script:DumpRoot $p; if (Test-Path -LiteralPath $k) { continue }
        New-Item -Path $k -Force | Out-Null
        New-ItemProperty -LiteralPath $k -Name DumpFolder -PropertyType ExpandString -Value $Folder | Out-Null
        New-ItemProperty -LiteralPath $k -Name DumpType -PropertyType DWord -Value 1 | Out-Null
        New-ItemProperty -LiteralPath $k -Name DumpCount -PropertyType DWord -Value 5 | Out-Null
        $p
    }
}

# ---- everything, in reverse order. Goes on after an error; returns the problems and whether a restart is needed.
function Undo-All($State) {
    $problems = New-Object Collections.Generic.List[string]; $restart = $false
    $steps = [ordered]@{
        'scheduled task' = { Unregister-Continue }
        'package' = { Get-AppxPackage -Name 'Microsoft.MicrosoftEdge' | Where-Object { $_.Publisher -eq $script:Publisher } | ForEach-Object { Remove-AppxPackage -Package $_.PackageFullName -ErrorAction Stop } }
        'broker permission' = { if ($State) { Undo-BrokerPermission $State } }
        'crash dump setting' = { if ($State) { foreach ($p in @($State.DumpKeys)) { $k = Join-Path $script:DumpRoot "$p"; if ($p -and (Test-Path -LiteralPath $k)) { Remove-Item -LiteralPath $k -Recurse -ErrorAction Stop } } } }
        'certificate' = { if ($State -and $State.Thumbprint) { foreach ($s in 'LocalMachine\TrustedPeople', 'CurrentUser\My') { Get-ChildItem "Cert:\$s" | Where-Object { $_.Thumbprint -eq $State.Thumbprint } | Remove-Item -ErrorAction Stop } } }
    }
    foreach ($n in $steps.Keys) { try { . $steps[$n] | Out-Null } catch { $problems.Add("$n`: $($_.Exception.Message)") } }
    try { if ($State) { $restart = Undo-DevOverride $State } } catch { $problems.Add("loader setting: $($_.Exception.Message)") }
    [pscustomobject]@{ Problems = $problems; Restart = [bool]$restart }
}
