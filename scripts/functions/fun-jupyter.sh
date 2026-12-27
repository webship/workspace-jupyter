#!/usr/bin/env bash

# Jupyter for the Webship Workspace: make a notebook server in containers (JupyterLab with the Notebook
# pages, at pinned releases, on the project's own Python), add the test notebooks of the step pack (a tea
# shop with made-up data: three notebooks and a CSV file, read with the standard library), give it its one
# login (a password and a token), run it, run pip, python and jupyter on it, and wire its step pack into
# the testing setup.
#
# Placed by `plugins.sh --install jupyter` in core/scripts/plugins/jupyter/functions/, where bootstrap
# sources it after the core's own functions. Everything runs in the project's container (DDEV by default),
# never on the host: the server brings its own language. uv (one binary, put in the project's .uv/)
# fetches a standalone Python into .python/ and installs the server's packages in .venv/, all in the
# project folder, so no image is built and nothing is added to the web image. The web container runs the
# server as a daemon on port 8888; the router sends the project's address to it.
#
# DDEV has no project type for a notebook server, so the project is recognised by a file
# (.ddev/config.jupyter.yaml, written by the builder), and four names are the ones the core's tools look
# for:
#   set_jupyter_users          the one login of the server: user     (cmd-tools-add-users.sh <project> jupyter)
#   add_jupyter_users          gives the server the workspace's password and the test token
#   cancel_jupyter_users       holds the server: a long random password and token kept in the project
#   testing_configure_jupyter  the step pack in the testing stack    (cmd-tools-testing.sh <project>)

# The step pack a server is tested with, the release line it is required at, and where the test notebooks
# and the server's settings come from: the pack's site/ folder, from npm, or from the tarball or folder
# JUPYTER_STEPS_SOURCE names.
readonly JUPYTER_STEPS_PACKAGE='@webship-js/jupyter-steps';
readonly JUPYTER_STEPS_VERSION='^2.0.0';

# The releases the server is made with (the ones the step pack was proven on), and the Python uv fetches.
readonly JUPYTER_DEFAULT_LAB='4.7.0';
readonly JUPYTER_DEFAULT_NOTEBOOK='7.7.0';
readonly JUPYTER_DEFAULT_PYTHON='3.12';

# The port the server listens on in the web container.
readonly JUPYTER_PORT='8888';

# The uv the server's Python and packages are installed with: a pinned release from its release archive, checked
# against its sha256 before it is unpacked (never a script piped into a shell). A newer one: its version and the
# sha256 of both archives (uv-<arch>-unknown-linux-gnu.tar.gz.sha256 on the release page).
readonly JUPYTER_UV_RELEASE='0.14.0';
readonly JUPYTER_UV_SHA256_X86_64='5ef099434875a9c9178db4c6d058b829f9b0619aaf9258ee38dec848acc216b9';
readonly JUPYTER_UV_SHA256_AARCH64='8c02faed8eca1fba99194a9ee56c4795ff78d894bb28559cc2898257d7a88fef';

# The test token of the server (the step pack's cucumber.js names it): a test value of a local site.
readonly JUPYTER_TEST_TOKEN='webship-test-token';

# The server has one login: its password (the workspace's shared password) or its token. The handle is
# `user`, as in the step pack's cucumber.js.
function set_jupyter_users() {
  users=(user);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
    printf -v "user_${user}_role" '%s' "${user}" ;
  done
}

# Is this folder a server of this plugin? The builder leaves .ddev/config.jupyter.yaml in it.
function jupyter_is_project() {
  [ -f "${1}/.ddev/config.jupyter.yaml" ] ;
}

# Were the test notebooks of the step pack added (--install)? Welcome.ipynb is the "Tea shop notebook".
function jupyter_is_installed() {
  [ -f "${1}/notebooks/Welcome.ipynb" ] && grep -q 'Tea shop notebook' "${1}/notebooks/Welcome.ipynb" ;
}

# Go to the project a tool was asked about, or say why not.
function jupyter_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! jupyter_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a Jupyter project (it has no .ddev/config.jupyter.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# What the container tool is told about the server: the router sends the project's address to the server on
# port 8888 (WebSockets included), which the web container runs as a daemon with the project's own Python.
# The web container is capped at 1 GB (the server and a kernel or two take about 300 MB).
function jupyter_write_ddev_config() {
  local project_path="$1" lab="$2" notebook="$3" python="$4";
  mkdir -p "${project_path}/.ddev" "${project_path}/.jupyter" || return 1 ;
  cat > "${project_path}/.ddev/config.jupyter.yaml" <<YAMLEOF
# A notebook server in this project. Written by the Jupyter builder of the workspace; build again rather
# than editing by hand. The web container serves no files of its own: the router sends ports 80 and 443 of
# the project's address to the server on port ${JUPYTER_PORT}, which the web container runs as a daemon with
# the project's own Python (.venv/, made by uv from .uv/ with the Python in .python/).
web_extra_exposed_ports:
  - name: jupyter
    container_port: ${JUPYTER_PORT}
    http_port: 80
    https_port: 443
web_extra_daemons:
  - name: jupyter
    command: "bash /var/www/html/.jupyter/serve.sh"
    directory: /var/www/html
web_environment:
  - JUPYTERLAB_RELEASE=${lab}
  - NOTEBOOK_RELEASE=${notebook}
  - JUPYTER_PYTHON=${python}
  - UV_PYTHON_INSTALL_DIR=/var/www/html/.python
  - UV_CACHE_DIR=/var/www/html/.uv/cache
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.jupyter-memory.yaml" <<'YAMLEOF'
# A memory cap, so a build on a shared machine never takes more than its share.
# Written by the Jupyter builder of the workspace.
services:
  web:
    mem_limit: 1g
YAMLEOF
  cat > "${project_path}/.jupyter/serve.sh" <<'SHEOF'
#!/usr/bin/env bash
# Runs the notebook server of the project, with its token read from a 0600 file and the configuration of the
# project only. Before the install is there it stops at once: the builder starts it again when it is. Written by the
# Jupyter builder of the workspace.
here=/var/www/html
cd "$here" && [ -x .venv/bin/jupyter-lab ] && [ -s .jupyter/password.hash ] && [ -s .jupyter/token ] || exit 1
JUPYTER_TOKEN="$(cat .jupyter/token)"
export JUPYTER_TOKEN
export JUPYTER_ROOT="$here/notebooks" JUPYTER_PASSWORD_HASH_FILE="$here/.jupyter/password.hash"
export JUPYTER_CONFIG_DIR="$here/.jupyter/config" JUPYTER_RUNTIME_DIR="$here/.jupyter/runtime"
export JUPYTER_WORKSPACES=/tmp/jupyter-workspaces JUPYTER_USER_SETTINGS=/tmp/jupyter-user-settings
exec .venv/bin/jupyter-lab --config "$here/.jupyter/jupyter_server_config.py"
SHEOF
  chmod +x "${project_path}/.jupyter/serve.sh" ;
  # The project's Python and packages are rebuilt by the builder, and the login files stay on this machine.
  cat > "${project_path}/.gitignore" <<'GITEOF'
.venv/
.python/
.uv/
.ipynb_checkpoints/
.jupyter/token
.jupyter/password
.jupyter/password.hash
.jupyter/runtime/
node_modules/
GITEOF
}

# A command in the web container, with stdin closed: an open stdin pipe keeps some tools waiting for input
# when a builder runs in the background.
function jupyter_exec() {
  ddev exec "$*" < /dev/null ;
}

# The releases in the project.
function jupyter_release() {
  jupyter_exec "cd /var/www/html && .venv/bin/python -c 'import jupyterlab, notebook; print(\"JupyterLab\", jupyterlab.__version__, \"with Notebook\", notebook.__version__)'" 2>/dev/null | tr -d '\r' ;
}

# Start the server again.
function jupyter_restart() {
  ddev exec "supervisorctl restart webextradaemons:jupyter >/dev/null 2>&1; true" < /dev/null ;
}

# Wait until the server answers on its own port (its version, which needs no login): curl asks again every two
# seconds until it answers, for up to plugin_jupyter_wait seconds (core/config/plugin.jupyter.settings.yml, 300 by
# default).
function jupyter_wait() {
  local limit="${plugin_jupyter_wait:-300}" ;
  [[ "${limit}" =~ ^[1-9][0-9]*$ ]] || limit=300 ;
  if ddev exec "curl -fsS -o /dev/null --retry ${limit} --retry-delay 2 --retry-all-errors --retry-max-time ${limit} --max-time 10 http://127.0.0.1:${JUPYTER_PORT}/api" < /dev/null > /dev/null 2>&1 ; then
    return 0 ;
  fi
  echo "The server did not answer within ${limit} s; the last lines of the web container:" ;
  ddev logs -s web --tail 40 < /dev/null 2>&1 | tail -40 ;
  return 1 ;
}

# The site of the step pack (its site/ folder: the notebooks and the server's settings) into
# .webship-test-site/ of the project: from the tarball or folder JUPYTER_STEPS_SOURCE names, else from npm
# at the release line of this plugin (npm runs in the web container).
function jupyter_fetch_test_site() {
  local project_path="$1" dir="$1/.webship-test-site" ;
  rm -rf "${dir}" && mkdir -p "${dir}" || return 1 ;
  if [ -n "${JUPYTER_STEPS_SOURCE:-}" ] && [ -d "${JUPYTER_STEPS_SOURCE}/site" ] ; then
    tar -C "${JUPYTER_STEPS_SOURCE}/site" --exclude=.ipynb_checkpoints -cf - . | tar -xf - -C "${dir}" || return 1 ;
  elif [ -n "${JUPYTER_STEPS_SOURCE:-}" ] && [ -f "${JUPYTER_STEPS_SOURCE}" ] ; then
    tar -xzf "${JUPYTER_STEPS_SOURCE}" -C "${dir}" --strip-components=2 package/site || return 1 ;
  else
    ddev exec "cd /tmp && rm -f webship-js-jupyter-steps-*.tgz && npm pack --silent '${JUPYTER_STEPS_PACKAGE}@${JUPYTER_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-jupyter-steps-*.tgz -C /var/www/html/.webship-test-site --strip-components=2 package/site && rm -f webship-js-jupyter-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -f "${dir}/config/jupyter_server_config.py" ] && [ -f "${dir}/notebooks/Welcome.ipynb" ] \
    || { echo "The site of ${JUPYTER_STEPS_PACKAGE} has no config/jupyter_server_config.py or notebooks/Welcome.ipynb." ; return 1 ; } ;
}

# A first notebook with none of the step pack's: a heading and a code cell, to build on.
function jupyter_write_starter() {
  local project_path="$1" ;
  mkdir -p "${project_path}/notebooks" || return 1 ;
  cat > "${project_path}/notebooks/Start.ipynb" <<'NBEOF'
{
 "cells": [
  {
   "cell_type": "markdown",
   "id": "start-1",
   "metadata": {},
   "source": [
    "# Start\n",
    "\n",
    "The first notebook, written by the Jupyter builder of the Webship Workspace. Make yours here."
   ]
  },
  {
   "cell_type": "code",
   "execution_count": null,
   "id": "start-2",
   "metadata": {},
   "outputs": [],
   "source": [
    "print('Hello')"
   ]
  }
 ],
 "metadata": {
  "kernelspec": {
   "display_name": "Python 3 (ipykernel)",
   "language": "python",
   "name": "python3"
  },
  "language_info": {
   "name": "python"
  }
 },
 "nbformat": 4,
 "nbformat_minor": 5
}
NBEOF
}

# Put the server's settings in the project (the step pack's: login by password or token, autosave off, a
# closed notebook shuts its kernel down, no news), and the notebooks: the step pack's (--install), or a
# first notebook of its own; JupyterLab and the Notebook pages pinned to the releases asked for.
function jupyter_add_site() {
  local project_path="$1" lab="$2" notebook="$3" install="$4" ;
  jupyter_fetch_test_site "${project_path}" || { echo "The test site could not be fetched from ${JUPYTER_STEPS_PACKAGE}." ; return 1 ; } ;
  cp "${project_path}/.webship-test-site/config/jupyter_server_config.py" "${project_path}/.webship-test-site/config/overrides.json" "${project_path}/.jupyter/" || return 1 ;
  rm -rf "${project_path}/notebooks" ;
  if [ "${install}" == 'yes' ] ; then
    cp -R "${project_path}/.webship-test-site/notebooks" "${project_path}/notebooks" || return 1 ;
  else
    jupyter_write_starter "${project_path}" || return 1 ;
  fi
  rm -rf "${project_path}/.webship-test-site" ;
  printf 'jupyterlab==%s\nnotebook==%s\n' "${lab}" "${notebook}" > "${project_path}/requirements.txt" ;
}

# The command, run in the web container, that puts the pinned uv in .uv/ of the project: kept when it is that release
# already, else its release archive for the container's machine, checked against its sha256, then unpacked.
function jupyter_uv_command() {
  local base="https://github.com/astral-sh/uv/releases/download/${JUPYTER_UV_RELEASE}" ;
  printf '%s' "cd /var/www/html && mkdir -p .uv && if [ \"\$(.uv/uv --version 2>/dev/null | cut -d' ' -f2)\" != '${JUPYTER_UV_RELEASE}' ] ; then"
  printf '%s' " ( case \"\$(uname -m)\" in x86_64) t=x86_64-unknown-linux-gnu ; s=${JUPYTER_UV_SHA256_X86_64} ;; aarch64|arm64) t=aarch64-unknown-linux-gnu ; s=${JUPYTER_UV_SHA256_AARCH64} ;; *) echo \"No uv archive for \$(uname -m).\" ; exit 1 ;; esac"
  printf '%s' " && curl -fsSL --retry 4 --retry-delay 5 --retry-all-errors -o .uv/uv.tar.gz ${base}/uv-\${t}.tar.gz"
  printf '%s' " && echo \"\${s}  .uv/uv.tar.gz\" | sha256sum -c --quiet - && tar -xzf .uv/uv.tar.gz -C .uv --strip-components=1 uv-\${t}/uv"
  printf '%s' " ) ; rc=\$? ; rm -f .uv/uv.tar.gz ; [ \${rc} = 0 ] ; fi"
}

# The server's own Python and packages, in the project folder: uv (pinned, its archive checked) in .uv/, Python in
# .python/, the packages of requirements.txt in .venv/, then the settings overrides in their place.
function jupyter_install() {
  local python="$1" ;
  echo "Installing the server's Python (${python}) and packages with uv ${JUPYTER_UV_RELEASE}, in the project folder." ;
  jupyter_exec "$(jupyter_uv_command)" \
    || { echo "uv ${JUPYTER_UV_RELEASE} could not be fetched, or its archive is not the one this plugin pins." ; return 1 ; } ;
  jupyter_exec "cd /var/www/html && UV_HTTP_TIMEOUT=300 .uv/uv venv --quiet --allow-existing --python ${python} .venv && UV_HTTP_TIMEOUT=300 .uv/uv pip install --quiet --python .venv/bin/python -r requirements.txt" \
    || { echo "The server's packages could not be installed." ; return 1 ; } ;
  jupyter_exec "cd /var/www/html && mkdir -p .venv/share/jupyter/lab/settings && cp .jupyter/overrides.json .venv/share/jupyter/lab/settings/overrides.json" || return 1 ;
}

# The login of the server, in 0600 files of the project (never on a command line): the hash of a password
# and a token. With `hold`, a long random password and token that nobody is told.
function jupyter_set_login() {
  local mode="$1" ;
  if [ "${mode}" == 'hold' ] ; then
    jupyter_exec "cd /var/www/html && umask 077 && .venv/bin/python -c 'import secrets; print(secrets.token_hex(32), end=\"\")' > .jupyter/password && .venv/bin/python -c 'import secrets; print(secrets.token_hex(32), end=\"\")' > .jupyter/token" || return 1 ;
  else
    local user_user_password ; set_jupyter_users ;
    ( umask 077 && printf '%s' "${user_user_password}" > .jupyter/password && printf '%s' "${JUPYTER_TEST_TOKEN}" > .jupyter/token ) || return 1 ;
  fi
  jupyter_exec "cd /var/www/html && umask 077 && .venv/bin/python -c 'from jupyter_server.auth import passwd; print(passwd(open(\".jupyter/password\").read()))' > .jupyter/password.hash && rm -f .jupyter/password" || return 1 ;
}

# Build a server from nothing: the container, the server's settings and notebooks (with --install those of
# the step pack), its Python and packages, its login, and the server running.
function jupyter_build() {
  trim_project_name ;
  local lab="${LAB_VERSION:-${JUPYTER_DEFAULT_LAB}}" ;
  local notebook="${NOTEBOOK_VERSION:-${JUPYTER_DEFAULT_NOTEBOOK}}" ;
  local python="${PYTHON_VERSION:-${JUPYTER_DEFAULT_PYTHON}}" ;
  if ! [[ "${lab}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--lab-version takes a release such as ${JUPYTER_DEFAULT_LAB}, not \"${lab}\"." ;
    exit 1 ;
  fi
  if ! [[ "${notebook}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--notebook-version takes a release such as ${JUPYTER_DEFAULT_NOTEBOOK}, not \"${notebook}\"." ;
    exit 1 ;
  fi
  if ! [[ "${python}" =~ ^3\.[0-9]+$ ]] ; then
    echo "--python-version takes a Python such as ${JUPYTER_DEFAULT_PYTHON}, not \"${python}\"." ;
    exit 1 ;
  fi
  if ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] ; then
    echo "The project name \"${PROJECT_NAME}\" must be small letters, digits and dashes: it is the host name of the server." ;
    exit 1 ;
  fi
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  jupyter_ddev_locked drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  # A generic web server with no database container: the server answers by itself. Node.js is the
  # workspace's rule for every project (npm fetches the test site, and the testing setup runs on it).
  jupyter_ddev_locked ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  jupyter_write_ddev_config "${project_path}" "${lab}" "${notebook}" "${python}" || exit 1 ;
  jupyter_ddev_locked ddev_up start -y || exit 1 ;

  jupyter_add_site "${project_path}" "${lab}" "${notebook}" "${INSTALL}" || exit 1 ;
  jupyter_install "${python}" || exit 1 ;
  if [ "${ADD_USERS}" == 'yes' ] ; then
    jupyter_set_login open || exit 1 ;
  else
    jupyter_set_login hold || exit 1 ;
  fi
  jupyter_restart ;
  jupyter_wait || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    echo "${doc_name} ${PROJECT_NAME} has been built and runs: $(jupyter_release), the notebooks of ${JUPYTER_STEPS_PACKAGE}." ;
  else
    echo "${doc_name} ${PROJECT_NAME} has been built and runs: $(jupyter_release), with a first notebook (make yours in notebooks/)." ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Login: the workspace's password, or the token ${JUPYTER_TEST_TOKEN} (the handle user in tests)." ;
  else
    echo "Login: held (a random password and token). Give it the test login with: cmd-tools-add-users.sh ${PROJECT_NAME} jupyter" ;
  fi
  echo "Go to https://${PROJECT_NAME}.ddev.site" ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Give the server its test login: the workspace's password and the test token; the server starts again.
function add_jupyter_users() {
  jupyter_enter_project || return 1 ;
  local user ;
  for user in "${users[@]}" ; do
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${user}";
    echo " ================================================================= ";
  done
  jupyter_set_login open || { echo "The login of ${PROJECT_NAME} was not set: is the project running?" ; return 1 ; } ;
  jupyter_restart ;
  jupyter_wait || return 1 ;
  echo "The notebook server of ${PROJECT_NAME} takes the workspace's password, or the token ${JUPYTER_TEST_TOKEN}." ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Hold the server: a long random password and token, kept only as a hash and a 0600 file in the project, so
# it refuses the test login until it is added again.
function cancel_jupyter_users() {
  jupyter_enter_project || return 1 ;
  jupyter_set_login hold || { echo "The notebook server of ${PROJECT_NAME} was not held: is the project running?" ; return 1 ; } ;
  jupyter_restart ;
  jupyter_wait || return 1 ;
  echo "The notebook server of ${PROJECT_NAME} takes no test login now." ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The notebooks folder (each file with its checksum, the checkpoints aside) and the kernels the server runs:
# to compare test runs.
function jupyter_files() {
  jupyter_exec "cd /var/www/html/notebooks && find . -name .ipynb_checkpoints -prune -o -type f -print | sort | xargs -r sha1sum" ;
}

# What cmd-tools-jupyter-cli.sh does: the first of --pip, --python, --jupyter, --restart, --logs, --files
# that was asked for; with none of them, what the server is.
function jupyter_cli_tool() {
  trim_project_name ;
  jupyter_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    jupyter_ddev_locked ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${PIP}" == '_none_' ] ; then
    # Unquoted on purpose: --pip "list" is a command and its arguments.
    jupyter_exec "cd /var/www/html && .uv/uv pip ${PIP} --python .venv/bin/python" ;
    exit $? ;
  fi
  if [ ! "${PYTHON}" == '_none_' ] ; then
    jupyter_exec "cd /var/www/html && .venv/bin/python ${PYTHON}" ;
    exit $? ;
  fi
  if [ ! "${JUPYTER}" == '_none_' ] ; then
    # The server's own jupyter command, with the project's configuration (kernelspec list, nbconvert, …).
    jupyter_exec "cd /var/www/html && JUPYTER_CONFIG_DIR=/var/www/html/.jupyter/config .venv/bin/jupyter ${JUPYTER}" ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    jupyter_restart ;
    jupyter_wait || exit 1 ;
    echo "$(jupyter_release): runs again at https://${PROJECT_NAME}.ddev.site" ;
  elif [ "${LOGS}" == 'yes' ] ; then
    # The log, without the lines that carry the token.
    ddev logs -s web --tail 100 < /dev/null 2>&1 | grep -v -i 'token=' ;
  elif [ "${FILES}" == 'yes' ] ; then
    jupyter_files || exit 1 ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(jupyter_release) at https://${PROJECT_NAME}.ddev.site" ;
    echo "" ;
    if jupyter_is_installed . ; then echo "Notebooks: the test notebooks of ${JUPYTER_STEPS_PACKAGE}" ; else echo "Notebooks: a first notebook (make yours in notebooks/)" ; fi
    echo "Python: $(jupyter_exec 'cd /var/www/html && .venv/bin/python --version' 2>/dev/null | tr -d '\r')" ;
    echo "Answering: $(ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${JUPYTER_PORT}/api" < /dev/null > /dev/null 2>&1 && echo 'yes' || echo 'no: start it again with --restart')" ;
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a Jupyter project. The core's testing_configure calls this in the
# project folder once webship-js is scaffolded and before the dependencies are installed; for a project that
# is not one of this plugin it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives
# cucumber.js the tags that keep the pack's assertions that must fail out of a normal run, the server's login
# (the handle user, the workspace's password and the test token), the browser's console lines of a refused
# login and an ended session to leave out, the run length of the pack's steps, and the address of the server,
# and writes a first feature when the project has none of its own. Every part is skipped when it is already
# there, so a second run adds what the first missed and never resets a suite.
function testing_configure_jupyter() {
  local project_path="$1";
  jupyter_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Jupyter: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Jupyter step pack (${JUPYTER_STEPS_PACKAGE} ${JUPYTER_STEPS_VERSION}).";
  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;
  local user_user_password ; set_jupyter_users ;

  python3 - "${project_path}" "${JUPYTER_STEPS_PACKAGE}" "${JUPYTER_STEPS_VERSION}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" "${user_user_password}" "${JUPYTER_TEST_TOKEN}" <<'PYEOF' || return 1
import json, os, re, sys

project, pack, version, address, password, token = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=2) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  %s: the step definitions of %s' % (os.path.basename(cucumber_file), pack))

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  %s: the tags that keep the assertions that must fail out of a normal run' % os.path.basename(cucumber_file))

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the login to.")
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    pad = world.group(1) + '  '
    block = (pad + "// The server's one login: its password or its token (WEBSHIP_USER_USER_PASSWORD and _TOKEN win).\n"
             + pad + "users: {\n" + pad + "  user: { password: '%s', token: '%s' },\n" % (password, token) + pad + "},")
    src = src[:world.end()] + '\n' + block + src[world.end():]
    print('  %s: the login of the server (the handle user)' % os.path.basename(cucumber_file))

# The run length of the pack's steps (seconds): a kernel to start, a cell or a notebook to finish its run.
if not re.search(r"^[ \t]*notebooks:[ \t]*\{", src, re.M):
    world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
    pad = world.group(1) + '  '
    src = src[:world.end()] + '\n' + pad + "// The pack's run length, in seconds: a kernel to start, a cell or a notebook to finish its run (WEBSHIP_NOTEBOOK_RUN_WAIT wins).\n" + pad + 'notebooks: { runWait: 30 },' + src[world.end():]
    print('  %s: the run length of the step pack (notebooks.runWait)' % os.path.basename(cucumber_file))

# The browser logs "status of 401" for a refused login and "status of 403" once a session has ended: not the
# server's fault, left out of the JavaScript errors.
js = re.search(r"^([ \t]*)javascript:[ \t]*\{([^\n]*)\},?[ \t]*$", src, re.M)
if js and 'ignore:' not in js.group(2):
    inner = js.group(2).rstrip()
    src = src[:js.start(2)] + inner + ", ignore: 'status of (401|403)' " + src[js.end(2):]
    print('  %s: the console lines of a refused login and an ended session left out' % os.path.basename(cucumber_file))
elif not re.search(r"^[ \t]*javascript:", src, re.M):
    world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
    pad = world.group(1) + '  '
    src = (src[:world.end()] + '\n' + pad + "// JavaScript errors of the page; the browser's lines for a refused login (401) and an ended session (403) left out.\n"
           + pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: 'status of (401|403)' }," + src[world.end():])
    print('  %s: the console lines of a refused login and an ended session left out' % os.path.basename(cucumber_file))

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the server's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  %s: the address of the server (%s)' % (os.path.basename(cucumber_file), address))

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the server yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/jupyter/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the login, a run and the file browser" ;
  fi
  if ! jupyter_is_installed "${project_path}" ; then
    echo "  the server was built without --install: it has none of the step pack's notebooks, and site.feature needs them" ;
  fi
}

# One ddev config, start, restart or delete at a time on this machine: each one can recreate DDEV's shared router,
# and two at once can leave it removed, taking every *.ddev.site address down. The lock is the one the dashboard and
# the core's ddev wrapper hold (WORKSPACE_DDEV_LOCK names another file); a caller that holds it already says so with
# DDEV_ROUTER_LOCK_HELD, and then it is not taken again. The wait for it is plugin_jupyter_lock_wait seconds
# (core/config/plugin.jupyter.settings.yml, 1800 by default). With no flock on the machine the command runs as before.
function jupyter_ddev_locked() {
  local lock="${WORKSPACE_DDEV_LOCK:-${WORKSPACE_ROOT}/.ddev-router.lock}" wait="${plugin_jupyter_lock_wait:-1800}" fd rc ;
  [[ "${wait}" =~ ^[0-9]+$ ]] || wait=1800 ;
  if [ -n "${DDEV_ROUTER_LOCK_HELD:-}" ] || ! command -v flock > /dev/null 2>&1 || ! { exec {fd}>> "${lock}" ; } 2> /dev/null ; then
    "$@" ;
    return $? ;
  fi
  if ! flock -x -n "${fd}" ; then
    echo "Waiting for another ddev config or start on this machine to finish (${lock})." ;
    if ! flock -x -w "${wait}" "${fd}" ; then
      exec {fd}>&- ;
      echo "The ddev lock ${lock} was not free after ${wait} s." ;
      return 1 ;
    fi
  fi
  ( exec {fd}>&- ; export DDEV_ROUTER_LOCK_HELD=1 ; "$@" ) ;
  rc=$? ;
  exec {fd}>&- ;
  return ${rc} ;
}
