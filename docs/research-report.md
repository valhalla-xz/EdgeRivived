# Research report: EdgeHTML on current Windows

[日本語](research-report_JA.md)

## Question and answer

Can the original `MicrosoftEdge.exe` from Windows 10 version 1507 run on Windows 11, stay open and render pages with its own engine?

**Yes, on the tested PCs**, with 2015 libraries kept private to its package and small corrections to five of its files. It is an experiment, not a usable everyday browser.

## What was observed

| Function | Result |
| --- | --- |
| Start from the Start menu, stay open, close, reopen | Works |
| Local and external pages, scrolling | Works |
| Links | Works |
| Typing in web pages | Does not work: keys do not reach the page. Earlier versions of this report said it worked |
| Adding, closing and switching tabs with the mouse | Works |
| Raising a background window by clicking its page | Does not work; clicking a tab or the top bar does |
| Developer tools | Content appears since `.105`; tabs can be switched by mouse since `.106`. No typing in the console, a start error in the Network tab, a blank Memory tab |
| Task Manager while the browser runs | Works since `.104` |
| Uninstallation | Package, data, certificate, task and broker permission restored; checked on one PC with an earlier version |

Tested with Japanese Windows 10 files. The current version, `.106`, runs on one PC with Windows build 26300. Version `.105` also ran on a second PC, where only the DOM Explorer of the developer tools opened; `.106` has not been tried there.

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
