// Fails when a private sound effect is committed to this public repository: the ElevenLabs
// terms allow the effects inside the game but not as separate files (docs/art/AUDIO.md).
// It looks at what git tracks, so the fetched, ignored copies on disk are fine.
import {execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {lstatSync, readFileSync} from 'node:fs';
import {basename, join} from 'node:path';

const PRIVATE_DIR = 'godot/private_audio/';
// the private repository's naming: sfx_<unit>_<moment>_<variation>
const PRIVATE_NAME =
  /^sfx_.+_(attack|death|grunt|fire|impact)_\d+\.(ogg|wav|mp3|flac)$/i;
// the effects are a few kilobytes; this leaves room and skips models and textures
const MAX_HASHED_BYTES = 1_000_000;

const root = process.argv[2] ?? '.';
const listFile = process.argv[3] ?? 'scripts/private-audio.sha256';
const known = new Set(
  readFileSync(listFile, 'utf8')
    .split('\n')
    .map(line => line.split(/\s+/)[0])
    .filter(Boolean)
);

const tracked = execFileSync('git', ['-C', root, 'ls-files', '-z'], {
  encoding: 'utf8',
  maxBuffer: 64 * 1024 * 1024,
})
  .split('\0')
  .filter(Boolean);

// The sha256 of the file, or the one a Git LFS pointer stands for.
function hashOf(data) {
  const pointer =
    /^version https:\/\/git-lfs[^\n]*\noid sha256:([0-9a-f]{64})/.exec(
      data.subarray(0, 200).toString('latin1')
    );
  return pointer ? pointer[1] : createHash('sha256').update(data).digest('hex');
}

const errors = [];
for (const path of tracked) {
  if (path.startsWith(PRIVATE_DIR) || PRIVATE_NAME.test(basename(path))) {
    errors.push(`${path}: a private sound's place or name`);
    continue;
  }
  const full = join(root, path);
  const stat = lstatSync(full, {throwIfNoEntry: false});
  if (!stat?.isFile() || stat.size > MAX_HASHED_BYTES) continue;
  if (known.has(hashOf(readFileSync(full)))) {
    errors.push(`${path}: the content of a private sound`);
  }
}

if (errors.length > 0) {
  for (const error of errors) console.error(error);
  console.error('Private sounds must never be committed to this repository.');
  process.exit(1);
}
console.log(`No private sound among ${tracked.length} tracked files.`);
