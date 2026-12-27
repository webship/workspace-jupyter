<p align="center"><img src="https://raw.githubusercontent.com/webship/jupyter-steps/2.0.x/assets/logo.svg" alt="Jupyter logo" width="120"></p>

# @webship.co/workspace-jupyter

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-jupyter) · [GitHub](https://github.com/webship/workspace-jupyter) · [Issues](https://github.com/webship/workspace-jupyter/issues) · [Releases](https://github.com/webship/workspace-jupyter/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Jupyter for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
notebook server in containers (JupyterLab with the Notebook pages at pinned releases, on its own Python, with the
notebooks of the step pack: a tea shop with made-up data, three notebooks and a CSV file, and its one login: a
password or a token), a tool that runs pip, Python, jupyter, a restart and the log of a server, the
[Jupyter step pack](https://github.com/webship/jupyter-steps) wired into the workspace's testing setup, and its
AI items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a server is a row like any other, so the row menus the core draws
(start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its servers with a file of its own
(`.ddev/config.jupyter.yaml`), so the Tests menu of the row asks the plugin for its test users: the one login (see
[The login](#the-login)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`. Each server brings its own language
in its containers: the builder puts uv (one binary, a pinned release from its archive checked against its sha256) in the project folder, uv fetches a standalone Python there and
installs the server's packages in `.venv/`, and the web container of a generic project runs the server as a daemon.
No image is built and nothing is added to the web image.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-jupyter --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate jupyter --with-needs                        # plugins.jupyter in settings.yml
bash core/scripts/plugins.sh --install jupyter                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure jupyter                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require jupyter --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove jupyter` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-jupyter-project.sh`, `cmd-tools-jupyter-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `jupyter-site-builder`, `jupyter-tester` | `ai-agents/` |
| The skill `jupyter-scenarios` | `ai-skills/` |
| The command `/jupyter-test` | `ai-commands/` |
| The prompts `jupyter-build-and-test`, `jupyter-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate jupyter --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install jupyter
```

Everything the builder runs for a server runs in containers, through the container tool the workspace already needs:
uv, Python, pip and the server run in the web container, and npm there fetches the notebooks and the server settings
from the step pack's package. The plugin asks for no command of its own on the machine (no Python on the host). Its
servers run on DDEV, the workspace's default runtime; the builder does not offer the other runtimes of the workspace
yet.

A server is one web container, capped at 1 GB (the server and a kernel or two take about 300 MB), and no database
container. Its Python and packages (about 400 MB) live in the project folder (`.uv/`, `.python/`, `.venv/`) and go
with it when it is removed.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-jupyter-project.sh` | The builder, in the Build list as **Jupyter (a JupyterLab notebook server, with the test notebooks)**, installed into every sites folder |
| `commands/cmd-tools-jupyter-cli.sh` | The run of a server: what it is, pip, Python and jupyter with its own Python, a restart, its log, its notebooks |
| `scripts/functions/fun-jupyter.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_jupyter_users`, `add_jupyter_users`, `cancel_jupyter_users`, `testing_configure_jupyter`) |
| `scripts/args/arg-jupyter.sh`, `arg-jupyter-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature a server gets when testing is set up |
| `ai/agents/jupyter-site-builder.md` | The agent that builds and maintains servers with these commands |
| `ai/agents/jupyter-tester.md` | The agent that writes and runs scenarios with the Jupyter step pack |
| `ai/skills/jupyter-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real server, three example features |
| `ai/commands/jupyter-test.md` | The slash command `/jupyter-test <site>`: set up, match every step, run, report |
| `ai/prompts/jupyter-build-and-test.md`, `jupyter-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Jupyter here |
| `features/jupyter.feature` | Scenarios for the dashboard's own browser suite |

The test site itself (`site/` of `@webship-js/jupyter-steps`: the notebooks and the server's settings) is not copied
here: the builder takes it from the step pack's package at the release line it pins (`^2.0.0`), so the server the
workspace builds is the one the pack's CI proves. `JUPYTER_STEPS_SOURCE=<a package tarball or a checkout of the pack>`
takes it from there instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a CMS

A notebook server has no database and one login, and DDEV has no project type for it. The plugin keeps the shape of
the reference and changes only this:

| | WordPress (the reference) | Jupyter |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=generic --webserver-type=generic`, no database container |
| Recognised by | The DDEV project type | The file `.ddev/config.jupyter.yaml`: the server as a daemon of the web container, the router's port, the releases, uv's folders, and the plugin's claim on the project |
| Language | PHP of the web image | The server's own Python, fetched by uv into the project folder (3.12 by default, `--python-version`) |
| Getting the code | `wp core download` | JupyterLab and the Notebook pages pinned in `requirements.txt`, installed by uv in `.venv/`; the step pack's notebooks (`--install`, else a first notebook) and server settings |
| Install | `wp core install` | The settings: autosave off, a closed notebook shuts its kernel down, no news and no extension manager; the server runs on port 8888 |
| Database | MariaDB | None: the notebooks are files in `notebooks/` |
| Accounts | WP-CLI | One login: a password (kept as its hash) or a token, in 0600 files of the project |
| Removing it | `ddev delete` | The same (its Python goes with the folder) |
| Tests menu of the row | Reads the project type | The plugin's claim: the core asks the plugin's list (`jupyter`), the handle `user` |

No public domain and no account anywhere: the server answers at `https://<name>.ddev.site` through the container
tool's router. JupyterLab and the Notebook pages are under the BSD 3-Clause licence.

## The login

The server has one login. `set_jupyter_users` gives the handle `user`, with the workspace's shared password; the
token is `webship-test-token`. Both are test values of a local site, kept in 0600 files of the project
(`.jupyter/password.hash`, `.jupyter/token`), never on a command line, and the logs tool leaves the token out.

- `--add-users` of the builder, **Add the test users** of the row's Tests menu, or
  `bash cmd-tools-add-users.sh jupytersite jupyter`: the server takes the workspace's password or the test token.
- Without `--add-users`, **Cancel the test users**, or `bash cmd-tools-cancel-users.sh jupytersite jupyter`: the
  login is held, a long random password and token that nobody is told.

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a server

```bash
cd ~/workspace/dev
bash cmd-jupyter-project.sh jupytersite --install --add-users                                      # the test notebooks and login
bash cmd-jupyter-project.sh jupytersite --lab-version 4.7.0 --notebook-version 7.7.0 --install --add-users
bash cmd-jupyter-project.sh jupytersite --python-version 3.13 --install --add-users                # another Python
bash cmd-jupyter-project.sh jupyterbare                                                            # a first notebook, the login held
```

| Flag | What it does |
| --- | --- |
| `--install` | The notebooks of the step pack: Welcome, Sales and Errors, with `data/sales.csv` and a README. Without it the same settings with a first notebook of its own |
| `--add-users` | The test login: the workspace's password, or the token `webship-test-token` |
| `--lab-version <X.Y.Z>` | The release of JupyterLab, `4.7.0` (the current one) by default |
| `--notebook-version <X.Y.Z>` | The release of the Notebook pages, `7.7.0` (the current one) by default |
| `--python-version <3.N>` | The Python uv fetches into the project, `3.12` by default |
| `--launch` | Open the server when it is ready |

The server answers at `https://jupytersite.ddev.site`. A project of the same name is deleted first. A build takes a
few minutes (uv fetches Python and the packages).

`ddev config`, `ddev start` and `ddev restart` run one at a time on the machine: the builder and its tool hold the
lock the dashboard and the core's ddev wrapper hold (`.ddev-router.lock` in the workspace folder; `WORKSPACE_DDEV_LOCK`
names another file), so two builds never recreate DDEV's router at once. The builder waits for the server by asking it
again, not by sleeping. Two optional keys in `core/config/plugin.jupyter.settings.yml` set how long: `wait` (the
seconds it waits for the server to answer, 300 by default) and `lock_wait` (the seconds it waits for the lock, 1800).

### Work on a server

```bash
bash cmd-tools-jupyter-cli.sh jupytersite                              # releases, Python, address, answering
bash cmd-tools-jupyter-cli.sh jupytersite --pip "list"                 # pip with the server's own Python, in the web container
bash cmd-tools-jupyter-cli.sh jupytersite --python="--version"         # the server's own Python
bash cmd-tools-jupyter-cli.sh jupytersite --jupyter "kernelspec list"  # its jupyter command
bash cmd-tools-jupyter-cli.sh jupytersite --restart                    # the server started again
bash cmd-tools-jupyter-cli.sh jupytersite --logs                       # the end of the web container's log, without the token
bash cmd-tools-jupyter-cli.sh jupytersite --files                      # the notebooks with checksums, to compare runs
```

A value of `--pip`, `--python` or `--jupyter` that starts with a dash is joined to the flag with `=`
(`--python="--version"`), or the tool takes it for an option of its own.

### Test a server

```bash
bash cmd-tools-testing.sh jupytersite                  # webship-js, the step pack, the login, the address, a first feature
bash cmd-tools-testing.sh jupytersite --run            # run the suite in the container
bash cmd-tools-testing.sh jupytersite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a server of this plugin it also adds `@webship-js/jupyter-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the login (the handle
`user` with the workspace's password and the test token), the tags that keep the pack's assertions that must fail
out of a normal run, the pack's run length (`notebooks.runWait`, in seconds), the browser's console lines of a refused
login and an ended session to leave out, and the server's address in place of the starter's `http://localhost:8080`.
It places `tests/features/site.feature` when the project has none. Run it again and it adds what is missing and keeps
what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `jupyter-scenarios` lists them
by area):

```gherkin
Feature: The data notebook
  Scenario: Run it from the top
    Given I am logged in as "user"
    When I open "Sales.ipynb" in the file browser
    And I run all cells
    Then cell 2 should show the output "5 rows"
    And cell 3 should show the output "tea: 5"
    When I close the "Sales.ipynb" tab without saving
```

`tests/features/site.feature` and the features of the step pack pass on a server built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `jupyter-site-builder` | Build, maintain or remove a server with the commands above, in containers only |
| Agent | `jupyter-tester` | Set the testing stack up, look at the server in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never writes a platform name into a step phrase |
| Skill | `jupyter-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the traps found on a real server, and three features that pass on a server with the test notebooks |
| Command | `/jupyter-test <site> [feature or @tag]` | Run the suite of a server from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `jupyter-build-and-test` | Start a session that builds a server, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `jupyter-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a server |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh jupyter-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh jupyter-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh jupyter-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/jupyter.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

---

Logo: the Jupyter icon from [Simple Icons](https://simpleicons.org) 16.37.0 (CC0-1.0), filled with the brand colour the set lists (#F37626), shown from the step pack's repository.
