import {spawnSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {mkdirSync, mkdtempSync, rmSync, writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {dirname, join} from 'node:path';
import {afterEach, describe, expect, it} from 'vitest';

const SOUND = 'a private sound';
const HASH = createHash('sha256').update(SOUND).digest('hex');
const dirs: string[] = [];

afterEach(() => {
  for (const dir of dirs.splice(0)) rmSync(dir, {recursive: true, force: true});
});

// A git repository holding `tracked`, checked against a list that names SOUND.
function check(tracked: Record<string, string>, untracked: string[] = []) {
  const root = mkdtempSync(join(tmpdir(), 'private-audio-'));
  dirs.push(root);
  const list = join(root, 'list.sha256');
  writeFileSync(list, `${HASH}  sfx_scrap_goblin_death_1.ogg\n`);
  spawnSync('git', ['init', '-q', root]);
  for (const [path, content] of Object.entries(tracked)) {
    mkdirSync(dirname(join(root, path)), {recursive: true});
    writeFileSync(join(root, path), content);
    spawnSync('git', ['-C', root, 'add', path]);
  }
  for (const path of untracked) {
    mkdirSync(dirname(join(root, path)), {recursive: true});
    writeFileSync(join(root, path), SOUND);
  }
  return spawnSync('node', ['scripts/check-private-audio.mjs', root, list], {
    encoding: 'utf8',
  });
}

describe('private sound check', () => {
  it('accepts the public sounds and untracked private copies', () => {
    const result = check(
      {'godot/assets/audio/sfx/sfx_paper_tear.ogg': 'public'},
      ['godot/private_audio/sfx_scrap_goblin_death_1.ogg']
    );
    expect(result.status).toBe(0);
  });

  it.each([
    'godot/private_audio/anything.txt',
    'godot/assets/audio/sfx/sfx_scrap_goblin_death_1.ogg',
    'docs/sfx_thimble_mortar_impact_12.wav',
  ])('rejects the path %s', path => {
    const result = check({[path]: 'other bytes'});
    expect(result.status).toBe(1);
    expect(result.stderr).toContain(path);
  });

  it('rejects a renamed copy', () => {
    expect(check({'docs/clip.bin': SOUND}).status).toBe(1);
  });

  it('rejects a Git LFS pointer to a private sound', () => {
    const pointer = `version https://git-lfs.github.com/spec/v1\noid sha256:${HASH}\nsize 9\n`;
    expect(check({'assets-src/clip.dat': pointer}).status).toBe(1);
  });

  it('passes on this repository', () => {
    const result = spawnSync('node', ['scripts/check-private-audio.mjs'], {
      encoding: 'utf8',
    });
    expect(result.status).toBe(0);
  });
});
