---
name: jupyter-scenarios
description: Write webship-js scenarios for a JupyterLab notebook server in the Webship Workspace from phrases that exist — the step pack's steps by area (the login by password or token, the menus, side panels, tabs and launcher, the file browser, the cells with their runs, outputs and errors, saving, and the kernel), the traps found on a real server, and three features that pass on a server built with the test notebooks. Use when writing or fixing a scenario for a notebook server, choosing a step for a cell, a file or the kernel, or turning a manual check of a notebook into a feature.
---

# jupyter-scenarios

Scenarios for a server built with the Jupyter plugin (`bash cmd-jupyter-project.sh <site> --install --add-users`,
the notebooks and the test login of the step pack) in a container-based workspace (DDEV by default), tested with
webship-js and `@webship-js/jupyter-steps` once `bash cmd-tools-testing.sh <site>` set the project up. Every phrase
below exists in the pack or in webship-js; a scenario names no platform.

## The login

The server has one login, by the handle `user` of `cucumber.js`: its password or its token. Never create an account
in a suite.

```gherkin
Given I am logged in as "user"
When I log in as "user" with the token
When I try to log in with the password "not-the-password"
Then the login should be refused with "Invalid credentials"
Then I should be logged in
When I log out
Then I should not be logged in
```

## The frame

```gherkin
When I open the notebook app
When I open the notebook app at "/lab/tree/Welcome.ipynb"
When I choose "Run All Cells" from the "Run" menu
When I open the "Table of Contents" side panel
Then the "File Browser" side panel should not be open
Then the "Welcome.ipynb" tab should be open
When I switch to the "Launcher" tab
When I close the "README.md" tab
When I close the "Welcome.ipynb" tab without saving
Then the "Prices.ipynb" tab should not have unsaved changes
When I start "Python 3 (ipykernel)" from the "Notebook" section of the launcher
```

The app's dialogs are modal: `Then I should see "Save changes in" in the modal`, `When I click "Discard" in the modal`.

## The file browser

```gherkin
Then the file browser should list "Welcome.ipynb"
Then the file browser should not list "Untitled.ipynb"
When I open "data" in the file browser
Then the file browser should show the folder "data"
When I go to the top folder in the file browser
When I make the folder "reports" in the file browser
When I rename "reports" to "archive" in the file browser
When I delete "archive" in the file browser
When I upload "notes.txt" in the file browser
```

## Cells and their runs

Cells are counted from 1, from the top. A run step waits for the kernel to be ready, then for the run to end.

```gherkin
Then the notebook should have 4 cells
Then cell 1 should be a "Markdown" cell
Then cell 1 should show the text "Tea shop notebook"
Then cell 2 should contain "prices"
When I write "print(6 * 7)" in cell 2
When I run cell 2
Then cell 2 should have run
Then cell 2 should show the output "42"
When I run all cells
Then cell 3 should show the error "ZeroDivisionError"
Then cell 4 should not have run
Then cell 2 should show no output
When I add a "Code" cell below cell 4
When I change cell 5 to "Markdown"
When I delete cell 5
When I save the notebook as "Prices.ipynb"
When I save the notebook
```

`When I write in cell 3:` takes lines of code as a doc string, indents kept.

## The kernel

```gherkin
When I wait for the kernel to be idle
Then the kernel should be "idle"
When I restart the kernel
When I interrupt the kernel
When I shut down all kernels
Then the server should run 0 kernels
```

## Traps found on a real server

- A new kernel ignores a run asked for while it starts: the run steps wait for it; after a run started another way
  (the Run menu), add `When I wait for the kernel to be idle`.
- Opening a notebook can mark it changed (the kernel fills in its language details): close it `without saving`.
- Never save an original notebook: a second run would find other outputs. Save only a notebook the scenario made, then
  delete it.
- A new notebook asks for its name on its first save: `When I save the notebook as "<name>.ipynb"`.
- Run the last cell with the pack's `I run cell <n>`: the toolbar's "Run this cell and advance" adds a cell below it.
- The single-notebook pages (`/notebooks/<name>.ipynb`, `/tree`) take the same cell and file-list steps.

## Three features

- [`examples/notebook.feature`](examples/notebook.feature): the cells of a notebook, a run, an output and an error.
- [`examples/files.feature`](examples/files.feature): the file browser: a folder, a new folder, an upload, deletes.
- [`examples/new-notebook.feature`](examples/new-notebook.feature): a new notebook from the launcher, saved with a
  name, then deleted.

Copy them into `tests/features/` of a project of a server built with `--install --add-users` and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/notebook.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For notebook servers.** Start with `ch07-waiting-dynamic-content.md` (waiting on the app's own signals, never on
  the clock) and `ch06-form-testing-recipes.md` (the login form and the fields of the app).
