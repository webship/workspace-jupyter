/**
 * Jupyter for Webship Workspace: a platform plugin (notebook servers: JupyterLab with the Notebook pages).
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/jupyter/ (with the first feature of a server),
 * and its AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills,
 * the command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in
 * the Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any
 * other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A notebook server is a DDEV project of type generic: the plugin claims it with
 * .ddev/config.jupyter.yaml, and the core's tools call its functions under jupyter.
 */
export const PLATFORM = 'jupyter';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-jupyter-project.sh', 'cmd-tools-jupyter-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['jupyter-site-builder', 'jupyter-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['jupyter-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['jupyter-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['jupyter-build-and-test', 'jupyter-scenarios-for-an-area'];

/** What the assistant is told about Jupyter in this workspace. */
export function assistantContext(): string {
  return [
    'Jupyter (a plugin, @webship.co/workspace-jupyter): a notebook server is built with',
    '`bash cmd-jupyter-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'JupyterLab with the Notebook pages at pinned releases (4.7.0 and 7.7.0 by default, `--lab-version`, `--notebook-version`)',
    'on its own Python (3.12 by default, `--python-version`), which uv fetches into the project folder (.uv/, .python/, .venv/),',
    'so no image is built; a DDEV project of type generic (the web container capped at 1 GB) runs the server as a daemon at',
    'https://<name>.ddev.site. `--install` adds the notebooks of the step pack @webship-js/jupyter-steps (a tea shop with',
    'made-up data: Welcome, Sales, Errors and a CSV file); without it a first notebook to build on.',
    'The server has one login: `--add-users` gives it the workspace\'s password or the token webship-test-token (the handle',
    'user in tests); without it the login is held, and `cmd-tools-add-users.sh <name> jupyter` gives it later.',
    '`bash cmd-tools-jupyter-cli.sh <name>` says what the server is; `--pip <args>` runs pip with its Python, `--python <args>`',
    'runs its Python, `--jupyter <args>` its jupyter command, `--restart` starts it again, `--logs` shows its log (no token),',
    '`--files` lists the notebooks with checksums.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Jupyter step pack; `--run` runs the suite.',
    `For Jupyter work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the open-source server (BSD-3-Clause): never a hosted notebook service, a paid package or a sign-in to any vendor.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
