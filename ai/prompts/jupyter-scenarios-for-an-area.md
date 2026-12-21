Write and run the webship-js scenarios of one area of a JupyterLab notebook server (the login, the file browser, the cells and their runs, the kernel, the menus, panels and tabs), from the step pack's own phrases.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Write and run the scenarios of <area> for the notebook server <site> of this sites folder
# ~/workspace/<dev|test|sandboxes|demos> · https://<site>.ddev.site · container-based (DDEV by default)
# the area: <the login|the file browser|the cells and their runs|the kernel|the menus, panels and tabs>
# every phrase from the step pack or webship-js (the jupyter-scenarios skill lists them by area): never invent a step, never name the platform in a step phrase
# never create or delete an account in a suite; never save an original notebook; the suite leaves the notebooks as it found them
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-tools-testing.sh <site>
   (once: webship-js, the step pack, the login, the address)
2. Open the server in the Playwright MCP browser, in a tab of your own, and go to the area; note the names of the files, the cells of the notebooks and their outputs, the titles of the panels, the menu items and the texts of the dialogs.
3. Write tests/features/<area>.feature from those notes: one scenario per behaviour.
4. bash cmd-tools-jupyter-cli.sh <site> --files
5. bash cmd-tools-testing.sh <site> --dry-run --path tests/features/<area>.feature
6. bash cmd-tools-testing.sh <site> --run --path tests/features/<area>.feature
7. Run it a second time, then bash cmd-tools-jupyter-cli.sh <site> --files again: it must pass again, and the list must match step 4.

If a scenario fails, read its message and its screenshot, look at the page again in the browser, then fix the scenario, not the step pack.
When the feature is green twice: the scenarios, the steps, and anything the server did that surprised you.
"""
```
