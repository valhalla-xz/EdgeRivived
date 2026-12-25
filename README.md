# EdgeRevived

[日本語](README_JA.md)

**Runs the original 2015 Microsoft Edge, with its EdgeHTML engine, on Windows 11.**

This is the real `MicrosoftEdge.exe` from Windows 10 version 1507. It is not Chromium-based Edge, a WebView, a virtual machine or a rewrite. The repository contains no Microsoft files: you supply your own Windows 10 ISO, and the installer builds the package on your PC.

> **v0.5.0-alpha (.107) reduces page isolation.** Web pages run in the browser’s AppContainer. A compromised page process could access resources available to the browser that a separate child container would restrict. This 2015 engine receives no security fixes. Use trusted local test pages only. Avoid sign-ins, personal data and untrusted sites.

The download contains .107. English and Japanese page input and F12 console typing worked on the test PC. The experimental .108 build uses child containers and showed intermittent typing failures.

## Status

| | |
| --- | --- |
| Works | Starting, closing and reopening, local and external pages, scrolling, links, tabs, developer tools (partly) |
| Known problems | Ctrl+Space did not switch the IME. In the developer tools, the Network tab reports a start error and the Memory tab is blank. A click on the page does not bring a background window to the front (a click on a tab or the top bar does). Many current sites do not display fully. |
| Chromium Edge coexistence | Both the original EdgeHTML browser and Chromium-based Edge were open at the same time on Windows 11 build 26300.10253. |
| Tested | Windows 11 build 26300.10253 with a Japanese ISO. An earlier version also ran on a second PC. |

## Try it

See the [installer README](installer/README.md) for the requirements, every change made to the PC, and how to undo it.

## How it works

Windows 11 still has most of what the 2015 browser needs, but some private interfaces have changed. The installer keeps the matching 2015 libraries private to the package and corrects six files: a missing argument, shifted functions, moved function numbers, a changed identifier, the connection between old and new graphics, and the handling of clicks.

The [technical overview](docs/technical-overview.md) explains every correction.

## Screenshots

![WhatIsMyBrowser results in the original EdgeHTML browser and Chromium-based Edge](docs/images/edgehtml-browser-detection-coexistence.png)

*WhatIsMyBrowser identifies the original EdgeHTML instance as Edge on Windows 10 and Chromium-based Edge as Edge 159 on Windows 11. Both were open on the same Windows 11 build 26300.10253 system. This documents the tested coexistence, not a recommendation to browse external sites with this outdated browser.*

![EdgeHTML RTM browser window displaying its start page](docs/images/edgehtml-start-page.jpeg)

*The original browser window and start page are visible on Windows 11.*

![EdgeHTML RTM browser window displaying Reading View settings and app information](docs/images/edgehtml-reading-settings.jpeg)

*The Reading View settings and EdgeHTML RTM Broker Test app information are visible.*

## Documents

- [Technical overview](docs/technical-overview.md): how the port works
- [Research report](docs/research-report.md): results, corrected conclusions and limits
- [Open problems](next-diagnostic.md): what to look at next
- [Development history](docs/development-history.md): the long investigation log

## What is not here

Microsoft programs, files extracted from Windows, packages, certificates, and raw traces or dumps.

## License

See [LICENSE](LICENSE). The license applies to original project documentation and does not grant rights to Microsoft software or other third-party material.
