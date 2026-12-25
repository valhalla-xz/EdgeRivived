# Development history: investigation log and technical narrative

> This is the long-form, sanitized history of the project. It explains the branches of investigation and what each experiment established. It is not a setup guide or a transcript of commands.

## Release .107 and experimental build .108

**v0.5.0-alpha (.107) reduces page isolation.** Web pages run in the browser’s AppContainer. A compromised page process could access resources available to the browser that a separate child container would restrict. This 2015 engine receives no security fixes. Use trusted local test pages only. Avoid sign-ins, personal data and untrusted sites.

Build .107 initializes an attribute value when a text field receives focus. KeyBridge routes ordinary keys and IME input. English text, Japanese composition, arrow keys, PageDown and F12 console input worked on the test PC.

The local .108 experiment restored child containers for pages. One tab accepted typing and IME commits. In a fresh page process, 14 clicks produced zero keydown events. A test sender delivered abc, Tab and the committed character あ to that same form. Reselecting the tab did not restore typing. One transient process shared the browser container. Its role remains unknown.

> **Sections 1 to 17 and "Latest progress" were written before the browser worked.** They are kept as a record, and some of their conclusions turned out to be wrong. The outcome is in [section 18](#18-outcome-the-browser-works). For how the port works, read the [technical overview](technical-overview.md).

## 1. Project goal and boundaries

### 1.1 The target is the original browser

- The goal is to run the original EdgeHTML-era `MicrosoftEdge.exe` on a current Windows 11 system.

- The executable is a packaged Windows application from the Windows 10 RTM generation, not a standalone desktop browser.

- The browser depends on the application identity, activation context, XAML, WinRT, COM, RPC, and platform services around it.

- Launching an executable and seeing a process briefly is only an early startup milestone.

- A usable result requires the original browser to remain open and render content through its own EdgeHTML path.

### 1.2 Explicit non-goals

- Chromium-based Microsoft Edge is not the target.

- Replacing the original browser with a WebView host does not satisfy the main goal.

- A virtual machine can be a useful comparison environment, but it does not answer whether the browser runs on the host Windows 11 system.

- Reimplementing the browser or replacing the EdgeHTML engine would be a different project.

- Disabling security checks or changing the broker's authorization behavior is not treated as proof of compatibility.

### 1.3 Evidence standard

- The project distinguishes observed behavior from an explanation inferred from that behavior.

- A crash module and offset locate a failure boundary but do not automatically identify the initiating defect.

- A single process-start event does not prove that a dependency loaded or that a COM call completed.

- A test is called successful only for the milestone it actually observed.

## 2. First launch and package identity

### 2.1 Why packaged activation mattered

- The first attempts showed that EdgeHTML expects a package activation context rather than an ordinary executable launch.

- AppX identity participates in application activation, package resource lookup, and broker registration.

- Launching `MicrosoftEdge.exe` directly can therefore select a different path or fail before the browser initializes.

- The investigation moved to packaged activation so the tests would exercise the intended platform path.

### 2.2 Manifest and resource failures

- Early package attempts failed before EdgeHTML code ran because required package assets or declarations were absent.

- A missing or unsuitable splash asset prevented package registration in one branch.

- Adding a valid fallback image moved registration past that specific validation error.

- A package that registers is not necessarily launchable; registration and activation are separate milestones.

- Resource URI failures later showed that a valid manifest alone does not ensure that the expected resource map is available.

### 2.3 Side-by-side activation context

- A package activation attempt reported a missing `Microsoft.Windows.Common-Controls` side-by-side dependency.

- The diagnostic named the external application manifest as the source of the activation-context request.

- Removing that dependency from a test copy advanced activation beyond the original Side-by-Side rejection.

- This was a useful isolation result, not evidence that the dependency is unnecessary for every UI path.

- The resulting process still failed later during application startup.

### 2.4 Application identity collisions

- Tests initially reused the original Edge package family or application ID in some variants.

- Reusing the original identity could route activation to the installed Chromium Edge registration.

- A visible Chromium Edge window was therefore not evidence that the EdgeHTML package had launched.

- Distinct test identities helped separate activation experiments from the installed browser registration.

- A different identity also changes package identity and may change behavior, so those tests are not equivalent controls for the original identity.

## 3. Establishing the first reproducible crash

### 3.1 Activation HRESULT versus process failure

- Some activation calls returned an error while a process was briefly created.

- The activation HRESULT described the launch request's final result, not necessarily the first internal failure.

- Windows Error Reporting and Application Error events provided a separate view of the process crash.

- Comparing the activation result with the application fault helped distinguish package-manager errors from runtime crashes.

- The first stable crash family implicated `Windows.UI.Xaml.dll` with exception `0xC000027B`.

### 3.2 Reading the stowed exception

- The outer exception code alone did not explain the failure.

- Dump analysis recovered a stowed HRESULT of `0x8007000E` for a representative run.

- At first, that value could have been mistaken for a straightforward memory shortage.

- Later instruction-level observation showed that the code constructed this HRESULT after receiving a successful result with a null URI output.

- The available evidence therefore does not support interpreting `0x8007000E` as proof of exhausted physical memory.

### 3.3 Correctly interpreting `0xC0000409`

- Several earlier runs reported `0xC0000409` and raised concern about stack-buffer corruption.

- The exception code is used for fail-fast termination and can represent multiple fail-fast reasons.

- A fail-fast subcode and the surrounding stack are needed to interpret a particular event.

- One Edge-side stack localized a deliberate fatal-app-exit path after broker attachment failed.

- The later BrowserBroker failure has a different server-side cleanup stack and should not be conflated with that earlier Edge-side fail-fast.

## 4. XAML, resources, and URI initialization

### 4.1 Repeated XAML crash

- Repeated package variants reached a XAML startup path and failed at a consistent `Windows.UI.Xaml.dll` offset.

- The failure occurred before the browser reached a visible, usable window.

- Adding the browser engine DLLs did not move this earliest failure boundary.

- A test package that declared an RTM XAML component still loaded the current system XAML in the observed path.

- This showed that placing a DLL in a package is not proof that the loader selected it.

### 4.2 Direct observation of `CreateUri`

- A package-scoped debugger capture was used to observe the failing XAML startup call.

- XAML called the URI creation path with a resource URI and flags used by the application.

- The call returned a success-like status while the output URI pointer remained null.

- XAML treated the null output as an invalid state and entered its fatal error path.

- This explained the later `0x8007000E` without requiring a memory-pressure hypothesis.

### 4.3 Mixed-generation URI dependencies

- The resource URI call loaded the current system `urlmon.dll` in the observed package run.

- The package also contained an RTM `iertutil.dll` for the old browser.

- A loader first-chance failure occurred while resolving an ordinal required by the current URLMON.

- Static import/export comparison found seven current URLMON ordinals absent from the RTM utility DLL.

- The reverse comparison found that the RTM URLMON's required ordinal set was present in its RTM utility partner.

- The observed ordinal value matched one of the missing exports, linking the loader failure to the generation mismatch.

### 4.4 Bundling URL and engine DLLs

- RTM `urlmon.dll`, `iertutil.dll`, and `edgehtml.dll` were considered or staged in package-local experiments.

- The original `MicrosoftEdge.exe` and platform files remained distinct from these DLL experiments.

- Merely placing RTM URLMON at the package root did not make the XAML URI call select it.

- The loader path and actual module-load event mattered more than the package file list.

- Static comparison also showed that the RTM rendering engine expects utility ordinals not all provided by the current system utility DLL.

- Because the browser stopped before engine initialization, that engine import mismatch was a later compatibility risk, not the immediate crash cause.

### 4.5 Separating the old and current utility DLL

- A diagnostic copy used a distinct filename for the RTM utility DLL while leaving the current system DLL available to URLMON.

- This allowed the XAML `CreateUri` path to pass the earlier null-output failure.

- The process then entered a later initialization path in the current utility DLL.

- The later path classified the host as the legacy browser and returned failure before an interactive window appeared.

- This demonstrated that correcting one mixed-generation dependency exposed another compatibility boundary.

## 5. Testing RTM XAML

### 5.1 Motivation

- Because the current XAML runtime was implicated, the team tested whether package-local RTM XAML could move startup further.

- This was a compatibility experiment, not an attempt to replace the system-wide XAML runtime.

- The source RTM metadata and DLL generation were checked against the supplied matching operating-system image.

- Matching file generation removed a stale-copy hypothesis but did not establish runtime compatibility.

### 5.2 Package-local redirection

- The documented package-local DLL redirection mechanism was investigated as a way to test private copies.

- The package layout was used to keep the experiment scoped to one test package.

- A host setting was needed for the redirection mechanism to take effect on the tested system.

- After that setting was enabled and the system restarted, loader traces confirmed that package-local RTM XAML and utility DLLs were selected.

- Package-local `urlmon.dll` still was not loaded at the earlier failing point.

### 5.3 WinRT activation failure

- With RTM XAML loaded, startup advanced beyond the prior current-XAML call site.

- The next captured failure was a WinRT activation-factory request for XAML metadata.

- The activation request returned `0x80070002` in the observed run.

- The system's current XAML class registration did not prove that the RTM implementation could satisfy the request.

- WinMD metadata, resource maps, package identity, and class activation were all plausible contributors.

- Adding the matching RTM WinMD was considered, but that branch did not establish a successful XAML activation path.

### 5.4 Diagnostics port and CoreMessaging

- RTM XAML startup also initialized a visual-diagnostics registration path.

- A read-only debugger observation tied a failure to the diagnostics registrar connection path.

- Skipping that call in a debugger did not yield a working browser.

- The run continued to a later RPC failure in the current runtime stack.

- Keeping RTM AppCore while changing only CoreMessaging did not remove the later RPC failure.

- The result argued against a one-DLL fix for the XAML diagnostics branch.

## 6. BrowserBroker and COM activation

### 6.1 Why BrowserBroker was investigated

- Edge's desktop-frame startup requests BrowserBroker through COM.

- When the broker activation failed, Edge followed a fatal startup path.

- The browser's dependence on a broker meant that broker compatibility was part of the original-browser goal.

- A separate broker process could not be treated as an optional detail without evidence.

### 6.2 COM registration and identity

- The BrowserBroker class is identified by the public COM class identifier `{0002DF02-0000-0000-C000-000000000046}`.

- The class registration points to a local-server executable and an associated AppID.

- Registry inspection of a matched RTM image gave a baseline for the historical registration shape.

- A matching registration shape is not proof that current COM security will authorize the packaged client.

- Package identity affects the caller security context and can change the result.

### 6.3 Authorization failures

- Early COM tests encountered launch or activation access denials.

- Event traces showed that a test package identity lacked a required local activation permission in some configurations.

- Narrow permission experiments were used to learn whether activation could reach the broker.

- A later package manifest contained a stale package SID in its packaged COM permission declaration.

- Updating the test declaration advanced the call beyond the earlier broker-attach denial.

- Passing one authorization boundary exposed a later XAML or broker-runtime boundary rather than proving the whole broker path correct.

### 6.4 What the permission experiments do not prove

- A DCOM permission event can explain a denied activation but does not automatically explain a later RPC crash.

- A successful process start does not prove that the broker accepted and completed the requested COM method.

- Changing a machine-wide default permission can affect unrelated COM servers.

- The project documentation therefore records the narrow observation and avoids presenting global permission changes as a general fix.

## 7. Direct COM/RPC tracing

### 7.1 Establishing whether the request arrived

- Process-only observations could not show whether the client had actually entered the broker interface.

- COM/RPC tracing and debugger breakpoints were added to separate activation from method execution.

- Some debugger attempts failed before arming because the command string or target form was invalid.

- Those failures were harness failures and did not count as evidence about BrowserBroker behavior.

- A later capture reached the intended packaged process and observed the COM/RPC path.

### 7.2 Interface and operation

- The observed factory interface was `IBrowserBrokerFactory`.

- Its IID was `{2DCC0BD5-890B-401C-9801-23B043FF491A}`.

- The relevant captured operation was operation number 3 in the interface's RPC sequence.

- The server-side trace showed that the request reached BrowserBroker.

- This ruled out the simple hypothesis that the client never contacted the broker.

- It did not yet establish that argument unmarshalling completed successfully.

### 7.3 The current RPC cleanup failure

- The broker failed in a server-side NDR cleanup path after the call arrived.

- The captured stack included `NdrStubCall2`, `NdrpFreeParams`, and `NdrOleFree` before heap-free processing.

- The process then terminated through fail-fast with code `0xC0000409` and subcode `0x23`.

- The argument observed at `NdrOleFree` was the small value `0x3`.

- That value is suspicious as an address-like argument but is not enough on its own to prove pointer corruption.

- The interface format and ownership annotations must be decoded before assigning responsibility.

## 8. Runtime-generation experiments

### 8.1 RTM OLE Automation

- One experiment loaded an RTM OLE Automation DLL on the client side.

- The BrowserBroker server still failed in its NDR cleanup path.

- The result shows that this client-side substitution alone was insufficient.

- It does not rule out other ABI or allocator mismatches across the client/server boundary.

### 8.2 RTM RPC runtime

- A separate experiment staged an RTM RPC runtime for a package-local load test.

- Activation failed with `0x8027025B` before either target process was observed.

- That run provides no evidence that the RTM RPC runtime loaded.

- It also provides no evidence about how that runtime would marshal or free the broker call.

- A controlled loader confirmation would be required before interpreting this branch as an RPC-runtime comparison.

### 8.3 Why a one-DLL compatibility layer is unlikely to be enough

- The evidence spans package activation, XAML, resource loading, URI dependencies, COM authorization, NDR, and broker cleanup.

- Some failures are solved only to reveal the next generation boundary.

- A DLL can load successfully while its class activation or ABI contract remains incompatible.

- File-version matching is necessary for controlled comparisons but is not proof of an interoperable stack.

## 9. Comparison branches

### 9.1 Standalone EdgeHTML through public APIs

- A separate small host using the public WebViewControl API was built as a diagnostic comparison.

- The comparison initially encountered an access denial in one execution context.

- A normal interactive desktop run later acquired the public activation factory successfully.

- The host rendered an included local HTML document and observed a DOM marker.

- A preview capture also confirmed the expected CSS color in the rendered output.

- This proves a public EdgeHTML-backed WebView route can render in that environment.

- It does not prove that the original Edge browser application works.

### 9.2 Other Windows generations

- A later Windows 10-generation browser payload was tried as a comparison.

- It failed at a different startup boundary and did not produce a usable browser window.

- The available older dependency set was not sufficient to make this a controlled full-stack comparison.

- The result is kept separate from the RTM baseline because the browser generation and package identity differed.

- A later-generation failure does not establish the cause of the RTM failure.

## 10. Tests that failed before answering the question

### 10.1 Debugger harness failures

- Some debugger command lines were rejected before a debug target could be initialized.

- Some capture runs did not arm their breakpoints within the expected interval.

- A protected broker process denied a debug-break request with access denied.

- These results describe debugger access and harness behavior, not the browser's COM semantics.

- The diagnostic was redesigned to record a failure reason and avoid treating a missing dump as a successful capture.

### 10.2 Registration and signer failures

- Test packages sometimes failed manifest validation before activation.

- A package publisher and its signing certificate had to match for deployment validation.

- A test certificate could enable a lab package to be evaluated, but it did not make the package a Microsoft-signed product.

- AppX registration success did not guarantee COM activation or runtime compatibility.

- Failed deployment experiments were separated from process-level crash observations.

### 10.3 Protected registry and ACL repair attempts

- Some AppID keys were protected by system ownership and access-control policy.

- Administrative registry APIs did not always have the rights required to save a descriptor.

- Attempts to change owner or ACL encountered access failures and PowerShell/.NET API mismatches.

- A restoration helper later verified the AppID owner as SYSTEM while leaving DACL and launch permission data unchanged.

- This history is why the published report remains descriptive about privileged host changes. The repository now also includes a separate experimental installer under `installer/`; its status and limits are documented there.

## 11. Earlier interpretation (superseded by section 18)

### 11.1 There are multiple sequential blockers

- The launch path has crossed package activation and reached XAML and BrowserBroker initialization.

- Earlier XAML URI failures were tied to a mixed-generation URLMON/utility dependency path.

- Using RTM components advanced that path but exposed WinRT class activation and later host-initialization problems.

- Correcting package COM permission metadata advanced the broker path but did not prove the broker method completed.

- At that stage, the latest direct trace appeared to place the failure in server-side RPC parameter cleanup. The later diagnosis in section 18 traced it to an argument-count mismatch in `RtlQueryPackageClaims`.

- These observations describe a chain of compatibility boundaries, not one isolated missing file.

### 11.2 What had been established then

- The original EdgeHTML application could be activated far enough to exercise its startup path in a packaged test context.

- BrowserBroker receives at least the observed factory call.

- The captured broker failure appeared during NDR parameter cleanup; its cause was later identified as the `RtlQueryPackageClaims` argument-count mismatch.

- RTM OLE Automation on the client alone did not fix that failure.

- The RTM RPC-runtime test did not establish that the runtime loaded.

- At that stage, external page rendering had not been observed. Section 18 records the later successful rendering of local and external pages.

### 11.3 What remained unknown then

- At that stage, the exact NDR procedure format and parameter ownership attributes for the observed operation had not been fully decoded.

- The initial theory about the value passed to `NdrOleFree` was superseded when the argument-count mismatch was identified.

- The initial evidence did not distinguish a proxy/stub contract issue, allocator mismatch, invalid parameter, or another broker defect.

- No controlled run has shown the RTM RPC runtime handling the same broker call.

- It is not established that allowing the call to continue after a broker failure would produce safe browser behavior.

## 12. Why the next step then seemed specific

### 12.1 Decode the interface contract

- The observed stack is in the server stub's cleanup path, so the NDR metadata is directly relevant.

- The procedure description can identify which parameters are pointers, arrays, interfaces, or user-marshalled values.

- Ownership and release flags can clarify why `NdrOleFree` is called for a given argument.

- Comparing the generated proxy/stub metadata with the RTM interface definition is more discriminating than changing unrelated DLLs.

### 12.2 Capture values at both sides

- The client-side marshalled values and server-side unmarshalled values should be compared.

- Lengths, nullability, allocator provenance, and interface identity matter alongside raw pointer values.

- A debugger should observe these values without changing the call contract.

- The capture should be considered incomplete if the broker process cannot be observed or the symbols do not match.

### 12.3 Keep experiments comparable

- Use one package identity and one payload baseline when comparing a single runtime component.

- Record actual loaded module paths rather than assuming that an included DLL was selected.

- Separate package-registration failures from process-start failures and process crashes.

- Preserve the distinction between the original browser and standalone WebView comparison results.

## 13. Safety and publication choices

### 13.1 Host state

- Experiments have used non-default development and compatibility settings on the host.

- Some settings affect more than the test package, even when the observed experiment is package-scoped.

- The history records this as context and does not recommend reproducing the host state.

- The project does not claim that its experimental host configuration is supported by Microsoft.

### 13.2 Included and excluded material

- No Microsoft executable, DLL, manifest, resource package, or operating-system image is included.

- The current repository includes an experimental package installer under `installer/`, with certificate, registry, and launch-permission operations. Its tested state is in the [installer README](../installer/README.md).

- No raw trace, dump, event export, or host-specific command transcript is included.

- Stable technical identifiers are included only where they explain the COM/RPC interface being discussed.

### 13.3 History rewrite

- The original long diagnostic note contained host paths, package identifiers, security identifiers, run details, and raw diagnostic conclusions.

- Before publishing the expanded report, the repository history was replaced with a clean root commit.

- The current branch contains only documentation and the project license.

- Previously cloned copies, forks, or hosting caches can retain unreachable old objects.

## 14. Consolidated experiment matrix

| Branch | What was tested | What changed | What it establishes | What it does not establish |
| --- | --- | --- | --- | --- |
| Package activation | Original EdgeHTML package activation | Reached browser startup | App identity and activation can be exercised | Stable UI |
| Splash and manifest | Package validation fixes | Registration passed specific checks | Early deployment blockers can be isolated | Runtime compatibility |
| XAML crash | Repeated page-free activation | Same XAML failure family | Failure occurs during startup | Exact cause from code alone |
| URI dependency | RTM and current URL components | Import mismatch identified | Mixed generation is one blocker | Full browser compatibility |
| RTM XAML | Package-local redirection | RTM XAML loaded | Loader redirection worked | WinRT activation compatibility |
| XAML WinRT | Activation factory path | Failure moved to class activation | Earlier XAML boundary was passed | Root cause of factory failure |
| COM authorization | Package-scoped permission declarations | Broker path advanced | Permission metadata matters | Broker method correctness |
| Broker RPC | Factory operation trace | Request reached server | Client did contact broker | Successful unmarshalling |
| RTM OLEAUT32 | Client runtime substitution | Same server cleanup failure | Swap alone is insufficient | Other ABI causes |
| RTM RPCRT4 | Package-local runtime test | Activation failed early | Attempt is inconclusive | RTM runtime behavior |
| Standalone WebView | Public API HTML rendering | DOM and image checks passed | EdgeHTML component can render | Original browser works |

## 15. Glossary

- **AUMID:** Application User Model ID used by Windows to identify a packaged application entry point.

- **AppX/MSIX:** Windows package formats that provide identity, manifest declarations, and application registration.

- **COM:** Component Object Model, used here for activation and calls between Edge and BrowserBroker.

- **NDR:** Network Data Representation, the RPC format used to marshal interface parameters.

- **Proxy/stub:** The client and server components that encode, transmit, decode, and release COM interface parameters.

- **Fail-fast:** A deliberate process-termination mechanism used when code considers continuing unsafe or invalid.

- **DotLocal:** A package-aware DLL redirection mechanism used here to test private DLL copies.

- **Stowed exception:** A Windows mechanism that preserves an earlier error for later reporting by an application framework.

## 16. Questions that remained open before the outcome

### 16.1 RPC contract

- Which exact procedure descriptor describes the observed factory operation?

- Which parameter is passed to `NdrOleFree`, and what ownership annotation applies to it?

- Does the client marshal the value differently from what the current server stub expects?

- Does the value originate in the client, the proxy, the server stub, or an allocator conversion?

### 16.2 Runtime comparison

- Can a controlled test prove that the RTM RPC runtime loads in the intended process?

- Can the same package identity and same broker call be compared across runtime generations?

- Can the comparison be made without global broker registration or authorization changes?

### 16.3 Browser milestones

- Can EdgeHTML complete no-page startup without a fail-fast?

- Can the original browser create its window and remain alive after broker initialization?

- Can it render a controlled local document through the original browser entry point?

- Which later services are required after the BrowserBroker factory call?

## 17. Status before the breakthrough

- The project has mapped a sequence of startup barriers instead of a single missing-file problem.

- The URI/XAML investigation identified a mixed-generation dependency issue and a later host-initialization boundary.

- Package-local RTM XAML loading was demonstrated, but WinRT class activation remained incompatible.

- BrowserBroker authorization barriers were separated from the later server-side RPC failure.

- The latest direct evidence is a fail-fast during NDR parameter cleanup after the broker receives the factory request.

- No supported, stable compatibility configuration has yet been demonstrated for the original browser on the target Windows generation.

- The long-term question remains open, but the next useful step is now a precise RPC contract and value comparison.


## Earlier progress, before the outcome below

### Package capabilities and content processes

Restoring the RTM declarations for shared user certificates, location, microphone and webcam allowed the test to create tab containers with the firewall enabled. This comparison does not identify which individual declaration was necessary.

The captures below document the earlier window-rendering milestone. At that stage, navigation still crashed; the later outcome section below supersedes that status and records successful local and external page rendering.

![EdgeHTML RTM browser window displaying its start page](images/edgehtml-start-page.jpeg)

*The original browser window and start page are visible on Windows 11.*

![EdgeHTML RTM browser window displaying Reading View settings and app information](images/edgehtml-reading-settings.jpeg)

*The Reading View settings and EdgeHTML RTM Broker Test app information are visible.*

### Runtime comparisons

The content process initially failed at the boundary between current `ieapfltr.dll` and RTM `iertutil.dll`. With RTM `ieapfltr.dll` loaded, the observed failure moved to current Chakra. Loading RTM Chakra removed that observed access violation in subsequent captures.

### DirectComposition in the content process

An unhandled fail-fast in the second content process led to a dump of `ServiceUIWebPlatformHost::InitializeDCompVisual`. The old ordinal import selected `DCompositionAttachMouseDragToHwnd` instead of `DCompositionCreateDevice2`. Applying the existing import corrections to the observed child allowed that child to exit with code 0 and no recorded exception. The frame still exited with code 1. The cause of that exit and successful navigation remain open.

### Test limitations and cleanup

The debugger observed one content process at a time. The first and second child can behave differently. A logging race caused early cleanup in an earlier run and was corrected. Package and permission restoration succeeded after the final comparison. Firewall profiles stayed enabled throughout.

## 18. Outcome: the browser works

On 25 December 2026 the original browser rendered its first pages on Windows 11, and later that day it ran from an installer without a debugger. The [technical overview](technical-overview.md) explains each correction; this is the order in which things happened.

1. **Broker crash solved.** Watching the argument slot in memory showed that `RtlQueryPackageClaims` wrote into it. It reads an eighth argument that the 2015 broker does not pass. This replaces the RPC contract theory in sections 7, 11 and 16.
2. **Self-closing solved.** The browser had been calling "close" where it meant "tell me when the user closes".
3. **Page processes started.** Function numbers, the container interface and the missing capabilities were corrected one after another.
4. **White page solved.** The page was alive but not attached to the window. A test program without Edge reproduced the refusal and was used to find the shared visual method. With it, the local test page and an external site appeared.
5. **From debugger to files.** Until then, a debugger made the corrections in memory on every start. They became file edits made on the user's PC, and an installer and uninstaller were written around them.
6. **Second PC.** The first installer version worked there, including the restart.
7. **Coexistence confirmed.** The original EdgeHTML browser and Chromium-based Edge were open simultaneously on the tested Windows 11 build 26300.10253 system.
8. **Tabs solved.** A changed interface identifier had turned the whole tab row into a drag area.
9. **Links solved.** Links had worked under the debugger and failed without it. At first this was put down to function numbers, which was wrong. A test page that counted events showed that the button press was missing. Recording calls without a debugger led to the activation question that Windows asks on every click.
10. **Task Manager solved.** Its crash dumps led to one comparison with the name of the page program. Renaming the file was enough for Task Manager, and putting the name back inside the process kept the rest working.
11. **A release that could not be installed.** v0.2.0-alpha failed with every ISO. Two functions used the same variable name, and one ended up calling itself. Local tests had used an unpacked image and never took that path. The ISO path now has its own test.

### Lessons

- The place of a crash was rarely the place of the mistake.
- A debugger is part of the experiment. Here it hid a fault for hours.
- Small programs that reproduce one step without the browser gave the clearest answers.

What remains is listed in [open problems](../next-diagnostic.md).
