#!/usr/bin/env bash

# Installed by the CakePHP plugin (plugins.sh --install cakephp); __WORKSPACE__ is the workspace it was installed into.
#
# The cake tool for one CakePHP app of this workspace, in its container: say what the app is, run a
# command of the app (bin/cake), update its packages, switch it between development and production,
# add or remove the default accounts. Nothing here runs on the host.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="cakephp";

ARGPARSE_DESCRIPTION="Run the cake tool on a CakePHP app of __WORKSPACE__: status, a command, updates, the environment, the default accounts"
# The args file comes with the plugin: core/scripts/plugins/cakephp/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/cakephp/args/arg-cakephp-cli.sh || exit 1 ;

shift $#;

cakephp_cli_tool ;
