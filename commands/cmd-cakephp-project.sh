#!/usr/bin/env bash

# workspace-name: CakePHP (app skeleton)

# Installed by the CakePHP plugin (plugins.sh --install cakephp); __WORKSPACE__ is the workspace it was installed into.
#
# Build a CakePHP app in a container from the official app skeleton, at https://<name>.ddev.site
# (DDEV project type cakephp, docroot webroot). With --cms it gets the CMS tutorial of the framework's
# book (users, articles and tags, their screens made with bake, the Authentication plugin's login);
# with --install its database is migrated and the workspace account is its first account; with
# --add-users it also gets the default accounts, and with --sample-data tags and articles.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="cakephp";
distribution_title="CakePHP";
distribution_webroot="webroot";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} app in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/cakephp/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/cakephp/args/arg-cakephp.sh || exit 1 ;

shift $#;

cakephp_build ;
