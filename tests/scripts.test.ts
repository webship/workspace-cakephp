import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-cakephp.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['ts-node/register'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled.
 * A CakePHP app has the framework's console (bin/cake) and an Application on the framework's; `cms` adds the
 * CMS tutorial (the users table, the login page and the Authentication plugin).
 */
function project(kind: 'cakephp' | 'drupal', { cms = true } = {}) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'cakephp-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'cakephp' ? 'cakephp' : 'drupal11'}\ndocroot: ${kind === 'cakephp' ? 'webroot' : 'web'}\n`);
  if (kind === 'cakephp') {
    for (const d of ['bin', 'src', 'tmp']) fs.mkdirSync(path.join(dir, d), { recursive: true });
    fs.writeFileSync(path.join(dir, 'bin', 'cake'), '#!/usr/bin/env sh\n');
    fs.writeFileSync(path.join(dir, 'src', 'Application.php'), '<?php\nnamespace App;\nuse Cake\\Http\\BaseApplication;\nclass Application extends BaseApplication {}\n');
    if (cms) {
      fs.mkdirSync(path.join(dir, 'src', 'Model', 'Table'), { recursive: true });
      fs.mkdirSync(path.join(dir, 'templates', 'Users'), { recursive: true });
      fs.mkdirSync(path.join(dir, 'vendor', 'cakephp', 'authentication'), { recursive: true });
      fs.writeFileSync(path.join(dir, 'src', 'Model', 'Table', 'UsersTable.php'), '<?php\n');
      fs.writeFileSync(path.join(dir, 'templates', 'Users', 'login.php'), '<?php\n');
    }
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.6' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  fs.mkdirSync(path.join(scripts, 'plugins', 'cakephp'), { recursive: true });
  for (const f of ['testing/site.feature', 'scripts/cms/cms-data-command.php']) fs.copyFileSync(path.join(PKG, f), path.join(scripts, 'plugins', 'cakephp', path.basename(f)));
  return { root, dir, scripts };
}

/** Run bash with the plugin's functions sourced and `ddev` replaced by a recorder that also logs the job the app's command would read. */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = 'ddev() { echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ; if [ "$1" == "exec" ] && [ -f tmp/webship-workspace-data.json ] ; then cat tmp/webship-workspace-data.json >> "${DDEV_LOG:-/dev/null}" ; echo >> "${DDEV_LOG:-/dev/null}" ; fi ; return 0 ; }';
  const r = spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`],
    { encoding: 'utf8', env: { ...process.env, ...env } });
  return r;
}

const job = (log: string) => JSON.parse(fs.readFileSync(log, 'utf8').split('\n').find((l) => l.startsWith('{')) as string);

test('the default accounts are the two the step pack names, with example addresses', () => {
  const r = bash('set_cakephp_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; p="user_${u}_password" ; echo "${!n}|${!m}|${!p}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator', 'user']);
  for (const [name, mail, password] of rows) {
    assert.strictEqual(mail, `${name}@example.com`);
    assert.ok(password.length >= 8);
  }
});

test('the accounts are written through the app by a command of its own, and removed through it', () => {
  const p = project('cakephp');
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log };
  let r = bash('set_cakephp_users ; add_cakephp_users', env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(fs.readFileSync(log, 'utf8'), /^ddev exec bin\/cake webship_workspace_data$/m);
  let written = job(log);
  assert.strictEqual(written.action, 'save');
  assert.deepStrictEqual(written.accounts.map((a: any) => a.email), ['administrator@example.com', 'user@example.com']);
  assert.ok(written.accounts.every((a: any) => a.password.length >= 8));
  assert.strictEqual(written.articles, undefined, 'no sample content unless asked');
  assert.deepStrictEqual(fs.readdirSync(path.join(p.dir, 'src', 'Command')), [], 'the command of the call is gone');
  assert.deepStrictEqual(fs.readdirSync(path.join(p.dir, 'tmp')), [], 'and its list too');
  fs.writeFileSync(log, '');
  r = bash('set_cakephp_users ; cancel_cakephp_users', env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  written = job(log);
  assert.strictEqual(written.action, 'delete');
  assert.deepStrictEqual(written.accounts.map((a: any) => a.email), ['administrator@example.com', 'user@example.com']);
});

test('the sample content is 2 tags and 25 articles of one owner, the odd ones published', () => {
  const p = project('cakephp');
  const log = path.join(p.root, 'ddev.log');
  const r = bash(`cd ${p.dir} && printf '' | cakephp_write_data save administrator@example.com`, { WORKSPACE_SCRIPTS: p.scripts, DDEV_LOG: log });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const written = job(log);
  assert.strictEqual(written.owner, 'administrator@example.com');
  assert.deepStrictEqual(written.tags, ['News', 'Tips']);
  assert.strictEqual(written.articles.length, 25);
  assert.strictEqual(written.articles.filter((a: any) => a.published).length, 13);
  assert.deepStrictEqual(written.articles[0], { title: 'Sample article 01', slug: 'sample-article-01', body: 'The body of sample article 01.', published: true, tags: ['News'] });
});

test('an app without the CMS tutorial has no accounts to write, and says so', () => {
  const p = project('cakephp', { cms: false });
  const r = bash('set_cakephp_users ; add_cakephp_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /no CMS tutorial/);
});

test('the environment is DEBUG in the config/.env the container tool writes', () => {
  const p = project('cakephp');
  fs.mkdirSync(path.join(p.dir, 'config'), { recursive: true });
  fs.writeFileSync(path.join(p.dir, 'config', '.env'), 'export APP_NAME="site1"\nexport DEBUG="true"\n');
  let r = bash(`cd ${p.dir} && cakephp_set_environment production`);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'config', '.env'), 'utf8'), 'export APP_NAME="site1"\nexport DEBUG="false"\n');
  r = bash(`cd ${p.dir} && cakephp_set_environment development`);
  assert.match(fs.readFileSync(path.join(p.dir, 'config', '.env'), 'utf8'), /^export DEBUG="true"$/m);
});

test('the testing hook adds the step pack, the users registry, the login addresses, the tags and a first feature to a CakePHP project, once', () => {
  const p = project('cakephp');
  const log = path.join(p.root, 'ddev.log');
  const run = () => bash(`cd ${p.dir} && testing_configure_cakephp ${p.dir}`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  const r = run();
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/cakephp-steps'], '^2.0.0');
  assert.strictEqual(pkg.devDependencies['webship-js'], '^2.0.6', 'what was there stays');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  const lines = cucumber.split('\n');
  const core = lines.findIndex((l) => l.includes('node_modules/webship-js/tests/step-definitions'));
  assert.strictEqual(lines[core + 1], "      'node_modules/@webship-js/cakephp-steps/tests/step-definitions/**/*.js',", 'the pack is listed right after webship-js');
  assert.match(cucumber, /administrator: \{ email: process\.env\.CAKEPHP_ADMINISTRATOR_EMAIL \|\| 'administrator@example\.com', password: process\.env\.CAKEPHP_ADMINISTRATOR_PASSWORD \|\| '[^']+' \},/);
  assert.match(cucumber, /loginPath: process\.env\.LOGIN_PATH \|\| '\/users\/login',/);
  assert.match(cucumber, /logoutPath: process\.env\.LOGOUT_PATH \|\| '\/users\/logout',/);
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail and not @development',/);
  // Still a module node can load, with the registry where webship-js reads it.
  const loaded = spawnSync(process.execPath, ['-e', `const c = require(${JSON.stringify(path.join(p.dir, 'cucumber.js'))}).default; console.log(JSON.stringify([c.require, Object.keys(c.worldParameters.users), c.tags, c.worldParameters.loginPath, c.worldParameters.users.user.email]))`], { encoding: 'utf8', env: { ...process.env, LAUNCH_URL: 'https://site1.ddev.site' } });
  assert.strictEqual(loaded.status, 0, loaded.stderr);
  const [requires, handles, tags, loginPath, email] = JSON.parse(loaded.stdout);
  assert.strictEqual(requires.length, 3);
  assert.deepStrictEqual(handles, ['administrator', 'user']);
  assert.match(tags, /not @development/);
  assert.strictEqual(loginPath, '/users/login');
  assert.strictEqual(email, 'user@example.com');
  assert.ok(fs.existsSync(path.join(p.dir, 'tests', 'features', 'site.feature')));
  assert.match(fs.readFileSync(log, 'utf8'), /"email": "user@example\.com", "password": "[^"]+"/, 'an app with the CMS tutorial gets the default accounts');
  // Again, after a person changed the feature: nothing is doubled, nothing is reset.
  fs.writeFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'Feature: mine\n');
  assert.strictEqual(run().status, 0);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8'), 'Feature: mine\n');
});

test('in an app whose package.json is a module, cucumber.js becomes an ES module and tests/ stays CommonJS, once', () => {
  const p = project('cakephp');
  fs.writeFileSync(path.join(p.dir, 'package.json'), JSON.stringify({ name: 'site1', private: true, type: 'module', devDependencies: { 'webship-js': '^2.0.16' } }, null, 2));
  const run = () => bash(`cd ${p.dir} && testing_configure_cakephp ${p.dir}`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  const r = run();
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const src = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(src, /^const config = \{/m);
  assert.doesNotMatch(src, /module\.exports/);
  assert.match(src, /\nexport default config\.default;\n$/);
  assert.deepStrictEqual(JSON.parse(fs.readFileSync(path.join(p.dir, 'tests', 'package.json'), 'utf8')), { type: 'commonjs' });
  const url = 'file://' + path.join(p.dir, 'cucumber.js');
  const loaded = spawnSync(process.execPath, ['--input-type=module', '-e', `const c = (await import(${JSON.stringify(url)})).default; console.log(JSON.stringify([c.require.length, Object.keys(c.worldParameters.users), c.tags]))`], { encoding: 'utf8', env: { ...process.env, LAUNCH_URL: 'https://site1.ddev.site' } });
  assert.strictEqual(loaded.status, 0, loaded.stderr);
  const [requires, handles, tags] = JSON.parse(loaded.stdout);
  assert.strictEqual(requires, 3);
  assert.deepStrictEqual(handles, ['administrator', 'user']);
  assert.match(tags, /not @development/);
  assert.strictEqual(run().status, 0);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), src);
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`cd ${p.dir} && testing_configure_cakephp ${p.dir}`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0);
  assert.strictEqual(r.stdout, '');
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.ok(!fs.existsSync(path.join(p.dir, 'tests')));
});

test('the cake tool refuses a project that is not CakePHP', () => {
  const p = project('drupal');
  const r = bash('PROJECT_NAME=site1 ; RUN="routes" ; trim_project_name() { :; } ; cakephp_cli_tool', { WORKSPACE_ROOT: p.root, doc_name: 'dev' });
  assert.strictEqual(r.status, 1);
  assert.match(r.stdout, /is not a CakePHP project/);
});

test('the first feature names no platform in a step, and no password', () => {
  const feature = fs.readFileSync(path.join(PKG, 'testing', 'site.feature'), 'utf8');
  const steps = feature.split('\n').filter((l) => /^\s*(Given|When|Then|And|But) /.test(l));
  assert.ok(steps.length >= 10);
  for (const s of steps) assert.doesNotMatch(s, /cake ?php|\bcake\b|\bbake\b/i, s);
  assert.doesNotMatch(feature, /dD\.123123ddd/, "no password of an account");
  assert.doesNotMatch(feature, /"\/users\/add"|webship_workspace_data/i, 'a suite never creates an account');
});
