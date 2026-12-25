# EdgeRevived installer (experimental)

[日本語](README_JA.md)

Installs the original EdgeHTML browser from Windows 10 version 1507 (build 10240) next to the current Edge on Windows 11.

**Status: works with a Japanese ISO on Windows build 26300** (page display, links, tabs, closing and reopening). An earlier version also worked on a second PC, including the restart. Other Windows builds and ISO languages may not work.

> This browser is from 2015 and gets no security updates. Do not sign in or enter personal data with it.

## You need

- Windows 11 x64, an administrator account, Smart App Control off
- Your own Windows 10 version 1507 (build 10240.16384) x64 ISO. This repository contains no Microsoft files and cannot provide one. The ISO language becomes the browser language.
- Internet access for Microsoft's SDK Build Tools (about 21 MB from nuget.org), or `-ToolFolder` with an installed Windows SDK

## Install

Put the ISO in the same folder as `Install.ps1`. Any file name works: the script looks at the content. Then run this in that folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\Install.ps1
```

The script opens the ISO read-only with DISM, copies the needed files, corrects five of them on your PC, and builds and signs a package there.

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

- Typing into web pages and the developer tools console does not work.
- Developer tools: the Network tab reports a start error and the Memory tab is blank.
- Clicking the page of a background window does not bring it to the front. Click a tab or the top bar instead.
- Many current sites do not display fully. HTTPS pages can be slow.

To change to a newer version of this installer, run `Uninstall.ps1` first. That removes favorites and history.

[How the port works](../docs/technical-overview.md)

## For developers

`dev/make_patches.py` compiles `src/VisualBridge.c` and writes `patches.json` (positions and new bytes only). `dev/Test-Patches.ps1` and `dev/Test-Scripts.ps1` are checks that change nothing on the PC.
