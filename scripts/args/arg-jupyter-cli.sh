#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The Jupyter project in this workspace.')
parser.add_argument('-p', '--pip',
                    default="_none_",
                    help='pip with the server\'s own Python in the web container (uv pip), with its arguments. A value that starts with a dash is joined to the flag with =. Example: --pip "list"')
parser.add_argument('-y', '--python',
                    default="_none_",
                    help='The server\'s own Python in the web container, with its arguments. Example: --python "--version"')
parser.add_argument('-j', '--jupyter',
                    default="_none_",
                    help='The server\'s own jupyter command, with its arguments. Example: --jupyter "kernelspec list"')
parser.add_argument('-r', '--restart',
                    action='store_true',
                    default=False,
                    help='Start the server again (it reads its settings anew).')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the web container\'s log (the lines with the token left out).')
parser.add_argument('--files',
                    action='store_true',
                    default=False,
                    help='List the files of the notebooks folder with their checksums, to compare test runs.')
ARGEOF
