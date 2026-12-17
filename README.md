# @webship.co/workspace-cakephp

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-cakephp) · [GitHub](https://github.com/webship/workspace-cakephp) · [Issues](https://github.com/webship/workspace-cakephp/issues) · [Changelog](https://github.com/webship/workspace-cakephp/blob/1.0.x/CHANGELOG.md) · [Docs](https://webship.co/docs/webship-workspace/1.0.x/plugins/cakephp) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

CakePHP for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder
that makes a real CakePHP app in a container from the official app skeleton, with the CMS tutorial
of the framework's book on request (its tables, the screens bake makes from them and the
Authentication plugin's login), a cake tool for the apps it built, the default accounts, the
[CakePHP step pack](https://github.com/webship/cakephp-steps) wired into the workspace's
testing setup, and its AI items — two agents, a skill, a command and two prompts — each listed in
the workspace folder of its kind.

The workspace is container-based (DDEV by default): a CakePHP project is a row like any other,
so the row menus the core draws (start, stop, launch, backup, clone, remove, tests) work on it
unchanged.

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-cakephp --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate cakephp --with-needs                         # plugins.cakephp in settings.yml
bash core/scripts/plugins.sh --install cakephp                                       # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure cakephp                                     # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require cakephp --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is
idempotent. `--uninstall` removes what it placed; an AI item you edited stays.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active
workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-cakephp-project.sh`, `cmd-tools-cakephp-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `cakephp-site-builder`, `cakephp-tester` | `ai-agents/` |
| The skill `cakephp-scenarios` | `ai-skills/` |
| The command `/cakephp-test` | `ai-commands/` |
| The prompts `cakephp-build-and-test`, `cakephp-scenarios-for-a-screen` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate cakephp --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install cakephp
```

Everything the builder runs for an app runs in the app's own container, through the container tool the workspace already needs: Composer is the web container's. The plugin asks for no command of its own on the machine.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-cakephp-project.sh` | The builder, in the Build list as **CakePHP (app skeleton)**, installed into every sites folder |
| `commands/cmd-tools-cakephp-cli.sh` | The cake tool for one app: what the app is, a command of the app, updates, development or production, the default accounts |
| `scripts/functions/fun-cakephp.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_cakephp_users`, `add_cakephp_users`, `cancel_cakephp_users`, `testing_configure_cakephp`) |
| `scripts/args/arg-cakephp.sh`, `arg-cakephp-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `scripts/cms/` | The CMS tutorial the builder adds with `--cms`: the migration of its tables, the login page, the script that applies the tutorial's Authentication chapter, the command that writes accounts and sample content through the app, and the page for testing (`--test-pages`) |
| `testing/site.feature` | The first feature a CakePHP project gets when testing is set up |
| `ai/agents/cakephp-site-builder.md` | The agent that builds and maintains CakePHP apps with these commands |
| `ai/agents/cakephp-tester.md` | The agent that writes and runs scenarios with the CakePHP step pack |
| `ai/skills/cakephp-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real app, three example features |
| `ai/commands/cakephp-test.md` | The slash command `/cakephp-test <app>`: set up, match every step, run, report |
| `ai/prompts/cakephp-build-and-test.md`, `cakephp-scenarios-for-a-screen.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about CakePHP here |
| `features/cakephp.feature` | Scenarios for the dashboard's own browser suite |

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from the reference

DDEV has a project type for CakePHP, so the plugin keeps the shape of the reference and changes
only this:

| | WordPress (the reference) | CakePHP |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=cakephp --docroot=webroot` |
| Recognised by | The DDEV project type | The type, and its files: `bin/cake` and an Application on the framework's |
| Database | The container tool's default, settings written by the tool | The same: the tool writes `config/.env` (the database, the mail catcher, `DEBUG`) |
| Getting the code | `wp core download` | `composer create-project cakephp/app`, in the web container |
| Install | `wp core install` | `bin/cake migrations migrate`; with `--cms`, the tutorial's tables, `bake all` for users, tags and articles, the Authentication plugin, and the workspace account as the first account |
| Accounts | WP-CLI | A command of the app, run by `bin/cake` for the time of the call |

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of CakePHP (the build makes them with its own tools).

| User | Role in CakePHP | What they can do |
| --- | --- | --- |
| `administrator` | (no roles) | Owns sample articles |
| `user` | (no roles) | Owns nothing |

Roles as CakePHP documents them: https://book.cakephp.org/5/en/tutorials-and-examples/cms/authentication.html

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build an app

```bash
cd ~/workspace/dev
bash cmd-cakephp-project.sh myapp --install --cms --add-users --sample-data
```

| Flag | What it does |
| --- | --- |
| `--cms` | Add the CMS tutorial of the framework's book: the tables of users, articles and tags, their screens made with bake, and the Authentication plugin with its login (`/users/login`) and logout |
| `--install` | Migrate the database; with `--cms`, the workspace account is the first account of the app |
| `--add-users` | With `--install` and `--cms`: add the default accounts |
| `--sample-data` | With `--install` and `--cms`: the tags News and Tips and 25 sample articles (the odd ones published), a list with a second page |
| `--test-pages` | With `--cms`: `/test-fixtures/server-error`, a page that raises an error nothing catches (the 500 page in production, the debug page in development) |
| `--production` | Run the app as a live app runs: `DEBUG` false in `config/.env` (the plain error pages instead of the debug page, no debug toolbar). Without it the app runs in development |
| `--php-version <x>` | The PHP of the project container |
| `--launch` | Open the app when it is ready |

The app answers at `https://myapp.ddev.site`, the login (with `--cms`) at `/users/login`. The build
runs `ddev config --project-type=cakephp --docroot=webroot` with the Node.js of the workspace (24)
and makes the app from the official app skeleton with Composer in the web container. With `--cms`
it follows the tutorial's order: the tables, `bake all` for each (before the Authentication plugin
is loaded: with it loaded, bake writes login code of its own), then the plugin and the tutorial's
login, logout and password hashing. A project of the same name is deleted first.

### Work on an app

```bash
bash cmd-tools-cakephp-cli.sh myapp                                 # version, debug, accounts
bash cmd-tools-cakephp-cli.sh myapp --run "routes"
bash cmd-tools-cakephp-cli.sh myapp --update                        # Composer packages and the new migrations
bash cmd-tools-cakephp-cli.sh myapp --environment production        # or development
bash cmd-tools-cakephp-cli.sh myapp --add-users                     # the default accounts
bash cmd-tools-cakephp-cli.sh myapp --cancel-users                  # delete them, with their articles
```

### The default accounts

| Account | Address | Handle in the tests |
| --- | --- | --- |
| `administrator` | `administrator@example.com` (owns the sample articles) | `administrator` |
| `user` | `user@example.com` | `user` |

The tutorial's app has no roles: an account is an address and a password. Each account has the
password of the workspace's other default lists. They are for local apps and for tests; the app's
first account is the workspace account and is never written into a test.
`bash cmd-tools-cakephp-cli.sh myapp --add-users` and `bash cmd-tools-add-users.sh myapp
cakephp` add the same list; adding them again gives them back their password. They need an app
built with `--cms`.

### Test an app

```bash
bash cmd-tools-testing.sh myapp                 # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh myapp --run           # run the suite in the container
bash cmd-tools-testing.sh myapp --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a CakePHP project it also adds
`@webship-js/cakephp-steps` to `package.json`, lists its step definitions in `cucumber.js` after
webship-js's own, writes the users registry (the handles above, overridable with
`CAKEPHP_<HANDLE>_EMAIL` and `CAKEPHP_<HANDLE>_PASSWORD`), the login and logout addresses
(`loginPath`, `logoutPath`) and the tags that keep the pack's development lane (`@development`) out
of a normal run, places `tests/features/site.feature` when the project has none, and makes sure the
default accounts are on the app. The skeleton keeps its own PHPUnit tests in `tests/`; the
webship-js folders live beside them. Run it again and it adds what is missing and keeps what you
changed.

The scenarios tagged `@development` (the debug page, the debug toolbar, the welcome page) are out of a
normal run: `cucumber.js` leaves the tag out. A `--tags` given to `cmd-tools-testing.sh` takes the place
of that filter (Webship Workspace 1.0.69 or newer, webship/workspace#1103), so switch the app and run them:

```bash
bash cmd-tools-cakephp-cli.sh myapp --environment development
bash cmd-tools-testing.sh myapp --run --tags @development
bash cmd-tools-cakephp-cli.sh myapp --environment production
```

`tests/features/site.feature` passes on an app built with `--install --cms --add-users`, in
development and in production. The features of the step pack run as they are on an app built with
`--install --cms --add-users --sample-data --test-pages --production`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and
`--install` places it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `cakephp-site-builder` | Build, update, maintain or remove a CakePHP app with the commands above, in containers only |
| Agent | `cakephp-tester` | Set the testing stack up, look at the app in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `cakephp-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real app, and three features that pass on the tutorial's app |
| Command | `/cakephp-test <app> [feature or @tag]` | Run the suite of an app from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `cakephp-build-and-test` | Start a session that builds an app, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `cakephp-scenarios-for-a-screen` | Start a session that writes and runs the scenarios of one screen bake made (its list, a record's page, its forms) |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill
or a command into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or
from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh cakephp-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh cakephp-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh cakephp-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the
dashboard's **New screen** form lists it as a template. By hand, fill the placeholders in and run
the command of the file from the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and
the file layout are Claude Code's, the body of each item is plain Markdown that names no tool or
feature of one CLI, a command says in words what its arguments are, and the text between the
triple quotes of a prompt can be given to another AI CLI as it is.

Every step phrase the items show is checked against the definitions of the step pack and of
webship-js (`tests/fixtures/step-definitions.txt`), and every command and flag against the
plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's
`features/cakephp.feature` against a dashboard with this plugin installed
(`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
