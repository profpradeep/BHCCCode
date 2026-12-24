import { withHatch } from './hatch-source.mjs';
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, renameSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const name = 'BHCC Code';
const command = 'bhcc-code';
const repository = 'https://raw.githubusercontent.com/profpradeep/BHCCCode/main';
const downloads = repository + '/artifacts';
const settings = repository + '/vscode-profile/settings.json';
const prefix = name.replaceAll(' ', '-');

function verifyInstaller(script, zip) {
  // Validate the embedded bytes on every OS, even without PowerShell.
  const text = readFileSync(script, 'utf8');
  const payload = text.match(/^\s*\$embedded = '([a-zA-Z0-9+/=]+)'/m)?.[1];
  const hash = createHash('sha256').update(zip).digest('hex');
  if (!payload || !Buffer.from(payload, 'base64').equals(zip) || !text.includes("$sha256 = '" + hash + "'")) {
    throw new Error('The standalone installer does not match the Windows ZIP and checksum.');
  }
  if (process.platform === 'win32') {
    // Windows PowerShell needs its own module lookup when called from pwsh.
    const env = Object.fromEntries(Object.entries(process.env).filter(([key]) => key.toLowerCase() !== 'psmodulepath'));
    execFileSync('powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass',
      '-File', script, '-VerifyOnly'], { env, stdio: 'inherit' });
  }
}

function readProfile(file) {
  const profile = JSON.parse(readFileSync(file, 'utf8').replace(/^\uFEFF/, ''));
  if (!profile || typeof profile !== 'object' || Array.isArray(profile)) {
    throw new Error('Expected a settings object in ' + file);
  }
  return profile;
}

function profileUpdate(hatch) {
  const file = join('vscode-profile', 'settings.json');
  const defaults = readProfile(join(hatch, file));
  const existing = readProfile(join(root, file));
  const added = Object.keys(defaults).filter(key => !Object.hasOwn(existing, key));
  // Each VS Code setting is a whole value, including arrays and objects.
  return { file, added, merged: { ...defaults, ...existing } };
}

function build() {
  const { values } = parseArgs({ options: { latest: { type: 'boolean' }, 'hatch-path': { type: 'string' }, help: { type: 'boolean' } } });
  if (values.help) {
    console.log('node scripts/build.mjs [--latest | --hatch-path PATH]\nUses pinned Hatch by default. --latest fetches main. HATCH_REPO selects a local checkout.');
    return;
  }
  withHatch(values, buildRelease);
}

function buildRelease(hatch) {
  const builder = join(hatch, 'release', 'build-release.mjs');
  if (!existsSync(builder) || !statSync(builder).isFile()) {
    throw new Error('Hatch release builder missing at ' + builder + '. Set --hatch-path or HATCH_REPO to a Hatch checkout.');
  }
  const profile = profileUpdate(hatch);
  console.log('Building with ' + builder);
  execFileSync(process.execPath, [builder, '--name', name, '--command', command, '--settings-source', settings, '--download-base-url', downloads],
    { cwd: hatch, stdio: 'inherit' });

  const dist = join(hatch, 'release', 'dist');
  const windows = prefix + '-Windows.zip';
  const stage = mkdtempSync(join(root, '.build-'));
  try {
    // Check every output before replacing any distribution files.
    const zip = readFileSync(join(dist, windows));
    if (zip.readUInt32LE(0) !== 0x04034b50) throw new Error('Invalid ZIP: ' + windows);
    writeFileSync(join(stage, windows), zip);
    const script = join(stage, 'install.ps1');
    writeFileSync(script, readFileSync(join(dist, prefix + '-install.ps1')));
    verifyInstaller(script, zip);
    const files = [windows];
    const unix = readFileSync(join(dist, prefix + '-install.sh'), 'utf8');
    if (unix.includes('\r')) throw new Error('install.sh must use Unix line endings.');
    for (const os of ['macOS', 'Linux']) {
      const file = prefix + '-' + os + '.tar.gz';
      const data = readFileSync(join(dist, file));
      const hash = createHash('sha256').update(data).digest('hex');
      const entry = unix.split('\n').find(line => line.includes("platform=" + os + ";"));
      if (!entry?.includes("url='" + downloads + '/' + file + "'") || !entry.includes("expected='" + hash + "'")) {
        throw new Error('Installer URL or SHA-256 does not match ' + file);
      }
      writeFileSync(join(stage, file), data);
      files.push(file);
    }
    writeFileSync(join(stage, 'install.sh'), unix, { mode: 0o755 });
    if (process.platform !== 'win32') execFileSync('/bin/bash', ['-n', join(stage, 'install.sh')]);
    if (profile.added.length) {
      writeFileSync(join(stage, 'settings.json'), JSON.stringify(profile.merged, null, 2) + '\n');
    }
    const artifacts = join(root, 'artifacts');
    mkdirSync(artifacts, { recursive: true });
    for (const file of [...files, 'install.ps1', 'install.sh']) {
      const destination = join(files.includes(file) ? artifacts : root, file);
      renameSync(join(stage, file), destination);
      console.log('Updated ' + destination);
    }
    if (profile.added.length) {
      renameSync(join(stage, 'settings.json'), join(root, profile.file));
      console.log('Added Hatch settings: ' + profile.added.join(', '));
    }
  } finally {
    rmSync(stage, { recursive: true, force: true });
  }
}

try {
  build();
} catch (error) {
  console.error('Build failed: ' + error.message);
  process.exitCode = 1;
}
