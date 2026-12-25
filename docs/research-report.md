# Research report: EdgeHTML on current Windows

[日本語](research-report_JA.md)

## Release .107 and experimental build .108

**v0.5.0-alpha (.107) reduces page isolation.** Web pages run in the browser’s AppContainer. A compromised page process could access resources available to the browser that a separate child container would restrict. This 2015 engine receives no security fixes. Use trusted local test pages only. Avoid sign-ins, personal data and untrusted sites.

Build .107 initializes an attribute value when a text field receives focus. KeyBridge routes ordinary keys and IME input. English text, Japanese composition, arrow keys, PageDown and F12 console input worked on the test PC.

The local .108 experiment restored child containers for pages. One tab accepted typing and IME commits. In a fresh page process, 14 clicks produced zero keydown events. A test sender delivered abc, Tab and the committed character あ to that same form. Reselecting the tab did not restore typing. One transient process shared the browser container. Its role remains unknown.

## Question and answer

Can the original `MicrosoftEdge.exe` from Windows 10 version 1507 run on Windows 11, stay open and render pages with its own engine?

**Yes, on the tested PCs**, with 2015 libraries kept private to its package and small corrections to six of its files. It is an experiment, not a usable everyday browser.

## What was observed

| Function | Result |
| --- | --- |
| Start from the Start menu, stay open, close, reopen | Works |
| Local and external pages, scrolling | Works |
| Original EdgeHTML browser open alongside Chromium-based Edge | Both browsers were open at the same time on Windows 11 build 26300.10253 |
| Links | Works |
| Page input | English and Japanese worked in .107. Results varied in .108. |
| Adding, closing and switching tabs with the mouse | Works |
| Raising a background window by clicking its page | Does not work; clicking a tab or the top bar does |
| Developer tools | Content appears since `.105`; tabs can be switched by mouse since `.106`. Console typing worked in .107, a start error in the Network tab, a blank Memory tab |
| Task Manager while the browser runs | Works since `.104` |
| Uninstallation | Package, data, certificate, task and broker permission restored; checked on one PC with an earlier version |

Tested with Japanese Windows 10 files on Windows 11 build 26300.10253. Earlier build `.106` ran on this PC. Version `.105` also ran on a second PC, where only the DOM Explorer of the developer tools opened; `.106` has not been tried there.

## Screenshot evidence

![WhatIsMyBrowser results in the original EdgeHTML browser and Chromium-based Edge](images/edgehtml-browser-detection-coexistence.png)

*The original EdgeHTML browser is identified as Edge on Windows 10, while Chromium-based Edge is identified as Edge 159 on Windows 11. Both were open on the same Windows 11 build 26300.10253 test system.*

## Findings

1. **The engine was not the obstacle.** Every failure that was explained lies where 2015 code meets a private Windows interface that has changed: an extra argument, a shifted slot, a moved function number, a new identifier.
2. **The errors showed up far from their causes.** The broker failed in RPC cleanup because an unrelated `ntdll` call had overwritten one of its arguments. The browser "closed by itself" because it asked to be closed.
3. **The white page was an attachment problem.** The page was loaded and drawn, but current XAML refuses the older kind of visual. A shared visual connects the two.
4. **A debugger changed the result.** Links worked whenever a debugger was attached. Any click test made that way is misleading.

The [technical overview](technical-overview.md) explains each correction.

## Corrected conclusions

- Earlier versions of this report placed the broker failure in the RPC contract or in the ownership of its data. The cause was the argument count of `RtlQueryPackageClaims`.
- Loading the 2015 OLE Automation or RPC runtime was therefore never going to help.
- An explanation of the dead links by wrong function numbers in later page processes was also refuted.

## Limits

- Few PCs and only one ISO language have been tested. Another Windows build may break it.
- Why Windows drops the click, and why it refuses to raise the window, are not known for certain.
- Signing in, downloads, printing, media, extensions and long sessions have not been tested systematically.

Machine paths, account and package identifiers, raw traces and dumps are left out on purpose. No Microsoft file is distributed here.
