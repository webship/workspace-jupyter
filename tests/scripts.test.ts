import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-jupyter.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. A server
 * of this plugin has the builder's .ddev/config.jupyter.yaml; `installed` says whether it was built with --install (the
 * notebooks of the step pack).
 */
function project(kind: 'jupyter' | 'drupal', installed = true) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'jupyter-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind === 'jupyter') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.jupyter.yaml'), 'web_environment:\n  - JUPYTERLAB_RELEASE=4.7.0\n');
    if (installed) {
      fs.mkdirSync(path.join(dir, 'notebooks'), { recursive: true });
      fs.writeFileSync(path.join(dir, 'notebooks', 'Welcome.ipynb'), '{"cells": [{"source": ["# Tea shop notebook"]}]}\n');
    }
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.22' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'jupyter');
  fs.mkdirSync(plugin, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing/site.feature'), path.join(plugin, 'site.feature'));
  return { root, dir, scripts };
}

/** Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines. */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  if [ ! -t 0 ] ; then cat > /dev/null ; fi ;',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the server has one login: the handle user with the workspace password, and the core\'s tools find its functions', () => {
  const p = project('jupyter');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const list = bash('set_jupyter_users ; echo "${users[*]} ${user_user_name} ${user_user_mail}"', env);
  assert.strictEqual(list.status, 0, list.stderr);
  assert.strictEqual(list.stdout.trim(), 'user user user@example.com');
  // The core's add tool turns a dash into an underscore and its cancel tool keeps the name as given (webship/workspace#1154):
  // the plugin's name has no dash, so both find the same functions.
  for (const fn of ['add_${distribution_name}_users', 'cancel_${distribution_name//-/_}_users']) {
    const r = bash(`distribution_name=jupyter ; declare -f ${fn} > /dev/null && echo found`, env);
    assert.strictEqual(r.stdout.trim(), 'found', fn);
  }
});

test('adding the users writes the login in 0600 files and never puts the password on a command line', () => {
  const p = project('jupyter');
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log };
  fs.mkdirSync(path.join(p.dir, '.jupyter'), { recursive: true });
  const r = bash('jupyter_wait() { : ; } ; set_jupyter_users ; add_jupyter_users', env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(r.stdout, /takes the workspace's password, or the token webship-test-token/);
  const token = path.join(p.dir, '.jupyter', 'token');
  assert.strictEqual(fs.readFileSync(token, 'utf8'), 'webship-test-token');
  assert.strictEqual(fs.statSync(token).mode & 0o777, 0o600, 'the token file is the owner\'s only');
  assert.strictEqual(fs.statSync(path.join(p.dir, '.jupyter', 'password')).mode & 0o777, 0o600, 'the password file is the owner\'s only');
  const ran = fs.readFileSync(log, 'utf8');
  assert.doesNotMatch(ran, /dD\.123123ddd/, 'the password is on no command line');
  assert.match(ran, /from jupyter_server\.auth import passwd/, 'the server keeps the hash of the password');
  assert.match(ran, /supervisorctl restart webextradaemons:jupyter/, 'the server starts again with the login');
});

test('the builder refuses a release that is not one and a bad name, before it changes anything', () => {
  const p = project('jupyter');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const lab = bash(`${fn} jupyter_build`, { ...env, PROJECT_NAME: 'site2', LAB_VERSION: 'latest' });
  assert.notStrictEqual(lab.status, 0);
  assert.match(lab.stdout, /--lab-version takes a release such as 4\.7\.0/);
  const nb = bash(`${fn} jupyter_build`, { ...env, PROJECT_NAME: 'site2', NOTEBOOK_VERSION: '7' });
  assert.notStrictEqual(nb.status, 0);
  assert.match(nb.stdout, /--notebook-version takes a release such as 7\.7\.0/);
  const py = bash(`${fn} jupyter_build`, { ...env, PROJECT_NAME: 'site2', PYTHON_VERSION: '2.7.18' });
  assert.notStrictEqual(py.status, 0);
  assert.match(py.stdout, /takes a Python such as 3\.12/);
  const name = bash(`${fn} jupyter_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  for (const r of [lab, nb, py, name]) assert.doesNotMatch(r.stdout, /dropped/, 'nothing was dropped');
});

test('the serve script runs the server with the project\'s own Python and configuration, reads the token from its file, and parses', () => {
  const p = project('jupyter');
  const r = bash(`jupyter_write_ddev_config "${p.dir}" 4.7.0 7.7.0 3.12`);
  assert.strictEqual(r.status, 0, r.stderr);
  const serve = fs.readFileSync(path.join(p.dir, '.jupyter', 'serve.sh'), 'utf8');
  assert.match(serve, /^JUPYTER_TOKEN="\$\(cat \.jupyter\/token\)"$/m, 'the token from its file, not from a command line');
  assert.match(serve, /exec \.venv\/bin\/jupyter-lab --config "\$here\/\.jupyter\/jupyter_server_config\.py"$/m);
  assert.match(serve, /JUPYTER_CONFIG_DIR="\$here\/\.jupyter\/config"/, 'never a person\'s own ~/.jupyter');
  const ignore = fs.readFileSync(path.join(p.dir, '.gitignore'), 'utf8');
  for (const f of ['.venv/', '.jupyter/token', '.jupyter/password.hash']) assert.ok(ignore.split('\n').includes(f), `${f} is not committed`);
  const r2 = spawnSync('bash', ['-n', path.join(p.dir, '.jupyter', 'serve.sh')], { encoding: 'utf8' });
  assert.strictEqual(r2.status, 0, r2.stderr);
  assert.match(fs.readFileSync(path.join(p.dir, '.ddev', 'config.jupyter.yaml'), 'utf8'), /JUPYTERLAB_RELEASE=4\.7\.0\n  - NOTEBOOK_RELEASE=7\.7\.0\n  - JUPYTER_PYTHON=3\.12/);
});

test('without --install the server gets a first notebook of its own, a valid one', () => {
  const p = project('jupyter', false);
  const r = bash(`jupyter_write_starter "${p.dir}"`);
  assert.strictEqual(r.status, 0, r.stderr);
  const nb = JSON.parse(fs.readFileSync(path.join(p.dir, 'notebooks', 'Start.ipynb'), 'utf8'));
  assert.strictEqual(nb.nbformat, 4);
  assert.strictEqual(nb.nbformat_minor, 5);
  for (const c of nb.cells) assert.ok(c.id, 'each cell has the id nbformat 4.5 asks for');
});

test('the testing hook adds the pack, the tags, the login, the run length, the console noise and the address, once', () => {
  const p = project('jupyter');
  fs.writeFileSync(path.join(p.dir, 'cucumber.js'), SCAFFOLD.replace("      launchUrl:", "      javascript: { mode: 'fail', levels: ['error'] },\n      launchUrl:"));
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_jupyter "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/jupyter-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/jupyter-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/, 'the assertions that must fail are left out');
  assert.match(cucumber, /user: \{ password: 'dD\.123123ddd', token: 'webship-test-token' \},/, 'the login of the server');
  assert.match(cucumber, /notebooks: \{ runWait: 30 \},/, 'the run length of the pack');
  assert.match(cucumber, /ignore: 'status of \(401\|403\)'/, 'the console lines of a refused login left out');
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the server');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /Given I am logged in as "user"/, 'a first feature');
  // A second run adds nothing and resets nothing.
  const again = bash(`testing_configure_jupyter "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook gives a scaffold with no javascript setting one that leaves the login noise out', () => {
  const p = project('jupyter');
  const r = bash(`testing_configure_jupyter "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /javascript: \{ mode: process\.env\.WEBSHIP_JS_ERROR_MODE \|\| 'warn', levels: \['error'\], ignore: 'status of \(401\|403\)' \},/);
  assert.strictEqual((cucumber.match(/javascript:/g) || []).length, 1, 'one javascript setting');
});

test('a server built without --install: the hook says its first feature needs the notebooks', () => {
  const p = project('jupyter', false);
  const r = bash(`testing_configure_jupyter "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.match(r.stdout, /built without --install/);
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_jupyter "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
