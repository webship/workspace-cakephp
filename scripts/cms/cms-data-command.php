<?php
declare(strict_types=1);

namespace App\Command;

use Cake\Command\Command;
use Cake\Console\Arguments;
use Cake\Console\ConsoleIo;

/**
 * Written by the Webship Workspace into src/Command/ for the time of one call,
 * then removed. It writes accounts and sample content through the app's own
 * tables, so a password is hashed the way the app hashes it:
 *
 *   bin/cake webship_workspace_data
 *
 * It reads tmp/webship-workspace-data.json:
 *   {"action": "save" | "delete" | "list",
 *    "accounts": [{"email": "…", "password": "…"}, …],
 *    "owner": "…", "tags": ["News", "Tips"],
 *    "articles": [{"title": "…", "slug": "…", "body": "…", "published": true, "tags": ["News"]}, …]}
 *
 * save: an account that is there (by its address) gets its password back;
 * content that is there (an article by its slug, a tag by its title) is left
 * as it is. delete: the accounts of those addresses go, with their articles.
 * list: every account of the app, with how many articles it owns.
 */
class WebshipWorkspaceDataCommand extends Command
{
    public static function defaultName(): string
    {
        return 'webship_workspace_data';
    }

    public function execute(Arguments $args, ConsoleIo $io): int
    {
        $job = json_decode((string)file_get_contents(TMP . 'webship-workspace-data.json'), true, 512, JSON_THROW_ON_ERROR);
        $users = $this->fetchTable('Users');
        $articles = $this->fetchTable('Articles');

        if ($job['action'] === 'list') {
            foreach ($users->find()->orderBy(['Users.id' => 'ASC']) as $user) {
                $io->out(sprintf('  %s (%d article(s))', $user->email, $articles->find()->where(['user_id' => $user->id])->count()));
            }

            return static::CODE_SUCCESS;
        }

        foreach ($job['accounts'] ?? [] as $account) {
            $user = $users->find()->where(['email' => $account['email']])->first();
            if ($job['action'] === 'delete') {
                if ($user !== null) {
                    foreach ($articles->find()->where(['user_id' => $user->id]) as $article) {
                        $articles->deleteOrFail($article);
                    }
                    $users->deleteOrFail($user);
                }
                $io->out(sprintf('  %s %s', $account['email'], $user === null ? 'is not there' : 'deleted'));

                continue;
            }
            $user = $users->patchEntity($user ?? $users->newEmptyEntity(), ['email' => $account['email'], 'password' => $account['password']]);
            $users->saveOrFail($user);
            $io->out(sprintf('  %s', $account['email']));
        }
        if ($job['action'] === 'delete') {
            return static::CODE_SUCCESS;
        }

        $tags = $this->fetchTable('Tags');
        $tagIds = [];
        foreach ($job['tags'] ?? [] as $title) {
            $tag = $tags->find()->where(['title' => $title])->first() ?? $tags->saveOrFail($tags->newEntity(['title' => $title]));
            $tagIds[$title] = $tag->id;
        }

        if (!empty($job['articles'])) {
            $owner = $users->find()->where(['email' => $job['owner']])->first();
            if ($owner === null) {
                $io->err(sprintf('  No account %s to own the sample articles.', $job['owner']));

                return static::CODE_ERROR;
            }
            $made = 0;
            foreach ($job['articles'] as $item) {
                if ($articles->exists(['slug' => $item['slug']])) {
                    continue;
                }
                $article = $articles->newEntity([
                    'user_id' => $owner->id,
                    'title' => $item['title'],
                    'slug' => $item['slug'],
                    'body' => $item['body'],
                    'published' => $item['published'],
                    'tags' => ['_ids' => array_map(fn ($t) => $tagIds[$t], $item['tags'] ?? [])],
                ], ['associated' => ['Tags']]);
                $articles->saveOrFail($article, ['associated' => ['Tags']]);
                $made++;
            }
            $io->out(sprintf('  %d sample article(s) added, %d there already', $made, count($job['articles']) - $made));
        }

        return static::CODE_SUCCESS;
    }
}
