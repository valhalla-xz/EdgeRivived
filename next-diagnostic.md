# Open problems

[日本語](next-diagnostic_JA.md)

The browser runs. These are the next things to look at. Background: [technical overview](docs/technical-overview.md).

1. **Task Manager closes.** It stops deliberately when it meets a window of a process named `MicrosoftEdgeCP.exe`. Renaming the page process should avoid it, but several of the 2015 files contain that name.
2. **Developer tools are blank.** The 2015 tool libraries load without a crash. The next step is to find out whether the tool page itself is loaded.
3. **A background window is not raised by a click on its page.** Direct requests from the page, browser and broker processes were refused. Clicking a tab or the top bar works.
4. **Tab key shows no focus frame on links.**
5. **Other PCs.** Windows builds other than 26300 and ISO languages other than Japanese need reports. The automatic ISO search has not been run on a complete installation yet.

Do not test clicks with a debugger attached: it hides the problem.
