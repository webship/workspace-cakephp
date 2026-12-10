#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The CakePHP app in this workspace.')
parser.add_argument('-r', '--run',
                    default="_none_",
                    help='A command of the app to run, without the leading bin/cake. Example: --run "routes"')
parser.add_argument('-u', '--update',
                    action='store_true',
                    default=False,
                    help='Update the Composer packages within their constraints and run the new migrations.')
parser.add_argument('-e', '--environment',
                    default="",
                    choices=['development', 'production'],
                    help='Switch the app between development (DEBUG true) and production (DEBUG false). Example: --environment production')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Add the default accounts. An account that is already there gets its password back.')
parser.add_argument('-c', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Delete the default accounts, with the articles they own.')
ARGEOF
