# How the port works

[日本語](technical-overview_JA.md)

## Release .107 and experimental build .108

**v0.5.0-alpha (.107) reduces page isolation.** Web pages run in the browser’s AppContainer. A compromised page process could access resources available to the browser that a separate child container would restrict. This 2015 engine receives no security fixes. Use trusted local test pages only. Avoid sign-ins, personal data and untrusted sites.

Build .107 initializes an attribute value when a text field receives focus. KeyBridge routes ordinary keys and IME input. English text, Japanese composition, arrow keys, PageDown and F12 console input worked on the test PC.

The local .108 experiment restored child containers for pages. One tab accepted typing and IME commits. In a fresh page process, 14 clicks produced zero keydown events. A test sender delivered abc, Tab and the committed character あ to that same form. Reselecting the tab did not restore typing. One transient process shared the browser container. Its role remains unknown.

This page explains what EdgeRevived does to run the original `MicrosoftEdge.exe` from Windows 10 version 1507 (build 10240, EdgeHTML 12) on Windows 11. It describes installer version `.107`.

Statements are marked where they are an inference instead of something observed. "Slot" means a position in a COM interface's function table, counted from 0.

## In short

The browser and its engine are the 2015 files. They are not emulated, and nothing is rewritten in a newer engine. Windows 11 still has most of what they need, but some private parts of Windows that the browser relies on have changed since 2015. The port does three things:

1. **Give the browser an identity.** It is packed as an app package, because this Edge only starts as a packaged app.
2. **Let 2015 parts meet 2015 parts.** Libraries that must match the browser come from the same ISO and are loaded only by this package.
3. **Correct the places where 2015 code meets changed Windows code.** These are small edits to six files, plus a short piece of new code.

No Windows system file is replaced.

## Which part comes from where

```mermaid
flowchart TB
    subgraph P["Package, files from the user's 1507 ISO"]
        F["MicrosoftEdge.exe + eModel.dll<br/>window, tabs, address bar"]
        C["EdgeRevivedPage.exe + edgehtml.dll + Chakra.dll<br/>one process per page"]
        B["browser_broker.exe + browserbroker.dll<br/>helper outside the sandbox"]
    end
    subgraph W["Windows 11, unchanged"]
        X["XAML, DirectComposition"]
        R["COM / RPC, ntdll"]
        A["App lifecycle, app containers, window frame"]
    end
    F --> X
    F --> A
    F -- starts pages in a container --> C
    F -- COM --> B
    B --> R
    C -- page image --> F
```

| Part | Source |
| --- | --- |
| Browser window, tabs, engine, JavaScript, broker | 2015 files from the ISO |
| `iertutil`, `urlmon`, `ieapfltr`, `Chakra`, developer tool libraries | 2015 files, private to the package |
| XAML, DirectComposition, COM/RPC, window frame, app containers | Windows 11 |

The private libraries are placed in the package's `Application.Local` folder. Windows only looks there when the machine-wide setting `DevOverrideEnable` is on, which is why the installer needs it and one restart.

## What the installer builds

1. It opens the ISO read-only and checks the SHA-256 of each file it is going to edit. Any other build is refused.
2. It copies the browser and the libraries it needs.
3. It applies `patches.json`: positions, new bytes and this project's own code. No byte of a Microsoft file is stored in the repository.
4. It writes a new app manifest from the one in the ISO: a new package identity, the 2015 broker as a COM server that only this user and package may start, and no link or file type registration, so the default browser stays the same.
5. It rebuilds the resource index for the ISO's language, then packs and signs the package with a certificate made on that PC.

Some values depend on the Windows build. Those are read from the PC during installation, not stored (see corrections 4 and 7).

## The corrections

They are listed in the order in which they stopped the browser.

### 1. Broker crash: a function gained an argument

*File: `browserbroker.dll`*

The broker calls `RtlQueryPackageClaims` in `ntdll` with seven arguments. The current function reads an eighth. The 2015 code never set that stack position, and it happened to hold the address of another value: the text argument of the call being served. Windows wrote `3` there. When the call ended, the RPC runtime tried to free address `3`, and the broker stopped.

Writing null as the eighth argument removes the crash. This was confirmed by watching the writes and by a run that changed only this value.

Earlier versions of these documents suspected the RPC interface description. That was wrong: RPC was only where the damage showed.

### 2. The browser asked to close itself: a shifted slot

*File: `MicrosoftEdge.exe`, two places*

To be told when the user closes the window, the browser calls slot 7 of a private `CloseRequest` interface. In 2015, slot 7 registered a handler. Now it means "close this view", and registration is slot 8. So the browser asked Windows to close it about a second after its window appeared, without any crash. The second place is the same call for the developer tools window.

### 3. Pages could not start: "open" had become "delete"

*File: `iertutil.dll`, two places*

Each page runs in its own restricted app container. The factory interface for these containers has gained a function in the middle:

| Slot | 2015 | Now |
| --- | --- | --- |
| 7 | Delete | second form of Create |
| 8 | Open | Delete |
| 9 | FindAll | Open |

The browser wanted to open a container and asked for its deletion instead. The call now uses slot 9. The launch function kept its slot but takes two more arguments, so a few added instructions pass "none" for both.

Creating the container also failed until the package declared the original's shared certificate, location, microphone and webcam capabilities. Which of the four is needed has not been tested.

### 4. The wrong function by number

*Files: `eModel.dll`, `F12AppFrame2.dll`*

These files import some private functions by number (ordinal) instead of by name. The numbers have moved. Number 1017 in `dcomp.dll` was `DCompositionCreateDevice2`. On the test PC it is `DCompositionAttachMouseDragToHwnd`. A second one, `ILFindLastID` in `windows.storage.dll`, has the same problem.

The installer looks the functions up by name in the DLLs of that PC and writes the current numbers.

### 5. White pages: two kinds of visual

*File: `eModel.dll`, with added code from [`VisualBridge.c`](../installer/src/VisualBridge.c)*

This is the only correction that adds real new behaviour.

The page process draws the page, and the browser window shows it by adding the page's DirectComposition visual to its XAML tree. In 2015 XAML accepted that older kind of visual. Now XAML's visuals belong to a newer composition system, and adding an old one is refused with `E_NOINTERFACE`. The page existed and was even readable by accessibility tools, but it was never attached to the window.

```mermaid
flowchart LR
    X["XAML visual<br/>(new kind)"] -- AddVisual --> S["Shared visual<br/>(new kind)"]
    S -. shared handle .-> T["Target<br/>(old kind)"]
    T -- SetRoot --> P["Page visual<br/>(old kind)"]
```

The added code runs only when Windows refuses the original call. It

1. creates a shared visual on the device of the XAML visual,
2. opens its handle on the older device as a *target*,
3. makes the page's visual the root of that target,
4. adds the shared visual to the XAML tree and commits both devices.

It remembers each pair, so that switching or closing a tab removes the right one.

### 6. A refused request closed the whole browser

*File: `eModel.dll`, two places*

When a tab stops responding, the browser asks the broker to separate the input queues of the two processes. Here that request is refused with "access denied". The 2015 code treats any failure as fatal and ends the browser. The check is removed in both places, so a hung tab stays a hung tab. Why the request is refused is unknown.

### 7. Tabs ignored the mouse: a renamed interface

*File: `MicrosoftEdge.exe`*

The browser tells Windows which part of the title bar can be dragged, through a private interface. The functions are in the same places, but the interface has a new identifier. The browser's request failed silently, and Windows treated the whole tab row as a drag area. The new identifier is written only if that PC's `twinapi.appcore.dll` contains it.

### 8. Links ignored the left button: a refused activation

*Files: `eModel.dll`, `F12AppFrame2.dll`*

Windows asks a window that is being clicked whether it wants to become active (`WM_MOUSEACTIVATE`). The page process passed this to the default handling, which means "yes". After that, the button press never reached the page. Only the release did, so no click happened.

With a debugger attached, everything worked, even without a breakpoint. That made the problem hard to find, because looking at it made it go away. Recording the calls without a debugger, and then with one, showed the difference: the press is missing only in the first case.

The page now answers "do not activate, but deliver the click" (`MA_NOACTIVATE`). Links and tabs were then confirmed to work without a debugger. The likely reason is that Windows does not let the page process activate the window and drops the click along with the request. This is an inference.

The developer tools window has its own copy of this problem in `F12AppFrame2.dll`: its tabs did not react to clicks. Since `.106`, it gives the same answer.

### 9. Task Manager closed itself: a name it still knows

*Files: `iertutil.dll`, `eModel.dll`; the page program is copied under a second name*

Task Manager in Windows 11 still has special handling for the old Edge. When a window belongs to a program file named `MicrosoftEdgeCP.exe`, it runs into a deliberate stop. So the page process now runs from a copy named `EdgeRevivedPage.exe`.

The old name also matters inside the process. The 2015 libraries and Windows' own `wininet.dll` ask for the program name and choose settings by it. Code added to `iertutil.dll` runs when that library starts and puts the old name back into the process's own record of loaded files. Other programs, such as Task Manager, still see the real file name. One place in `eModel.dll` that looks for the page process from outside uses the new name.

### 10. Developer tools without text: missing language files

*No edit; more files are taken from the ISO*

`F12Script2.dll` contains the pages of the developer tools, but none of their text. That is in a separate file, `F12Script2.dll.mui`, in a folder named after the language. Windows 11 does not have it, and earlier installer versions did not copy it. Without the file, none of the 1202 texts could be loaded. With it, all could.

The installer now copies this file and those of four other libraries. The content of the developer tools now appears. Only the language of the ISO is included.

## Why the edits look like this

- **Files are pinned.** Every edited file must have the known SHA-256. The positions mean nothing in any other file.
- **Added code is separate.** It is in new sections, `.edgerv` for code and `.edgerw` for data, with unwind information, so exceptions can pass through it.
- **Fixed inside the package, not in Windows.** Other programs never load these files, apart from the effects of the machine-wide setting described above.

## What still does not work

| Problem | What is known |
| --- | --- |
| Clicking the page of a background window does not bring it to the front | Not caused by correction 8: the original answer gives the same result. The page, browser and broker processes were all refused. **Clicking a tab or the top bar works.** |
| Keyboard | .107 shares the browser container. A page can lose focus in .108. |
| Developer tools: Network and Memory tabs | Network reports a start error, Memory is blank. The causes are unknown. |
| Tab key shows no focus frame on links | The cause is unknown. |
| Many current sites look incomplete, HTTPS can be slow | The engine is from 2015. The slowness has not been investigated. |

## What depends on the Windows build

The function numbers and the title bar identifier are read from the PC. These are fixed and could break with a Windows update:

- the slots used by corrections 2, 3 and 5,
- the arguments used by corrections 1 and 3,
- the answer in correction 8,
- the place where correction 9 finds the program name.

Version `.106` ran on one PC with Windows 11 build 26300.10253. Version `.105` also ran on a second PC, where only the DOM Explorer of the developer tools opened. The likely cause is the click problem fixed in `.106`, which has not been tried there. The build number of that PC has not been recorded.

## Safety

This is a browser without security updates since 2015. `DevOverrideEnable` also weakens a protection for all apps on the PC. Use it for study, not for signing in or everyday browsing. See the [installer README](../installer/README.md) for every change made to the PC and how to undo it.
