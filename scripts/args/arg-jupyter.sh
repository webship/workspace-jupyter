#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Add the notebooks of the step pack: a tea shop with made-up data (Welcome, Sales and Errors, a CSV file). Without it a first notebook, to make yours from.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Give the server its test login: the workspace\'s password, or the token webship-test-token (the handle user in tests). Without it the login is held (a random password and token).')
parser.add_argument('--lab-version',
                    default="",
                    help='The release of JupyterLab, 4.7.0 (the current one) by default. Example: --lab-version 4.7.0')
parser.add_argument('--notebook-version',
                    default="",
                    help='The release of the Notebook pages, 7.7.0 (the current one) by default. Example: --notebook-version 7.7.0')
parser.add_argument('--python-version',
                    default="",
                    help='The Python of the server and its kernel, which uv fetches into the project: 3.12 by default. Example: --python-version 3.13')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the server in a browser when it is ready.')
ARGEOF
