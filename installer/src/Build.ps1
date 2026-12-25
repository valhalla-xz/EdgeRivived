# Dot-source this file. Builds the package from the user's own Windows 10 build 10240 files. Changes nothing outside -Work.
. (Join-Path $PSScriptRoot 'Patch.ps1')
$script:AppFolder = 'SystemApps\Microsoft.MicrosoftEdge_8wekyb3d8bbwe'
$script:PackageName = 'Microsoft.MicrosoftEdge'      # the 2015 resource index only matches this name
$script:PackageVersion = '44.10240.16384.107'

if (-not ('EdgeRevived.Identity' -as [type])) {
    Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.Security.Cryptography; using System.Security.Principal; using System.Text;
namespace EdgeRevived { public static class Identity {
    [DllImport("userenv.dll", CharSet = CharSet.Unicode)] static extern int DeriveAppContainerSidFromAppContainerName(string name, out IntPtr sid);
    [DllImport("advapi32.dll")] static extern IntPtr FreeSid(IntPtr sid);
    public static string PackageSid(string family) {
        IntPtr p; int hr = DeriveAppContainerSidFromAppContainerName(family, out p); if (hr != 0) Marshal.ThrowExceptionForHR(hr);
        try { return new SecurityIdentifier(p).Value; } finally { FreeSid(p); }
    }
    public static string FamilyName(string name, string publisher) {
        byte[] h; using (var s = SHA256.Create()) h = s.ComputeHash(Encoding.Unicode.GetBytes(publisher));
        var bits = new StringBuilder(); for (int i = 0; i < 8; i++) bits.Append(Convert.ToString(h[i], 2).PadLeft(8, '0')); bits.Append('0');
        var r = new StringBuilder(name + "_"); for (int i = 0; i < 65; i += 5) r.Append("0123456789abcdefghjkmnpqrstvwxyz"[Convert.ToInt32(bits.ToString(i, 5), 2)]);
        return r.ToString();
    } } }
'@
}

function Invoke-Tool([string]$Exe, [string[]]$Arguments) {
    $ErrorActionPreference = 'Continue'   # native error output is reported below, not thrown line by line
    $out = & $Exe @Arguments 2>&1
    if ($LASTEXITCODE -ne 0) { throw "$(Split-Path $Exe -Leaf) failed ($LASTEXITCODE):`n$(($out | Select-Object -Last 8) -join "`n")" }
}

function Get-RtmLanguage([string]$RtmWindows) {
    $pri = @(Get-ChildItem -LiteralPath (Join-Path $RtmWindows "$script:AppFolder\pris") -Filter 'resources.*.pri' | ForEach-Object { $_.Name -replace '^resources\.(.+)\.pri$', '$1' })
    if ($pri.Count -ne 1) { throw "Expected one display language in the ISO, found: $($pri -join ', ')" }
    $pri[0]
}

function New-Manifest([string]$Source, [string]$Destination, [string]$Publisher, [string]$Language, [string]$UserSid, [string]$PackageSid) {
    $f = 'http://schemas.microsoft.com/appx/manifest/foundation/windows10'; $com = 'http://schemas.microsoft.com/appx/manifest/com/windows10'; $com4 = "$com/4"
    [xml]$x = Get-Content -LiteralPath $Source -Raw -Encoding UTF8
    $ns = New-Object Xml.XmlNamespaceManager $x.NameTable
    $ns.AddNamespace('f', $f); $ns.AddNamespace('uap', 'http://schemas.microsoft.com/appx/manifest/uap/windows10')
    $one = { param($p) $n = $x.SelectSingleNode($p, $ns); if (-not $n) { throw "Manifest has no $p" }; $n }
    $id = & $one '/f:Package/f:Identity'
    $id.SetAttribute('Name', $script:PackageName); $id.SetAttribute('Publisher', $Publisher); $id.SetAttribute('Version', $script:PackageVersion)
    (& $one '/f:Package/f:Properties/f:DisplayName').InnerText = 'EdgeRevived (EdgeHTML 12) local test'
    (& $one '/f:Package/f:Properties/f:PublisherDisplayName').InnerText = 'EdgeRevived local build'
    (& $one '/f:Package/f:Dependencies/f:TargetDeviceFamily').SetAttribute('MaxVersionTested', "10.0.$([Environment]::OSVersion.Version.Build).0")
    (& $one '/f:Package/f:Resources/f:Resource').SetAttribute('Language', $Language)
    $app = & $one '/f:Package/f:Applications/f:Application'
    # No link, file type or service registration: the current default browser stays in charge.
    [void]$app.RemoveChild((& $one '/f:Package/f:Applications/f:Application/f:Extensions'))
    $splash = $app.SelectSingleNode('uap:VisualElements/uap:SplashScreen', $ns); if ($splash) { [void]$splash.ParentNode.RemoveChild($splash) }
    # Second application: the 2015 BrowserBroker, as a COM server only this user and this package may start.
    $b = $app.CloneNode($true); $b.SetAttribute('Id', 'BrowserBrokerServer'); $b.SetAttribute('Executable', 'BrowserBroker\browser_broker.exe'); $b.SetAttribute('EntryPoint', 'Windows.FullTrustApplication')
    $vis = $b.SelectSingleNode('uap:VisualElements', $ns); $vis.SetAttribute('DisplayName', 'EdgeRevived BrowserBroker'); $vis.SetAttribute('Description', 'EdgeRevived BrowserBroker'); $vis.SetAttribute('AppListEntry', 'none')
    $acl = "O:SYG:SYD:(A;;0XB;;;$UserSid)(A;;0XB;;;$PackageSid)S:(ML;;NX;;;LW)"
    $frag = $x.CreateDocumentFragment()
    $frag.InnerXml = @"
<Extensions xmlns="$f" xmlns:com="$com"><com:Extension Category="windows.comInterface"><com:ComInterface><com:ProxyStub Id="A4A1A128-768F-41E0-BF75-E4FDDD701CBA" Path="BrowserBroker\ieproxy.dll"/><com:Interface Id="2DCC0BD5-890B-401C-9801-23B043FF491A" ProxyStubClsid="A4A1A128-768F-41E0-BF75-E4FDDD701CBA"/></com:ComInterface></com:Extension><Extension Category="windows.comServer" xmlns="$com4"><ComServer><ExeServer Executable="BrowserBroker\browser_broker.exe" DisplayName="EdgeRevived BrowserBroker" LaunchAndActivationPermission="$acl"><Class Id="0002DF02-0000-0000-C000-000000000046" DisplayName="EdgeRevived BrowserBroker"/></ExeServer></ComServer></Extension></Extensions>
"@
    [void]$b.AppendChild($frag); [void]$app.ParentNode.AppendChild($b)
    $x.DocumentElement.SetAttribute('xmlns:com', $com); $x.DocumentElement.SetAttribute('xmlns:com4', $com4)
    $x.DocumentElement.SetAttribute('IgnorableNamespaces', "$($x.DocumentElement.GetAttribute('IgnorableNamespaces')) com com4")
    $caps = & $one '/f:Package/f:Capabilities'
    foreach ($c in @($caps.ChildNodes)) { if ($c.NodeType -eq 'Element' -and $c.GetAttribute('Name') -in 'extendedExecutionBackgroundAudio', 'extendedExecutionUnconstrained', 'packageQuery', 'liveIdService', 'cortanaSettings') { [void]$caps.RemoveChild($c) } }
    $full = $x.CreateElement('rescap', 'Capability', 'http://schemas.microsoft.com/appx/manifest/foundation/windows10/restrictedcapabilities'); $full.SetAttribute('Name', 'runFullTrust')
    $after = $caps.ChildNodes | Where-Object { $_.NodeType -eq 'Element' -and $_.LocalName -eq 'Capability' -and $_.NamespaceURI -eq $f } | Select-Object -Last 1
    [void]$caps.InsertAfter($full, $after)
    $x.Save($Destination)
}

function New-ResourceIndex([string]$App, [string]$Language, [string]$Destination, [string]$Work, [string]$MakePri) {
    $in = Join-Path $Work 'pri'; New-Item -ItemType Directory -Path $in -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $App 'resources.pri') -Destination $in
    Copy-Item -LiteralPath (Join-Path $App "pris\resources.$Language.pri") -Destination $in
    $config = Join-Path $Work 'priconfig.xml'
    $defaults = '<default><qualifier name="Language" value="' + $Language + '"/><qualifier name="Contrast" value="standard"/><qualifier name="Scale" value="100"/><qualifier name="HomeRegion" value="001"/><qualifier name="TargetSize" value="256"/><qualifier name="LayoutDirection" value="LTR"/><qualifier name="Theme" value="dark"/><qualifier name="AlternateForm" value=""/><qualifier name="DXFeatureLevel" value="DX9"/><qualifier name="Configuration" value=""/><qualifier name="DeviceFamily" value="Universal"/><qualifier name="Custom" value=""/></default>'
    Set-Content -LiteralPath $config -Encoding UTF8 -Value @"
<?xml version="1.0" encoding="utf-8"?>
<resources targetOsVersion="10.0.0" majorVersion="1">$(foreach ($file in 'resources.pri', "resources.$Language.pri") { "<index root=`"\`" startIndexAt=`"$file`">$defaults<indexer-config type=`"PRI`"/></index>" })</resources>
"@
    Invoke-Tool $MakePri @('new', '/pr', $in, '/cf', $config, '/of', $Destination, '/in', $script:PackageName, '/o')
    if ((Get-Item -LiteralPath $Destination).Length -lt 100KB) { throw 'The resource index came out incomplete.' }
}

# Returns the unsigned package, the folder with the DLLs for Application.Local, and the identity.
function New-EdgePackage([string]$RtmWindows, [string]$Work, [string]$ToolFolder, [string]$Publisher, [string]$UserSid) {
    $app = Join-Path $RtmWindows $script:AppFolder; $sys = Join-Path $RtmWindows 'System32'
    $exe = Join-Path $app 'MicrosoftEdge.exe'
    if (-not (Test-Path -LiteralPath $exe)) { throw 'The original Edge is not in this Windows image.' }
    if (Test-Path -LiteralPath $Work) { throw "Work folder already exists: $Work" }
    $spec = (Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\patches.json') -Raw | ConvertFrom-Json).files
    foreach ($p in $spec.PSObject.Properties) {   # before copying anything
        if ((Get-FileHash -LiteralPath (Join-Path $RtmWindows $p.Value.file) -Algorithm SHA256).Hash -ne $p.Value.sha256) { throw "$($p.Name) is not from Windows 10 version 1507, build 10240.16384, x64. Use that ISO." }
    }
    $lang = Get-RtmLanguage $RtmWindows
    $payload = Join-Path $Work 'payload'; $local = Join-Path $Work 'Application.Local'; $broker = Join-Path $payload 'BrowserBroker'
    New-Item -ItemType Directory -Path $payload, $local, "$broker\browser_broker.exe.local", "$payload\RTMFilter" -Force | Out-Null
    foreach ($i in Get-ChildItem -LiteralPath $app -Force) {
        if ($i.Name -notin 'pris', 'AppxBlockMap.xml', 'AppxManifest.xml', 'AppxSignature.p7x', 'Application.manifest', 'resources.pri', 'eModel.dll', 'MicrosoftEdge.exe', 'microsoft.system.package.metadata') { Copy-Item -LiteralPath $i.FullName -Destination $payload -Recurse }
    }
    Copy-Item -LiteralPath "$app\MicrosoftEdgeCP.exe" -Destination "$payload\EdgeRevivedPage.exe"   # the page process runs under this name, see dev/make_patches.py
    Copy-Item -LiteralPath "$sys\edgehtml.dll", "$sys\WinMetadata\Windows.UI.Xaml.winmd" -Destination $payload
    foreach ($n in 'BrokerLib.dll', 'browcli.dll', 'browser.dll', 'BrowserSettingSync.dll', 'browser_broker.exe', 'browseui.dll', 'crypt32.dll', 'ieproxy.dll', 'iertutil.dll', 'mpr.dll', 'oleaut32.dll', 'urlmon.dll', 'wininet.dll', 'xmllite.dll') { Copy-Item -LiteralPath "$sys\$n" -Destination $broker }
    Copy-Item -LiteralPath "$sys\ieapfltr.dll" -Destination "$payload\RTMFilter"
    foreach ($n in 'urlmon.dll', 'ieapfltr.dll', 'Chakra.dll', 'F12\F12Platform2.dll', 'F12\F12Script2.dll', 'F12\F12Tab2.dll', 'F12\DiagnosticsTap.dll') { Copy-Item -LiteralPath "$sys\$n" -Destination $local }
    # Texts are in separate language files that must sit beside their DLL. Windows 11 has none for F12Script2.dll, which leaves the developer tools without any text.
    New-Item -ItemType Directory -Path "$payload\$lang", "$local\$lang" -Force | Out-Null
    Copy-Item -LiteralPath "$sys\$lang\edgehtml.dll.mui" -Destination "$payload\$lang"
    foreach ($n in "$lang\iertutil.dll.mui", "$lang\urlmon.dll.mui", "F12\$lang\F12Platform2.dll.mui", "F12\$lang\F12Script2.dll.mui") { Copy-Item -LiteralPath "$sys\$n" -Destination "$local\$lang" }
    Get-ChildItem -LiteralPath $payload, $local -Recurse -File | ForEach-Object { $_.IsReadOnly = $false }

    Convert-RtmFile $exe "$payload\MicrosoftEdge.exe" $spec.'MicrosoftEdge.exe'
    Convert-RtmFile "$app\eModel.dll" "$payload\eModel.dll" $spec.'eModel.dll'
    Convert-RtmFile "$app\F12AppFrame2.dll" "$payload\F12AppFrame2.dll" $spec.'F12AppFrame2.dll'
    Convert-RtmFile "$sys\edgehtml.dll" "$payload\edgehtml.dll" $spec.'edgehtml.dll'
    Convert-RtmFile "$sys\iertutil.dll" "$local\iertutil.dll" $spec.'iertutil.dll'
    Convert-RtmFile "$sys\browserbroker.dll" "$broker\browserbroker.dll" $spec.'browserbroker.dll'
    foreach ($d in "$broker\browser_broker.exe.local", $local) { Copy-Item -LiteralPath "$broker\browserbroker.dll" -Destination $d }

    # The common controls dependency cannot be resolved for a packaged copy: drop that one element.
    [xml]$m = Get-Content -LiteralPath "$app\Application.manifest" -Raw
    foreach ($d in @($m.DocumentElement.ChildNodes | Where-Object { $_.LocalName -eq 'dependency' })) { [void]$m.DocumentElement.RemoveChild($d) }
    $m.Save("$payload\Application.manifest")
    New-ResourceIndex $app $lang "$payload\resources.pri" $Work (Join-Path $ToolFolder 'makepri.exe')
    $family = [EdgeRevived.Identity]::FamilyName($script:PackageName, $Publisher); $sid = [EdgeRevived.Identity]::PackageSid($family)
    New-Manifest "$app\AppxManifest.xml" "$payload\AppxManifest.xml" $Publisher $lang $UserSid $sid
    $msix = Join-Path $Work 'EdgeRevived.msix'
    Invoke-Tool (Join-Path $ToolFolder 'makeappx.exe') @('pack', '/d', $payload, '/p', $msix, '/o')
    [pscustomobject]@{ Package = $msix; Local = $local; Family = $family; PackageSid = $sid; Language = $lang; Version = $script:PackageVersion; Name = $script:PackageName }
}
