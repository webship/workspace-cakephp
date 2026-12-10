#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-c', '--cms',
                    action='store_true',
                    default=False,
                    help="Add the CMS tutorial of the framework's book: the tables of users, articles and tags, their screens made with bake, and the Authentication plugin with its login and logout.")
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Migrate the database; with --cms, the workspace account is the first account of the app.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install and --cms, add the default accounts: the ones the test scenarios log in as.')
parser.add_argument('-s', '--sample-data',
                    action='store_true',
                    default=False,
                    help='With --install and --cms, add the tags News and Tips and 25 sample articles (the odd ones published): a list with a second page.')
parser.add_argument('-t', '--test-pages',
                    action='store_true',
                    default=False,
                    help='Add a page for testing: /test-fixtures/server-error raises an error nothing catches (the 500 page, or the debug page).')
parser.add_argument('-p', '--production',
                    action='store_true',
                    default=False,
                    help='Run the app as a live app runs: DEBUG false (the plain error pages instead of the debug page, no debug toolbar).')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the app in a browser when it is ready.')
parser.add_argument('--php-version',
                    default="",
                    choices=['8.4', '8.3', '8.2'],
                    help='PHP version for the project container; empty means the default of the container tool. Example: --php-version 8.4')
ARGEOF
