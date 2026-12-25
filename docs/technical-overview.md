# Technical overview

## System path under investigation

```mermaid
flowchart LR
    A[Packaged activation] --> B[EdgeHTML-era MicrosoftEdge.exe]
    B --> C[Legacy eModel]
    C --> D[COM activation]
    D --> E[BrowserBroker server]
    E --> F[RPC proxy/stub and NDR]
    F --> G[Windows RPC runtime]
```

The diagram is a simplified view of the observed startup path. It does not claim that all browser services or all COM interfaces have been mapped.

## Components

- **Packaged activation (PLM/AppX):** supplies the application identity and launch context expected by this generation of Edge. A direct executable launch is not equivalent to packaged activation.
- **Legacy Edge and XAML:** the original browser executable enters its desktop-frame startup path and initializes UI/platform components. A process appearing briefly only proves that startup began.
- **BrowserBroker COM server:** a separate broker process is requested through COM. The observed factory call uses `IBrowserBrokerFactory`, IID `{2DCC0BD5-890B-401C-9801-23B043FF491A}`.
- **RPC proxy/stub and NDR:** COM marshals the request between client and broker. The proxy/stub's interface description determines how arguments are encoded, decoded, and released.
- **RPC/OLE memory ownership:** unmarshalled values must be freed according to the contract and allocator expected by the proxy/stub and runtime. A value that is valid in one generation or allocator context may be invalid in another, but the current evidence does not prove that this is the specific defect.

## Failure boundary

The useful observation is that the broker receives the call and then fails in the server-side NDR cleanup path (`NdrStubCall2` → `NdrpFreeParams` → `NdrOleFree` → heap free). The process terminates through a fail-fast path. This makes the proxy/stub ABI, allocator contract, and actual unmarshalled argument values the best next areas to compare between the RTM and current stacks.

An `NdrOleFree` argument of `0x3` is suspicious in this context, but an argument value alone is not enough to conclude that a pointer was corrupted: the interface format, call frame, and ownership annotations must be interpreted together. Likewise, `0xC0000409` denotes fail-fast termination and is not, by itself, proof of a stack-buffer overwrite.

## Tests and interpretation

| Experiment | Observation | Interpretation |
| --- | --- | --- |
| Load RTM OLEAUT32 in the client | Broker still failed in NDR cleanup | A client-side OLE Automation swap alone is insufficient |
| Stage RTM RPCRT4 | Activation failed before target processes were observed | Runtime loading and RPC behavior remain unverified |

## Next evidence needed

1. Decode the exact interface procedure format and parameter attributes for the observed factory operation.
2. Capture the marshalled and unmarshalled argument values, their lengths, and ownership/free annotations on both sides.
3. Compare the relevant RTM proxy/stub and runtime behavior against the current stack in a controlled, reversible test.
4. Reproduce the successful no-page startup and window rendering milestone, then compare later navigation behavior.

## Limits

This is an experimental compatibility investigation, not a supported port. The original browser window has been captured rendering, but navigation still crashes; a stable session, successful page load, or safe coexistence with all Windows 11 components has not been demonstrated. The repository includes an experimental installer under `installer/`, but it has not completed a full run. The same corrections worked when applied to the running browser on one Windows 11 build 26300 test PC using a Japanese ISO; the installer itself has only passed offline checks, and other Windows builds and ISO languages are untested. No raw traces or dumps are included.
