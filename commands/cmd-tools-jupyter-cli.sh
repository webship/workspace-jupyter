#!/usr/bin/env bash

# Installed by the Jupyter plugin (plugins.sh --install jupyter); __WORKSPACE__ is the workspace it was installed into.
#
# The tools of a notebook server of this workspace, in its container: what the server is, pip, python and jupyter with
# the server's own Python, a restart, the log, and the files of its notebooks folder.

# Bootstrap.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

distribution_name="jupyter";

ARGPARSE_DESCRIPTION="The tools of a Jupyter server of __WORKSPACE__: status, pip, python, jupyter, restart, the log, the notebooks' files"
source ${WORKSPACE_SCRIPTS}/plugins/jupyter/args/arg-jupyter-cli.sh || exit 1 ;

shift $#;

jupyter_cli_tool ;
