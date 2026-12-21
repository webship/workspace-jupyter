#!/usr/bin/env bash

# workspace-name: Jupyter (a JupyterLab notebook server, with the test notebooks)

# Installed by the Jupyter plugin (plugins.sh --install jupyter); __WORKSPACE__ is the workspace it was installed into.
#
# Build a notebook server in containers: JupyterLab with the Notebook pages at pinned releases, on its own Python in the
# web container (uv, in the project folder, fetches a standalone Python and installs the server's packages in .venv),
# in a generic project at https://<name>.ddev.site, the server run as a daemon of the web container. With --install the
# notebooks of the step pack (a tea shop with made-up data: Welcome, Sales and Errors, a CSV file); without it a first
# notebook to build on. With --add-users its test login: the workspace's password, or the token webship-test-token.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="jupyter";
distribution_title="Jupyter";
distribution_webroot="";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/jupyter/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/jupyter/args/arg-jupyter.sh || exit 1 ;

shift $#;

jupyter_build ;
