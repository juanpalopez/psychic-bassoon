// Rebuilds scripts/private-sounds.sha256 from the commit in .sounds-version, read from the
// clone that scripts/add-private-sounds.sh keeps in .private-sounds. Run it with
// `pnpm update:private-sounds` after moving the pin. Hashes already listed stay: a sound
// that left the private repo must stay out of this one too. No file names are written.
//
//   node scripts/list-private-sounds.mjs [repo folder]
import {execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {existsSync, readFileSync, writeFileSync} from 'node:fs';
import {join} from 'node:path';

const repo = process.argv[2] ?? '.';
const clone = join(repo, '.private-sounds');
const list = join(repo, 'scripts/private-sounds.sha256');
const pin = readFileSync(join(repo, '.sounds-version'), 'utf8').trim();
const git = (...args) =>
  execFileSync('git', ['-C', clone, ...args], {maxBuffer: Infinity});

const sounds = git('ls-tree', '-r', '-z', '--name-only', pin)
  .toString()
  .split('\0')
  .filter(path => /\.(ogg|wav|mp3|flac)$/i.test(path));
if (sounds.length === 0) {
  console.error(`No sounds at ${pin} in ${clone}.`);
  process.exit(1);
}
const hashes = new Set(
  existsSync(list)
    ? readFileSync(list, 'utf8')
        .split('\n')
        .filter(line => /^[0-9a-f]{64}$/.test(line))
    : []
);
for (const path of sounds) {
  const data = git('cat-file', 'blob', `${pin}:${path}`);
  hashes.add(createHash('sha256').update(data).digest('hex'));
}
writeFileSync(list, [`# pin ${pin}`, ...[...hashes].sort(), ''].join('\n'));
console.log(`${hashes.size} hashes listed for ${pin.slice(0, 7)}.`);
