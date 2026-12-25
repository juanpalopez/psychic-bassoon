// Fails when a sound of the private sound repo is tracked in this public one. Their licence
// allows them inside the game, not as loose files (owner, 2026-12-25). They are known by their
// folder and by their name: sfx_<unit>_<moment>_<variation>.ogg ends in a number, and no
// public sound does. iCloud may add " 2" to a copy, so the rules allow it. A renamed copy is
// known by its content: scripts/private-sounds.sha256 lists the hash of each file. When
// .sounds-version moves, add the new files' hashes (`shasum -a 256 sfx/*.ogg` in the sound
// repo) and keep the old ones, which must stay out too. It also checks that
// .sounds-version is a full commit id, so a bad pin fails here and not in a release.
//
//   node scripts/check-private-sounds.mjs [repo folder]
import {execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {existsSync, lstatSync, readFileSync} from 'node:fs';
import {join} from 'node:path';

const PRIVATE = [
  /^godot\/private_sounds/,
  /^\.private-sounds/,
  /(^|\/)sfx_\w+_\d+( \d+)?\.(ogg|wav|mp3)(\.import)?$/i,
];

// the effects are a few kilobytes; this leaves room and skips models and textures
const MAX_HASHED_BYTES = 1_000_000;

// the list beside this script, whichever repo folder is checked
const known = new Set(
  readFileSync(new URL('private-sounds.sha256', import.meta.url), 'utf8')
    .split('\n')
    .map(line => line.split(/\s+/)[0])
    .filter(Boolean)
);

// The sha256 of a file's content, or the one its Git LFS pointer stands for.
function hashOf(data) {
  const pointer =
    /^version https:\/\/git-lfs[^\n]*\noid sha256:([0-9a-f]{64})/.exec(
      data.subarray(0, 200).toString('latin1')
    );
  return pointer ? pointer[1] : createHash('sha256').update(data).digest('hex');
}

function isKnownSound(path) {
  const stat = lstatSync(path, {throwIfNoEntry: false});
  if (!stat?.isFile() || stat.size > MAX_HASHED_BYTES) return false;
  return known.has(hashOf(readFileSync(path)));
}

const repo = process.argv[2] ?? '.';
const tracked = execFileSync('git', ['ls-files', '-z'], {
  cwd: repo,
  encoding: 'utf8',
  maxBuffer: 64 * 1024 * 1024,
}).split('\0');
const found = tracked.filter(
  path =>
    PRIVATE.some(rule => rule.test(path)) ||
    (path !== '' && isKnownSound(join(repo, path)))
);
for (const path of found) {
  console.error(`${path} belongs in the private sound repo, not in this one`);
}
const pin = join(repo, '.sounds-version');
const badPin =
  !existsSync(pin) || !/^[0-9a-f]{40}\s*$/.test(readFileSync(pin, 'utf8'));
if (badPin) console.error('.sounds-version is not a full commit id');
if (found.length > 0 || badPin) process.exit(1);
console.log('No private sound is tracked.');
