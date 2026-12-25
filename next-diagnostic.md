# Open problems

[日本語](next-diagnostic_JA.md)

The browser runs. These are the next things to look at. Background: [technical overview](docs/technical-overview.md).

1. **Installation from an ISO.** v0.2.0-alpha stopped with "image already exists" for every ISO. The error is fixed and has an automatic test, but a complete installation from a real ISO still has to be confirmed.
2. **Developer tools are blank.** Version `.105` adds the missing language files. Check whether the content appears now.
3. **A background window is not raised by a click on its page.** Direct requests from the page, browser and broker processes were refused. Clicking a tab or the top bar works.
4. **Tab key shows no focus frame on links.**
5. **Other PCs.** Windows builds other than 26300 and ISO languages other than Japanese need reports.

Do not test clicks with a debugger attached: it hides the problem.
