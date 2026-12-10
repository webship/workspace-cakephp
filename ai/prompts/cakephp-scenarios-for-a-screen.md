Write and run webship-js scenarios for one screen bake made on a CakePHP app: its list, a record's page and its forms.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Write scenarios for the <articles|tags|users> screens of this app (the list, the page of a record, the add and edit forms, the delete), and run them
# ~/workspace/<folder>/<app> · https://<app>.ddev.site · container-based (DDEV by default)
# the phrases are in the cakephp-scenarios skill; the cakephp-tester agent is the one to hand this work over to
# look at the app first: in the Playwright MCP browser, in a tab of your own, open each page by hand once before writing its scenario
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

What to cover:
<what a person does on these screens, and what the app must refuse, one per line>

Read the routes and the installed steps first:
bash cmd-tools-cakephp-cli.sh <app> --run "routes"
grep -hE '^(Given|When|Then)\(' node_modules/@webship-js/cakephp-steps/tests/step-definitions/*.steps.js

Write one feature in tests/features/<screen>.feature, from phrases that exist: webship-js's own steps first
(rows of the table, the order of a column, the confirm dialog of a delete), the pack's where they say more
(the page counter, the sort links, a field's error, the fields of a record).
Log in by the handle of the users registry (administrator, user):
no password in the feature, no account created by a scenario (the form that adds one only through its refusals),
no platform name in a step phrase, and what a scenario adds it deletes at its end.

Then, from the sites folder (cd ..):
bash cmd-tools-testing.sh <app> --dry-run --path tests/features/<screen>.feature
bash cmd-tools-testing.sh <app> --run --path tests/features/<screen>.feature

A failing scenario is a result: tell me what the app did, do not loosen the scenario.
When you are done: the scenarios, the result of the run, and any step you could not find in the pack
"""
```
