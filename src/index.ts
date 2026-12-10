/**
 * CakePHP for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the
 * cake tool in the sites folders, their functions, argparse and the files of the CMS tutorial under
 * core/scripts/plugins/cakephp/,
 * and its AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill
 * in AI Skills, the command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn
 * for it: the builder is in the Build list because it is a cmd-*-project.sh, the row menus are the
 * core's, the AI items are listed like any other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the
 * dashboard's own files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/** The plugin's name. A CakePHP project has the DDEV project type cakephp; the plugin knows it by its files (bin/cake). */
export const PLATFORM = 'cakephp';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-cakephp-project.sh', 'cmd-tools-cakephp-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['cakephp-site-builder', 'cakephp-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['cakephp-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['cakephp-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['cakephp-build-and-test', 'cakephp-scenarios-for-a-screen'];

/** What the assistant is told about CakePHP in this workspace. */
export function assistantContext(): string {
  return [
    'CakePHP (a plugin, @webship.co/workspace-cakephp): a CakePHP app is built with',
    '`bash cmd-cakephp-project.sh <name> --install --cms --add-users --sample-data` from a sites folder (dev, test, sandboxes, demos),',
    'from the official app skeleton, with the CMS tutorial of the framework\'s book when `--cms` is given',
    '(users, articles and tags, their screens made with bake, the Authentication plugin\'s login at /users/login),',
    'in a container like every other project (DDEV project type cakephp, docroot webroot), at https://<name>.ddev.site;',
    '`--sample-data` adds 2 tags and 25 articles, `--test-pages` a page that raises an error,',
    '`--production` runs it as a live app runs (DEBUG false: no debug toolbar, the plain error pages).',
    '`bash cmd-tools-cakephp-cli.sh <name>` says what the app is; `--run "<command>"` runs bin/cake in it,',
    '`--update` updates its packages and migrates, `--environment development|production` switches DEBUG,',
    '`--add-users` adds the default accounts (administrator, user; they need the CMS tutorial).',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the CakePHP step pack; `--run` runs the suite.',
    `For CakePHP work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <app>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Never run php, composer or bin/cake on the host for a project; the container tool writes its database settings (config/.env).',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
