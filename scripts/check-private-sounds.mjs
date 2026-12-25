// Fails when a sound of the private sound repo is tracked in this public one. Their licence
// allows them inside the game, not as loose files (owner, 2026-12-25). They are known by their
// folder and by their name: sfx_<unit>_<moment>_<variation>.ogg ends in a number, and no
// public sound does.
//
//   node scripts/check-private-sounds.mjs [repo folder]
import {execFileSync} from 'node:child_process';

const PRIVATE = [
  /^godot\/private_sounds\//,
  /^\.private-sounds(\/|$)/,
  /(^|\/)sfx_\w+_\d+\.(ogg|wav|mp3)(\.import)?$/i,
];

const tracked = execFileSync('git', ['ls-files', '-z'], {
  cwd: process.argv[2] ?? '.',
  encoding: 'utf8',
  maxBuffer: 64 * 1024 * 1024,
}).split('\0');
const found = tracked.filter(path => PRIVATE.some(rule => rule.test(path)));
for (const path of found) {
  console.error(`${path} belongs in the private sound repo, not in this one`);
}
if (found.length > 0) process.exit(1);
console.log('No private sound is tracked.');
