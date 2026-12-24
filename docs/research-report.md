# Research report: EdgeHTML on current Windows

## Summary

The original Windows 10 RTM EdgeHTML application has been made to start far enough to exercise its packaged application and BrowserBroker integration on a current Windows 11 build. Captures now show the original browser window rendering, but navigation still crashes. The latest useful diagnostic boundary is a BrowserBroker COM/RPC call: the request reaches the server, but the broker fails during NDR parameter cleanup. A stable session and successful external page load have not been established.

## Observations

1. **The launch path is real.** Packaged activation starts the legacy Edge process and reaches the BrowserBroker integration. This distinguishes the current blocker from a simple missing executable or an activation request that never launches the app.
2. **The broker receives a COM/RPC request.** Tracing identified the BrowserBroker factory interface (`IBrowserBrokerFactory`, IID `{2DCC0BD5-890B-401C-9801-23B043FF491A}`) and operation 3 in the observed path.
3. **The broker fails during RPC cleanup.** The captured failure path goes through `NdrStubCall2`, `NdrpFreeParams`, `NdrOleFree`, and heap freeing, followed by fail-fast `0xC0000409` (subcode `0x23`). The observed `NdrOleFree` argument was `0x3`. This is evidence of a marshalling/ownership incompatibility or invalid data reaching cleanup; it does not by itself identify which side supplied the invalid value or prove memory corruption.
4. **One client-side DLL substitution was insufficient.** Loading the RTM OLEAUT32 in the client did not eliminate the broker-side failure.
5. **The RTM RPC-runtime test is inconclusive.** Staging the RTM RPCRT4 was followed by activation failure `0x8027025B` before either target process was observed. There is no evidence from that run that the RTM RPC runtime loaded or handled the call.

## What this does and does not establish

The evidence narrows the next investigation to the COM proxy/stub contract, NDR format and ownership rules, and the exact parameter values at the broker boundary. It does not yet prove that a particular Windows 11 RPC defect is responsible. It also does not establish that bypassing BrowserBroker would be safe or sufficient; EdgeHTML uses broker-mediated platform services as part of its normal startup.

The test runs were page-free. The report deliberately omits machine and user paths, account and package SIDs, process identifiers, certificate details, exact run times, raw traces, dumps, and command lines. No Microsoft executable, DLL, manifest, resource package, or other Microsoft-authored asset is distributed here.
