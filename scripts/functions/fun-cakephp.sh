#!/usr/bin/env bash

# CakePHP for the Webship Workspace: build an app from the official app skeleton (with the CMS
# tutorial of the framework's book on request), run the cake tool on it, add its default accounts,
# and wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install cakephp` in core/scripts/plugins/cakephp/functions/, where
# bootstrap sources it after the core's own functions; the files of the tutorial (scripts/cms/ in
# the package) are placed beside it, in core/scripts/plugins/cakephp/. Everything runs in the
# project's container (DDEV by default: `ddev composer …`, `ddev exec bin/cake …`), never on the
# host. DDEV has a project type for the framework, cakephp: it writes config/.env with the
# container's own database, the mail catcher and DEBUG, so the builder writes no database
# settings, and nothing personal.
#
# Four names are the ones the core's tools look for:
#   set_cakephp_users          the default accounts            (cmd-tools-add-users.sh <project> cakephp)
#   add_cakephp_users          create them through the app     (the same tool, and --add-users of the builder)
#   cancel_cakephp_users       delete them                     (cmd-tools-cancel-users.sh <project> cakephp)
#   testing_configure_cakephp  the step pack in the testing stack (cmd-tools-testing.sh <project>)

# The step pack a CakePHP app is tested with, and the release line it is required at.
readonly CAKEPHP_STEPS_PACKAGE='@webship-js/cakephp-steps';
readonly CAKEPHP_STEPS_VERSION='^2.0.0';

# The default accounts, the ones a scenario logs in as. The tutorial's app has no roles: an
# account is an address and a password. Accounts are configuration, created once on the app; a
# test suite never creates or deletes one.
#   administrator  owns the sample articles (--sample-data)
#   user           owns nothing
function set_cakephp_users() {
  users=(administrator user);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
}

# Is this folder a CakePHP project? A container project with the framework's console (bin/cake)
# and an Application class built on the framework's.
function cakephp_is_project() {
  local project_path="$1";
  [ -f "${project_path}/.ddev/config.yaml" ] && [ -f "${project_path}/bin/cake" ] \
    && grep -q 'Cake\\Http\\BaseApplication' "${project_path}/src/Application.php" 2>/dev/null ;
}

# Does the app of the current folder have the CMS tutorial (its users table and the login)?
function cakephp_has_cms() {
  [ -f src/Model/Table/UsersTable.php ] && [ -f templates/Users/login.php ] && [ -d vendor/cakephp/authentication ] ;
}

# Go to the project a tool was asked about, or say why not.
function cakephp_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! cakephp_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a CakePHP project (it has no bin/cake and Application of the framework)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Write accounts and sample content through the app itself: a command of the app, run by bin/cake,
# so a password is hashed the way the app hashes it. Reads lines of "email|password" on standard
# input; the first argument is the action (save, delete, list) and the second, with save, the
# address of the account that owns the sample articles (none: no sample content). Runs in the
# project folder, in the container; the command and its list are there only for the time of the call.
function cakephp_write_data() {
  local action="${1:-save}" owner="${2:-}" ;
  local command="src/Command/WebshipWorkspaceDataCommand.php" list="tmp/webship-workspace-data.json" ;
  if ! cakephp_has_cms ; then
    echo "  The app has no CMS tutorial (its users table and login): build it with --cms to have accounts." ;
    return 1 ;
  fi
  mkdir -p src/Command tmp ;
  python3 -c '
import json, sys
action, owner = sys.argv[1], sys.argv[2]
rows = [line.split("|") for line in sys.stdin.read().splitlines() if line.strip()]
job = {"action": action, "accounts": [{"email": r[0], "password": r[1] if len(r) > 1 else ""} for r in rows]}
if owner:
    job["owner"] = owner
    job["tags"] = ["News", "Tips"]
    job["articles"] = [{"title": "Sample article %02d" % n, "slug": "sample-article-%02d" % n,
                        "body": "The body of sample article %02d." % n, "published": n % 2 == 1,
                        "tags": ["News"] if n % 2 else ["Tips"]} for n in range(1, 26)]
print(json.dumps(job))' "${action}" "${owner}" > "${list}" || return 1 ;
  cp "${WORKSPACE_SCRIPTS}/plugins/cakephp/cms-data-command.php" "${command}" || return 1 ;
  ddev exec bin/cake webship_workspace_data < /dev/null ;
  local rc=$? ;
  rm -f "${command}" "${list}" ;
  return ${rc} ;
}

# The environment of the app: DEBUG in config/.env, which DDEV writes for a cakephp project. In
# production an error renders the plain error page and the pages carry no debug toolbar.
function cakephp_set_environment() {
  local environment="$1" debug=true ;
  [ "${environment}" == 'production' ] && debug=false ;
  if [ ! -f config/.env ] ; then
    echo "  config/.env is not there: start the project once (ddev start) so the container tool writes it." ;
    return 1 ;
  fi
  sed -i -E "s#^export DEBUG=.*#export DEBUG=\"${debug}\"#" config/.env ;
  grep -q "^export DEBUG=\"${debug}\"" config/.env || echo "export DEBUG=\"${debug}\"" >> config/.env ;
  ddev exec bin/cake cache clear_all < /dev/null > /dev/null ;
  echo "  The app runs in ${environment} (DEBUG=${debug})." ;
}

# The CMS tutorial of the framework's book, on the new app: the tables, the screens bake makes from
# them (before the Authentication plugin is loaded, in the tutorial's order: with it loaded, bake
# writes login code of its own), then the plugin with the login page, the middleware and service,
# the component, login and logout, and the password hashed by the entity.
function cakephp_add_cms() {
  local from="${WORKSPACE_SCRIPTS}/plugins/cakephp" table ;
  mkdir -p config/Migrations ;
  cp "${from}/cms-create-tables.php" config/Migrations/20261210000000_CreateCmsTables.php || return 1 ;
  ddev exec bin/cake migrations migrate < /dev/null || { echo "The migration of the tutorial's tables failed." ; return 1 ; } ;
  for table in users tags articles ; do
    ddev exec bin/cake bake all "${table}" --force < /dev/null > /dev/null || { echo "bake all ${table} failed." ; return 1 ; } ;
  done
  ddev composer require --no-interaction "cakephp/authentication:^3.0" < /dev/null || { echo "composer require cakephp/authentication failed." ; return 1 ; } ;
  ddev exec bin/cake plugin load Authentication < /dev/null > /dev/null || return 1 ;
  cp "${from}/cms-login.php" templates/Users/login.php || return 1 ;
  cp "${from}/cms-apply.php" tmp/webship-workspace-cms-apply.php || return 1 ;
  ddev exec php tmp/webship-workspace-cms-apply.php < /dev/null ;
  local rc=$? ;
  rm -f tmp/webship-workspace-cms-apply.php ;
  return ${rc} ;
}

# Build a CakePHP app from nothing: the container, the app made from the official app skeleton, the
# CMS tutorial with --cms, and with --install its database, its first account and what was asked.
function cakephp_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local php_version="${PHP_VERSION:-${site_php_version:-}}" ;
  local environment='development' ;
  [ "${PRODUCTION}" == 'yes' ] && environment='production' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd ${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME} || exit 1 ;

  # The container tool's own type for the framework, with the skeleton's webroot docroot. The
  # folder it makes for the docroot goes again: the skeleton is made in an empty folder.
  ddev config --project-type=cakephp --docroot="${distribution_webroot}" --project-name=${PROJECT_NAME} \
    --nodejs-version=$(ddev_nodejs_version) ${php_version:+--php-version=${php_version}} --auto || exit 1 ;
  rmdir "${distribution_webroot}" 2>/dev/null ;
  ddev_up start -y || exit 1 ;

  # The official app skeleton, with Composer in the web container.
  ddev composer create-project --no-interaction --prefer-dist cakephp/app < /dev/null \
    || { echo "composer create-project cakephp/app failed." ; exit 1 ; } ;

  if [ "${CMS}" == 'yes' ] ; then
    cakephp_add_cms || exit 1 ;
  fi
  if [ "${TEST_PAGES}" == 'yes' ] ; then
    if [ "${CMS}" == 'yes' ] ; then
      cp "${WORKSPACE_SCRIPTS}/plugins/cakephp/cms-test-pages.php" src/Controller/TestFixturesController.php || exit 1 ;
    else
      echo "--test-pages needs --cms: the page is opened to visitors through the login of the tutorial." ;
    fi
  fi

  if [ "${INSTALL}" == 'yes' ] ; then
    ddev exec bin/cake migrations migrate < /dev/null > /dev/null || { echo "The migrations failed." ; exit 1 ; } ;
    if [ "${CMS}" == 'yes' ] ; then
      printf '%s|%s\n' "${account_mail}" "${account_pass}" | cakephp_write_data save > /dev/null \
        || { echo "The workspace account could not be written." ; exit 1 ; } ;
      local owner="${account_mail}" ;
      if [ "${ADD_USERS}" == 'yes' ] ; then
        set_cakephp_users ;
        add_cakephp_users ;
        owner="${user_administrator_mail}" ;
        cd ${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME} || exit 1 ;
      fi
      if [ "${SAMPLE_DATA}" == 'yes' ] ; then
        printf '' | cakephp_write_data save "${owner}" || { echo "The sample articles could not be written." ; exit 1 ; } ;
      fi
    elif [ "${ADD_USERS}" == 'yes' ] || [ "${SAMPLE_DATA}" == 'yes' ] ; then
      echo "--add-users and --sample-data need --cms: the app skeleton alone has no tables." ;
    fi
  elif [ "${ADD_USERS}" == 'yes' ] || [ "${SAMPLE_DATA}" == 'yes' ] ; then
    echo "--add-users and --sample-data need --install: there is no database to write to yet." ;
  fi

  cakephp_set_environment "${environment}" ;

  local version ;
  version="$(ddev exec bin/cake version < /dev/null 2>/dev/null | tr -d '\r' | tail -1)" ;
  if [ "${INSTALL}" == 'yes' ] && [ "${CMS}" == 'yes' ] ; then
    echo "${doc_name} ${PROJECT_NAME} has been installed: CakePHP ${version} with the CMS tutorial (${environment}).";
    echo "Go to ${base_url}/users/login and log in as ${account_mail}";
  else
    echo "${doc_name} ${PROJECT_NAME} is ready: CakePHP ${version} (${environment}).";
    echo "Go to ${base_url}";
  fi

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Create the default accounts through the app. An account that is already there gets its password
# back. The list is loaded by the caller (set_cakephp_users): the core's add_users, the builder,
# the cake tool.
function add_cakephp_users() {
  cakephp_enter_project || return 1 ;
  local user user_name user_mail user_password lines="" ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password";

    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: ${!user_password}";
    echo " ================================================================= ";

    lines="${lines}${!user_mail}|${!user_password}"$'\n' ;
  done
  printf '%s' "${lines}" | cakephp_write_data save ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# Delete the default accounts, with the articles they own.
function cancel_cakephp_users() {
  cakephp_enter_project || return 1 ;
  local user user_name user_mail lines="" ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
    lines="${lines}${!user_mail}|"$'\n' ;
  done
  printf '%s' "${lines}" | cakephp_write_data delete ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# What cmd-tools-cakephp-cli.sh does: the first of --run, --update, --environment, --add-users,
# --cancel-users that was asked for; with none of them, what the app is.
function cakephp_cli_tool() {
  trim_project_name ;
  cakephp_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y || exit 1 ;
  fi

  if [ ! "${RUN}" == '_none_' ] ; then
    # Unquoted on purpose: --run "bake all comments" is a command and its arguments.
    ddev exec bin/cake ${RUN} < /dev/null ;
    exit $? ;
  fi

  if [ "${UPDATE}" == 'yes' ] ; then
    ddev composer update --no-interaction < /dev/null ;
    ddev exec bin/cake migrations migrate < /dev/null ;
  elif [ -n "${ENVIRONMENT}" ] ; then
    cakephp_set_environment "${ENVIRONMENT}" ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_cakephp_users ;
    add_cakephp_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_cakephp_users ;
    cancel_cakephp_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: CakePHP $(ddev exec bin/cake version < /dev/null 2>/dev/null | tr -d '\r' | tail -1) at https://${PROJECT_NAME}.ddev.site" ;
    echo "  Debug: $(grep -E '^export DEBUG=' config/.env 2>/dev/null | head -1 | sed -E 's/^export DEBUG="?([a-z]*)"?/\1/')" ;
    if cakephp_has_cms ; then
      echo "" ; echo "Accounts:" ;
      printf '' | cakephp_write_data list ;
    else
      echo "  No CMS tutorial: the app has no accounts." ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a CakePHP project. The core's testing_configure calls this
# in the project folder once webship-js is scaffolded and before the dependencies are installed;
# for a project that is not CakePHP it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's
# own, gives cucumber.js the users registry of the default accounts (a handle a scenario reads,
# mapped to an account; never the workspace account), the login and logout addresses of the
# tutorial's app and the tags that keep the pack's lanes out of a normal run, and writes a first
# feature when the project has none of its own. Every part is skipped when it is already there, so a second run adds what the first
# missed and never resets a suite.
function testing_configure_cakephp() {
  local project_path="$1";
  cakephp_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  CakePHP: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the CakePHP step pack (${CAKEPHP_STEPS_PACKAGE} ${CAKEPHP_STEPS_VERSION}).";
  set_cakephp_users ;
  local registry="" user user_mail user_password ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}"$'\n' ;
  done

  python3 - "${project_path}" "${CAKEPHP_STEPS_PACKAGE}" "${CAKEPHP_STEPS_VERSION}" 'CAKEPHP' "${registry}" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry = sys.argv[1:6]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

# cucumber.js: the pack's step definitions after webship-js's own, the users registry, the login
# and logout addresses and the tags of the pack's lanes.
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
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's lane needs the app in development (@development: the debug page, the debug toolbar, the welcome page),",
            pad + "// and its assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail and not @development',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the lane of the pack out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*loginPath:", src, re.M):
    additions += [
        pad + "// The login page of the app and the address that ends a session (the CMS tutorial's).",
        pad + "loginPath: process.env.LOGIN_PATH || '/users/login',",
        pad + "logoutPath: process.env.LOGOUT_PATH || '/users/logout',",
    ]
    print('  cucumber.js: the login and logout addresses (/users/login, /users/logout)')
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of this app (the default",
        pad + "// accounts: cmd-tools-cakephp-cli.sh --add-users). Override one with %s_<HANDLE>_EMAIL" % prefix,
        pad + "// and %s_<HANDLE>_PASSWORD." % prefix,
        pad + "users: {",
    ]
    for handle, email, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { email: process.env.%s_EMAIL || '%s', password: process.env.%s_PASSWORD || '%s' }," % (handle, env, email, env, password))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# An app whose package.json says "type": "module" (a front end built with Vite, for one) makes node
# read every .js file of the app as an ES module: the CommonJS cucumber.js the scaffold writes cannot
# load there, and neither can the step definitions under tests/. cucumber.js becomes an ES module that
# exports the same default profile, and tests/ gets a package.json of its own that keeps its .js
# files CommonJS. The skeleton's package.json is not a module, so this is for an app that made it one.
if pkg.get('type') == 'module':
    if re.search(r"^module\.exports\s*=\s*\{", src, re.M) and not re.search(r"^export default ", src, re.M):
        src = re.sub(r"^module\.exports\s*=\s*\{", "// The app's package.json says \"type\": \"module\": this file is an ES module, the profiles stay as they were.\nconst config = {", src, count=1, flags=re.M)
        src = src.rstrip() + '\n\nexport default config.default;\n'
        print('  cucumber.js: an ES module (the package.json of the app says "type": "module")')
    tests_pkg = project + '/tests/package.json'
    try:
        open(tests_pkg)
    except OSError:
        import os
        os.makedirs(project + '/tests', exist_ok=True)
        open(tests_pkg, 'w').write(json.dumps({'type': 'commonjs'}, indent=2) + '\n')
        print('  tests/package.json: the step definitions under tests/ stay CommonJS')

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the app yet: the login page, each default account
  # logging in and out, the list of articles, an address the app does not have.
  local feature="${WORKSPACE_SCRIPTS}/plugins/cakephp/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the app" ;
  fi

  # The scenarios log in as the default accounts: make sure an app with the CMS tutorial has them.
  if ( cd "${project_path}" && cakephp_has_cms ) ; then
    if ( add_cakephp_users > /dev/null 2>&1 ) ; then
      echo "  the default accounts are on the app (${users[*]})" ;
    else
      echo "  The default accounts could not be written: migrate the database first (bash cmd-tools-cakephp-cli.sh ${PROJECT_NAME} --run \"migrations migrate\")." ;
    fi
  else
    echo "  The app has no CMS tutorial: the scenarios that log in need an app built with --cms." ;
  fi
}
