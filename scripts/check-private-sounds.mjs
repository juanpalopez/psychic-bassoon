// Fails when a sound of the private sound repo is tracked in this public one. Their licence
// allows them inside the game, not as loose files (owner, 2026-12-25). They are known by their
// folder and by their name: sfx_<unit>_<moment>_<variation>.ogg ends in a number, and no
// public sound does. iCloud may add " 2" to a copy, so the rules allow it. A renamed copy is
// known by its content: scripts/private-sounds.sha256 holds the hash of each private sound,
// made from the commit in .sounds-version (`pnpm update:private-sounds`), and the check fails
// when the two differ. It also checks that .sounds-version is a full commit id, so a bad pin
// fails here and not in a release.
//
//   node scripts/check-private-sounds.mjs [repo folder]
import {execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {join} from 'node:path';

const PRIVATE = [
  /^godot\/private_sounds/,
  /^\.private-sounds/,
  /(^|\/)sfx_\w+_\d+( \d+)?\.(ogg|wav|mp3)(\.import)?$/i,
];

const repo = process.argv[2] ?? '.';
const git = (args, input) =>
  execFileSync('git', args, {cwd: repo, input, maxBuffer: Infinity});
const read = path => {
  try {
    return readFileSync(join(repo, path), 'utf8');
  } catch {
    return '';
  }
};
const fail = errors => {
  for (const error of errors) console.error(error);
  process.exit(1);
};

const pin = read('.sounds-version').trim();
if (!/^[0-9a-f]{40}$/.test(pin)) {
  fail(['.sounds-version is not a full commit id']);
}
const [header, ...hashes] = read('scripts/private-sounds.sha256')
  .trimEnd()
  .split('\n');
if (header !== `# pin ${pin}`) {
  fail([
    'scripts/private-sounds.sha256 was not made from the commit in .sounds-version: run `pnpm update:private-sounds`',
  ]);
}
if (hashes.length === 0 || !hashes.every(h => /^[0-9a-f]{64}$/.test(h))) {
  fail(['scripts/private-sounds.sha256 must hold one sha256 per line']);
}
const known = new Set(hashes);

// The index, not the working copy: it is what gets committed. No size limit, so that music
// is caught too; large files are Git LFS pointers there.
const entries = git(['ls-files', '-s', '-z'])
  .toString()
  .split('\0')
  .filter(Boolean)
  .map(entry => {
    const tab = entry.indexOf('\t');
    const [mode, oid] = entry.slice(0, tab).split(' ');
    return {mode, oid, path: entry.slice(tab + 1)};
  })
  // a submodule's id is a commit, not a file here
  .filter(entry => entry.mode !== '160000');
const blobs = git(
  ['cat-file', '--batch'],
  entries.map(entry => `${entry.oid}\n`).join('')
);

// The sha256 of a file's content, or the one its Git LFS pointer stands for.
function hashOf(data) {
  const pointer =
    /^version https:\/\/git-lfs[^\n]*\noid sha256:([0-9a-f]{64})/.exec(
      data.subarray(0, 200).toString('latin1')
    );
  return pointer ? pointer[1] : createHash('sha256').update(data).digest('hex');
}

const errors = [];
let at = 0;
for (const {path} of entries) {
  // each answer is "<oid> blob <size>\n<content>\n"
  const end = blobs.indexOf('\n', at);
  const size = Number(blobs.toString('latin1', at, end).split(' ')[2]);
  const data = blobs.subarray(end + 1, end + 1 + size);
  at = end + size + 2;
  if (PRIVATE.some(rule => rule.test(path)) || known.has(hashOf(data))) {
    errors.push(`${path} belongs in the private sound repo, not in this one`);
  }
}
if (errors.length > 0) fail(errors);
console.log('No private sound is tracked.');
