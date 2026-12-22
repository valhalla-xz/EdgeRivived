# Diagnostic handoff

This file is a concise pointer to the sanitized public notes. The detailed working log remains outside this repository because it contains host-specific paths, identifiers, raw events, and experiment artifacts.

## Current state

- Packaged activation reaches the legacy Edge startup and BrowserBroker COM/RPC path.
- The observed broker failure occurs during NDR parameter cleanup and ends in fail-fast.
- Loading RTM OLEAUT32 in the client did not fix the broker failure.
- The RTM RPCRT4 attempt did not reach a point where runtime loading or RPC behavior could be verified.
- No stable interactive browser window or successful page load has been demonstrated.

See [the research report](docs/research-report.md) and [technical overview](docs/technical-overview.md) for the sanitized evidence and next investigation steps.
