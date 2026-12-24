# Diagnostic handoff

This file is a concise pointer to the sanitized public notes. The detailed working log remains outside this repository because it contains host-specific paths, identifiers, raw events, and experiment artifacts.

## Current state

- Packaged activation reaches the legacy Edge startup and BrowserBroker COM/RPC path.
- The observed broker failure occurs during NDR parameter cleanup and ends in fail-fast.
- Loading RTM OLEAUT32 in the client did not fix the broker failure.
- The RTM RPCRT4 attempt did not reach a point where runtime loading or RPC behavior could be verified.
- Captures show the original browser window rendering, but navigation still crashes; a stable session and successful page load have not been demonstrated.

See [the research report](docs/research-report.md) and [technical overview](docs/technical-overview.md) for the sanitized evidence and next investigation steps.
