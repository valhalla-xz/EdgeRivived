# Dot-source this file. Windows PowerShell 5.1.
if (-not ('EdgeRevived.Patcher' -as [type])) { Add-Type -Path (Join-Path $PSScriptRoot 'Patcher.cs') }
if (-not ('EdgeRevived.Exports' -as [type])) {
    Add-Type -TypeDefinition @'
using System; using System.IO; using System.Text;
namespace EdgeRevived { public static class Exports {
    // Ordinal of a named export, read from the file without loading it. 0 if absent.
    public static int Ordinal(string path, string name) {
        var d = File.ReadAllBytes(path); Func<int, int> u = o => BitConverter.ToInt32(d, o);
        int pe = u(60), n = BitConverter.ToUInt16(d, pe + 6), t = pe + 24 + BitConverter.ToUInt16(d, pe + 20);
        Func<int, int> at = r => { for (int i = 0; i < n; i++) { int o = t + 40 * i, va = u(o + 12); if (r >= va && r < va + u(o + 16)) return u(o + 20) + r - va; } throw new InvalidDataException(path); };
        int e = at(u(pe + 24 + 112)), names = at(u(e + 32)), ords = at(u(e + 36));
        for (int i = 0; i < u(e + 24); i++) {
            int s = at(u(names + 4 * i)), z = s; while (d[z] != 0) z++;
            if (Encoding.ASCII.GetString(d, s, z - s) == name) return u(e + 16) + BitConverter.ToUInt16(d, ords + 2 * i);
        }
        return 0;
    } } }
'@
}
# Ordinal-only imports of the 2015 files. The numbers differ between Windows builds, so they are read from this PC.
$script:HostOrdinals = @(
    @{ File = 'eModel.dll'; Rva = '0x2ec370'; Dll = 'windows.storage.dll'; Name = 'ILFindLastID' },
    @{ File = 'eModel.dll'; Rva = '0x42fd20'; Dll = 'windows.storage.dll'; Name = 'ILFindLastID' },
    @{ File = 'eModel.dll'; Rva = '0x42b318'; Dll = 'dcomp.dll'; Name = 'DCompositionCreateDevice2' },
    @{ File = 'F12AppFrame2.dll'; Rva = '0x31680'; Dll = 'dcomp.dll'; Name = 'DCompositionCreateDevice2' },
    @{ File = 'F12AppFrame2.dll'; Rva = '0x40ce0'; Dll = 'dcomp.dll'; Name = 'DCompositionCreateDevice2' })
# Private title bar interface: same method positions, new identifier. Without it Windows treats the whole tab row as a drag area.
$script:TitleBarIid = @{ Rva = '0x323258'; Old = 'a3aa412f-d204-4295-b7c9-42792a159251'; New = '6e470d39-e79f-453c-92ef-6310edefd440' }
function Test-FileHasGuid([string]$Path, [guid]$Id) {
    $l = [Text.Encoding]::GetEncoding(28591); $l.GetString([IO.File]::ReadAllBytes($Path)).IndexOf($l.GetString($Id.ToByteArray()), [StringComparison]::Ordinal) -ge 0
}
function Get-HostEdits([string]$File) {
    if ($File -eq 'MicrosoftEdge.exe') {
        $dll = Join-Path $env:WINDIR 'System32\twinapi.appcore.dll'
        if (Test-FileHasGuid $dll $script:TitleBarIid.New) { New-Object EdgeRevived.Edit -Property @{ Rva = [Convert]::ToUInt32($script:TitleBarIid.Rva, 16); Bytes = ([guid]$script:TitleBarIid.New).ToByteArray() } }
        elseif (-not (Test-FileHasGuid $dll $script:TitleBarIid.Old)) { Write-Warning 'Tabs may not respond to the mouse on this Windows build.' }
    }
    foreach ($o in $script:HostOrdinals | Where-Object { $_.File -eq $File }) {
        $n = [EdgeRevived.Exports]::Ordinal((Join-Path $env:WINDIR "System32\$($o.Dll)"), $o.Name)
        if ($n -le 0 -or $n -gt 0xffff) { throw "$($o.Dll) on this PC has no $($o.Name). This Windows build is not supported." }
        New-Object EdgeRevived.Edit -Property @{ Rva = [Convert]::ToUInt32($o.Rva, 16); Bytes = [BitConverter]::GetBytes([uint16]$n) }
    }
}
function Convert-RtmFile([string]$Source, [string]$Destination, $Spec) {
    $u = { param($s) [Convert]::ToUInt32($s, 16) }
    $edits = @($Spec.edits | ForEach-Object { New-Object EdgeRevived.Edit -Property @{ Rva = (& $u $_.rva); Bytes = [EdgeRevived.Patcher]::Hex($_.bytes) } })
    $edits += @(Get-HostEdits (Split-Path $Source -Leaf))
    $code = $null; $fn = [uint32[]]@(); $cn = ''; $cr = 0; $dn = ''; $dr = 0; $ds = 0
    if ($Spec.codeSection) {
        $cn = $Spec.codeSection.name; $cr = & $u $Spec.codeSection.rva; $code = [EdgeRevived.Patcher]::Hex($Spec.codeSection.bytes)
        $fn = [uint32[]]@(foreach ($t in $Spec.codeSection.functions) { foreach ($v in $t) { & $u $v } })
    }
    if ($Spec.dataSection) { $dn = $Spec.dataSection.name; $dr = & $u $Spec.dataSection.rva; $ds = $Spec.dataSection.size }
    [IO.File]::WriteAllBytes($Destination, [EdgeRevived.Patcher]::Apply([IO.File]::ReadAllBytes($Source), $Spec.sha256, [EdgeRevived.Edit[]]$edits, $cn, $cr, $code, $fn, $dn, $dr, $ds))
}
