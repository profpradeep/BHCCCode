import { execFileSync } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

const upstream = 'https://github.com/pradeepselvakumar/hatch.git';
export const pinnedCommit = '0d39d9d7c1a7b461600c6283f8c01ff9c0614141';

export function withHatch({ latest, 'hatch-path': path }, build) {
  if (latest && path) throw new Error('Choose either --latest or --hatch-path.');
  const local = path || process.env.HATCH_REPO;
  if (!latest && local) return build(resolve(local));

  const ref = latest ? 'refs/heads/main' : pinnedCommit;
  const cwd = mkdtempSync(join(tmpdir(), 'bhcc-hatch-'));
  try {
    const git = (...args) => execFileSync('git', args, {
      cwd, encoding: 'utf8', stdio: ['ignore', 'pipe', 'inherit'],
    }).trim();
    git('init', '--quiet');
    git('fetch', '--quiet', '--no-tags', '--depth=1', upstream, ref);
    const commit = git('rev-parse', 'FETCH_HEAD^{commit}');
    if (!latest && commit !== pinnedCommit) throw new Error('Unexpected Hatch commit ' + commit);
    git('checkout', '--quiet', '--detach', commit);
    console.log('Hatch commit ' + commit);
    return build(cwd);
  } finally {
    rmSync(cwd, { recursive: true, force: true });
  }
}
