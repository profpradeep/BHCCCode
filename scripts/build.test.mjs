import { withHatch, pinnedCommit } from './hatch-source.mjs';
import test from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { existsSync, copyFileSync, cpSync, mkdirSync, mkdtempSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');


test('builds all platforms from a separate working directory and validates before copying', t => {
  const temp = mkdtempSync(join(tmpdir(), 'BHCC build test '));
  t.after(() => rmSync(temp, { force: true, recursive: true }));
  const app = join(temp, 'distribution');
  const hatch = join(temp, 'hatch');
  mkdirSync(join(app, 'scripts'), { recursive: true });
  for (const file of ['scripts/hatch-source.mjs', 'scripts/build.mjs', 'scripts/build.ps1']) copyFileSync(join(root, file), join(app, file));
  // Use the actual release builder, but keep both checkouts and their outputs untouched.
  withHatch({}, source => {
    for (const file of ['release/build-release.mjs', 'release/install-windows.ps1.template',
      'release/unix-release.mjs', 'release/install-unix.sh.template',
      'cli/bin', 'cli/lib', 'cli/branding.json', 'cli/package.json', 'scripts', 'vscode-profile']) {
      cpSync(join(source, file), join(hatch, file), { recursive: true });
    }
  });
  const run = (args = [], repo = '') => spawnSync(process.execPath, [join(app, 'scripts/build.mjs'), ...args], {
    cwd: temp, encoding: 'utf8', env: { ...process.env, HATCH_REPO: repo },
  });
  const success = result => assert.equal(result.status, 0, result.stdout + result.stderr);
  const profile = join(app, 'vscode-profile', 'settings.json');
  const defaults = join(hatch, 'vscode-profile', 'settings.json');
  const originalDefaults = readFileSync(defaults, 'utf8');
  const overrides = {
    'editor.formatOnSave': false,
    'workbench.colorTheme': 'Campus Theme',
    'github.copilot.enable': { '*': false, javascript: false },
    'campus.tools': ['example'],
  };
  mkdirSync(dirname(profile));
  writeFileSync(profile, JSON.stringify(overrides));
  success(run([], hatch));
  assert.match(run(['--latest', '--hatch-path', hatch]).stderr, /Choose either/);
  const merged = readFileSync(profile, 'utf8');
  assert.deepEqual(JSON.parse(merged), { ...JSON.parse(originalDefaults), ...overrides });
  assert.equal(readFileSync(defaults, 'utf8'), originalDefaults);
  const custom = join(temp, 'custom source');
  renameSync(hatch, custom);
  success(run([], custom));
  assert.equal(readFileSync(profile, 'utf8'), merged);
  success(run(['--hatch-path', 'custom source'], 'missing'));
  if (process.platform === 'win32') {
    success(spawnSync('powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass',
      '-File', join(app, 'scripts/build.ps1'), '-HatchPath', custom], {
      cwd: temp, encoding: 'utf8', env: { ...process.env, HATCH_REPO: 'missing' },
    }));
  }
  const dist = join(custom, 'release', 'dist');
  for (const os of ['Linux', 'macOS']) {
    const obsolete = 'BHCC-Code-' + os + '.zip';
    assert.equal(existsSync(join(dist, obsolete)), false);
    assert.equal(existsSync(join(app, obsolete)), false);
  }
  const archives = ['BHCC-Code-Windows.zip',
    'BHCC-Code-macOS.tar.gz', 'BHCC-Code-Linux.tar.gz'];
  for (const file of archives) assert.equal(existsSync(join(app, file)), false);
  const files = [...archives, 'install.sh', 'install.ps1'];
  const snapshot = () => files.map(file => readFileSync(join(app, archives.includes(file) ? 'artifacts' : '', file)));
  if (!process.env.HATCH_REPO) {
    const pinned = run();
    success(pinned);
    assert.ok(pinned.stdout.includes('Hatch commit ' + pinnedCommit));
    const latest = run(['--latest'], 'missing');
    success(latest);
    assert.match(latest.stdout, /Hatch commit [a-f0-9]{40}/);
  }
  success(run([], custom));
  const originals = snapshot();
  files.forEach((file, i) => {
    const built = file.startsWith('install.') ? 'BHCC-Code-' + file : file;
    assert.deepEqual(originals[i], readFileSync(join(dist, built)));
  });
  const installer = readFileSync(join(app, 'install.sh'), 'utf8');
  for (const file of archives.slice(1)) assert.ok(installer.includes('/main/artifacts/' + file));
  const missing = run([], 'absent');
  assert.notEqual(missing.status, 0);
  assert.match(missing.stderr, /Hatch release builder missing/);
  writeFileSync(profile, '{invalid');
  assert.notEqual(run([], custom).status, 0);
  assert.equal(readFileSync(profile, 'utf8'), '{invalid');
  assert.deepEqual(snapshot(), originals);
  writeFileSync(profile, merged);
  writeFileSync(join(custom, 'vscode-profile', 'settings.json'), '{"example.newDefault":true}');
  writeFileSync(join(custom, 'release', 'build-release.mjs'), 'process.exit(0)');
  writeFileSync(join(dist, 'BHCC-Code-Linux.tar.gz'), 'wrong archive');
  const mismatch = run([], custom);
  assert.notEqual(mismatch.status, 0);
  assert.match(mismatch.stderr, /SHA-256 does not match BHCC-Code-Linux/);
  assert.equal(readFileSync(profile, 'utf8'), merged);
  assert.deepEqual(snapshot(), originals);
  writeFileSync(join(dist, 'BHCC-Code-install.ps1'), 'wrong package');
  const bad = run([], custom);
  assert.notEqual(bad.status, 0);
  assert.match(bad.stderr, /does not match/);
  assert.deepEqual(snapshot(), originals);
});
