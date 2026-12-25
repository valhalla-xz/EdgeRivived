# EdgeRevived

**Research project**

This project investigates whether the original Microsoft EdgeHTML browser from the Windows 10 RTM era can run on a current Windows 11 system. The target is the original `MicrosoftEdge.exe` and its platform integration, including BrowserBroker. It is not Chromium-based Microsoft Edge, a WebView replacement, or a browser rewrite.

## Status

The legacy executable can be activated in a packaged test environment, and investigation has reached its BrowserBroker COM/RPC path. Current evidence points to a failure while the modern RPC runtime unmarshals/frees parameters in the broker process. Replacing the client-side OLE Automation DLL did not remove the failure. The original browser window has been captured rendering, but navigation still crashes and neither a stable session nor a successful page load has been demonstrated.

## Window rendering captures

The original EdgeHTML browser window is visible and rendering below. Navigation still crashes, so these captures demonstrate window rendering and basic UI, not a stable browser session or successful external page load.

![EdgeHTML RTM browser window displaying its start page](docs/images/edgehtml-start-page.jpeg)

*The original browser window and start page are visible on Windows 11.*

![EdgeHTML RTM browser window displaying Reading View settings and app information](docs/images/edgehtml-reading-settings.jpeg)

*The Reading View settings and EdgeHTML RTM Broker Test app information are visible.*

## Documents

- [Research report](docs/research-report.md) — sanitized findings and limits
- [Development history](docs/development-history.md) — long-form timeline, experiments, and interpretation
- [Technical overview](docs/technical-overview.md) — components, activation, and RPC path
- [Diagnostic handoff](next-diagnostic.md) — short current-state pointer

Japanese versions: [README_JA.md](README_JA.md)

## Scope and safety

This repository includes project documentation and an experimental installer toolchain under `installer/`. It intentionally excludes Microsoft binaries, extracted operating-system files, package images, signing material, and raw traces or dumps. Testing has involved non-default developer and compatibility settings on a Windows host; the compatibility documents do not provide a ready-to-run setup procedure. Do not treat this work as a supported configuration or deploy it on a production machine.

## License

See [LICENSE](LICENSE). The license applies to original project documentation and does not grant rights to Microsoft software or other third-party material.
