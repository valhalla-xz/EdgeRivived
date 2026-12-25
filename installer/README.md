# EdgeRevived installer (experimental)

[日本語](README_JA.md)

Installs the original EdgeHTML browser from Windows 10 version 1507 (build 10240) next to the current Edge on Windows 11.

Build .107 was tested on one PC running Windows build 26300 with Japanese installation media. The second PC ran an earlier build.

> **v0.5.0-alpha (.107) reduces page isolation.** Web pages run in the browser’s AppContainer. A compromised page process could access resources available to the browser that a separate child container would restrict. This 2015 engine receives no security fixes. Use trusted local test pages only. Avoid sign-ins, personal data and untrusted sites.

The download contains .107. English and Japanese page input and F12 console typing worked on the test PC. The experimental .108 build uses child containers and showed intermittent typing failures.

## You need

- Windows 11 x64, an administrator account, Smart App Control off
- Your own Windows 10 version 1507 (build 10240.16384) x64 ISO. This repository contains no Microsoft files and cannot provide one. The ISO language becomes the browser language.
- Internet access for Microsoft's SDK Build Tools (about 21 MB from nuget.org), or `-ToolFolder` with an installed Windows SDK

## Install

Put the ISO in the same folder as `Install.ps1`. Any file name works: the script looks at the content. Then run this in that folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\Install.ps1
```

The script opens the ISO read-only with DISM, copies the needed files, corrects six of them on your PC, and builds and signs a package there.

## What it changes on the PC

1. Trusts one certificate made on your PC (Local Computer, Trusted People). The private key is deleted right after signing.
2. Turns on `DevOverrideEnable`. This is machine-wide: apps may load private DLLs, which weakens a protection against replaced DLLs. **Needs one restart**; you are asked first. A scheduled task continues setup after you sign in and removes itself.
3. Adds this package alone to the launch permission of the old Edge broker.
4. Keeps crash dumps of the old Edge on your PC only.

It does not replace system files, the current Edge, or your default browser.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\Uninstall.ps1
```

Undoes the changes above from the record made during installation. Browser data is removed; crash dumps are kept until you delete them.

## Reporting a problem

Run `Report.ps1`, read the text file it puts on the desktop, and paste it into a GitHub issue. Nothing is sent automatically. Do not attach `.dmp` files: they can contain what you browsed.

## Known problems

- Ctrl+Space did not switch the IME on the test PC. Alt + backtick worked.
- Developer tools: the Network tab reports a start error and the Memory tab is blank.
- Clicking the page of a background window does not bring it to the front. Click a tab or the top bar instead.
- Many current sites do not display fully. HTTPS pages can be slow.

To change to a newer version of this installer, run `Uninstall.ps1` first. That removes favorites and history.

[How the port works](../docs/technical-overview.md)

## For developers

`dev/make_patches.py` compiles `src/VisualBridge.c` and writes `patches.json` (positions and new bytes only). `dev/Test-Patches.ps1` and `dev/Test-Scripts.ps1` are checks that change nothing on the PC.
