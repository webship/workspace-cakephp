---
name: cakephp-scenarios
description: Write and run webship-js scenarios for a CakePHP app of the Webship Workspace with the CakePHP step pack (`@webship-js/cakephp-steps`) — the phrases of the pack by area (the login form and the session, flash messages and the fields of a baked form, the page counter and sort links of a baked list, the framework's own pages, the debug toolbar), the handles of the users registry, and the workspace command that runs them in the app's container. Use when asked to "write a scenario for this CakePHP app", "test the article list", "which step is there for a field error", "add a feature for the login refusals", or when a `.feature` file of a CakePHP project is being written or fixed.
argument-hint: '<app> [what to cover]'
---

# cakephp-scenarios

Scenarios for a CakePHP app of a Webship Workspace (`~/workspace`, container-based, DDEV by
default), written from the steps of [`@webship-js/cakephp-steps`](https://github.com/webship/cakephp-steps)
and of [webship-js](https://github.com/webship/webship-js) itself, and run in the app's container
by the workspace's own command. It comes with the CakePHP plugin (`@webship.co/workspace-cakephp`),
like the builder (`cmd-cakephp-project.sh`), the cake tool (`cmd-tools-cakephp-cli.sh`) and
the agents `cakephp-site-builder` and `cakephp-tester`.

## Where everything is

| What | Where |
| --- | --- |
| The app | `~/workspace/<folder>/<app>`, at `https://<app>.ddev.site` (`<folder>` is a sites folder: `dev`, `test`, `sandboxes`, `demos`) |
| The suite's configuration | `<app>/cucumber.js`: the step definitions it loads, the users registry (`worldParameters.users`), the login and logout addresses (`loginPath`, `logoutPath`) |
| The features | `<app>/tests/features/*.feature` (`site.feature` is the first one the setup wrote) |
| The pack's steps | `<app>/node_modules/@webship-js/cakephp-steps/tests/step-definitions/*.steps.js` |
| webship-js's steps | `<app>/node_modules/webship-js/tests/step-definitions/*.js` |
| The reports | `<app>/tests/reports/` |

## The order of work

1. **Make sure the testing stack is there.** From the sites folder:
   ```bash
   cd ~/workspace/<folder>
   bash cmd-tools-testing.sh <app>
   ```
   It adds webship-js, the step pack, the users registry, the login addresses and
   `tests/features/site.feature`, and makes sure the default accounts are on the app. It is safe
   to run again: it adds what is missing and keeps what was changed.
2. **Read the installed steps before writing a phrase.** They are the source of truth: the pack
   moves, and a phrase from memory is a guess.
   ```bash
   cd ~/workspace/<folder>/<app>
   grep -hE "^(Given|When|Then)\(" node_modules/@webship-js/cakephp-steps/tests/step-definitions/*.steps.js
   ```
   Every step carries a comment block with five examples above it; open the file when a phrase
   is not obvious.
3. **Look at the page first** (the Playwright MCP browser, a tab of your own) when the scenario
   is about a page you have not seen: its fields by their labels, its messages, its columns.
4. **Write the feature** in `<app>/tests/features/`, from phrases that exist (the lists below).
   webship-js's own steps come first; a pack step only where it says more.
5. **Match every step without a browser**, then run the feature, then the suite:
   ```bash
   cd ~/workspace/<folder>
   bash cmd-tools-testing.sh <app> --dry-run --path tests/features/<name>.feature
   bash cmd-tools-testing.sh <app> --run --path tests/features/<name>.feature
   bash cmd-tools-testing.sh <app> --run --tags "@critical"
   bash cmd-tools-testing.sh <app> --run
   ```
   A dry run says `Undefined` for a phrase no definition matches: fix the phrase, do not write a
   step for it.

## Accounts: a handle, never a password

A scenario logs in by a handle of the users registry. The default accounts are on an app built
with `--cms --add-users` already (`bash cmd-tools-cakephp-cli.sh <app> --add-users` writes them
again, with their password). The tutorial's app has no roles: an account is an address and a
password.

| Handle | Account | What the app does with it |
| --- | --- | --- |
| `administrator` | `administrator@example.com` | Owns the sample articles (`--sample-data`) |
| `user` | `user@example.com` | Owns nothing |

```gherkin
Given I am a logged in user with the "administrator" user
Then I should be logged in
Then the "Email" field should hold the email address of "user"
```

## The phrases, by area

Each line is a phrase the pack or webship-js defines, and each one passed on an app built with
`bash cmd-cakephp-project.sh <app> --install --cms --add-users --sample-data --test-pages --production`.
Most `should` steps also take the negative: `should not see`, `should not be`, `should not have`.

### The session

```gherkin
Given I am an anonymous user
Given I am a logged in user with the "user" user
When I log in as "user" with the login form
When I log in with the email "user@example.com" and the password "wrong-password"
When I log out
Then I should be logged in
Then I should not be logged in
Then I should see the login form
Then the login form should send me back to "/articles/add"
```

### Messages and forms

```gherkin
Then I should see the success message "The article has been saved."
Then I should see the error message "Invalid username or password"
Then I should not see any error message
When I close the message "The article could not be saved. Please, try again."
Then the "Slug" field should have the error "The provided value is invalid"
Then the "Title" field should have no error
Then the "Title" field should block submission as required
Then the "Email" field should hold the email address of "user"
When I press "Submit" with a forged token
```

### Lists and records

```gherkin
Then the list should show page 1 of 2
Then the list should count 25 records
When I go to the next page of the list
When I go to page 2 of the list
When I sort the list by "Title" in descending order
Then the "Title" column should be marked as sorted in descending order
Then the record should show "Published" as "Yes"
When I click "Edit" in the "Sample article 03" row
Then the table "table" should be sorted by "Title" in "descending" order
Given I will accept the next dialog
Then the last dialog message should contain "Are you sure you want to delete #"
```

### The framework's own pages

```gherkin
Then I should see the 404 error page
Then I should see the 500 error page
Then the page should not show debug information
When a page of another site sends the login form of "user" to "/users/login"
Then I should see the welcome page
Then the welcome page should report no problems
Then I should see the debug toolbar
When I open the "Sql Log" panel of the debug toolbar
Then the "Sql Log" panel of the debug toolbar should show "Total Queries"
```

`I am an anonymous user`, `I should see "<text>"`, `I press "<button>"`, `I fill in "<field>" with
"<value>"`, the rows of a table, the confirm dialogs, `browser validation for the form "main form" is
disabled` and `the response status code should be 200` are webship-js's own steps, used as they are
and never redefined for this platform.

## Traps found on a real app

- **A delete asks first.** A delete link of a baked list posts a small form after a confirm dialog:
  say `I will accept the next dialog` (or `dismiss`) before the click.
- **The browser refuses an empty required field.** The baked forms mark required fields, so the app
  never sees the form: assert it with `the "Title" field should block submission as required`, or
  turn the browser's checks off (`browser validation for the form "main form" is disabled`) to see
  the app's own error under the field.
- **One answer for every refused login.** A wrong password and an unknown address both read
  "Invalid username or password".
- **A visitor is sent to the login form without a word.** The address carries the page it came from
  (`?redirect=`), and logging in from that form goes back there; from the login page itself, it
  goes to the list of articles.
- **Development or production.** An app built without `--production` runs with debug on: the debug
  toolbar is on every page and an error shows the debug page. In production `/` of a new app is a
  404 (the welcome page shows only with debug on). Tag a scenario of the debug page, the toolbar or
  the welcome page `@development`. `cucumber.js` leaves that tag out of every run, and the `--tags` of
  `cmd-tools-testing.sh` is added to that filter, so it cannot bring it back: switch the app, run the
  lane with `CUCUMBER_TAGS` in the app's container, and switch it back:
   ```bash
   bash cmd-tools-cakephp-cli.sh <app> --environment development
   cd <app> && ddev exec CUCUMBER_TAGS=@development PLAYWRIGHT_BROWSERS_PATH=/mnt/ddev-global-cache/ms-playwright npx cucumber-js tests/features/<name>.feature
   cd .. && bash cmd-tools-cakephp-cli.sh <app> --environment production
   ```
- **An error page makes the browser log "Failed to load resource".** Tag a scenario that opens one
  `@js-off`.

## Rules

- **No account is created in a suite.** No account made in a hook, and the form that adds an account
  is tested through its refusals only, with an address that is already taken.
- **Never the workspace account.** The app's first account is not in the registry.
- **No password in a feature file**, except where a wrong password is the subject.
- **No platform name in a step phrase**: `I should see the 404 error page`, never a phrase that
  names the framework or a plugin. The same holds for a custom step.
- **What a scenario adds, it deletes** in the same scenario: an article added is deleted at its end.
- **A custom step is the last resort**: look in the pack and in webship-js first, write it in
  `<app>/tests/step-definitions/` with a comment block and examples, and say it may belong in
  the pack.
- **Everything runs in the container**, through `cmd-tools-testing.sh`. Never `npx cucumber-js`
  or `npx playwright` on the host.
- **A failing scenario is a result.** No `@wip`, no longer timeout, no looser assertion to turn a
  run green: say what the app did.

## Examples that run

`examples/` holds three features that pass on an app built with
`bash cmd-cakephp-project.sh <app> --install --cms --add-users --sample-data --test-pages --production`
(the scenario tagged `@development` needs the app in development). Copy one into the suite and run it:

```bash
cp ~/workspace/ai-skills/cakephp-scenarios/examples/session.feature ~/workspace/<folder>/<app>/tests/features/
cd ~/workspace/<folder>
bash cmd-tools-testing.sh <app> --run --path tests/features/session.feature
```

| Feature | What it shows |
| --- | --- |
| `examples/session.feature` | The login form, the page a visitor is sent back to, a refused login, logging in and out |
| `examples/lists-and-records.feature` | An article added, changed and deleted with its confirm dialog, the refusals of the form, the page counter, sorting |
| `examples/forms-and-pages.feature` | A taken address refused, a forged token and another site's login form refused, the plain 500 page, the debug toolbar |

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For CakePHP.** Start with `ch10-authentication-authorization.md` (logins, sessions, roles
  and protected pages), `ch06-form-testing-recipes.md` (forms, validation and their messages),
  `ch33-complete-step-definition-reference.md` (every built-in step) and `ch21-when-tests-go-bad.md`
  (flaky, brittle and slow scenarios).
