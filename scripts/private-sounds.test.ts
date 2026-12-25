import {execFileSync, spawnSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {
  copyFileSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  readdirSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import {tmpdir} from 'node:os';
import {join, resolve} from 'node:path';
import {afterEach, beforeEach, describe, expect, it} from 'vitest';

let dir = '';
let game = '';
let sounds = '';

function git(cwd: string, ...args: string[]): string {
  const who = ['-c', 'user.name=test', '-c', 'user.email=test@example.com'];
  return execFileSync('git', [...who, '-c', 'commit.gpgsign=false', ...args], {
    cwd,
    encoding: 'utf8',
  }).trim();
}

/** Commits the sound repo holding exactly these files, and pins the game to that commit. */
function publish(...names: string[]): void {
  rmSync(join(sounds, 'sfx'), {recursive: true, force: true});
  mkdirSync(join(sounds, 'sfx'));
  for (const name of names) writeFileSync(join(sounds, 'sfx', name), name);
  git(sounds, 'add', '-A');
  git(sounds, 'commit', '-q', '--allow-empty', '-m', 'sounds');
  writeFileSync(
    join(game, '.sounds-version'),
    git(sounds, 'rev-parse', 'HEAD')
  );
}

function add(url: string, ...args: string[]) {
  return spawnSync('bash', ['scripts/add-private-sounds.sh', ...args], {
    cwd: game,
    encoding: 'utf8',
    env: {...process.env, PKD_SOUNDS_URL: url},
  });
}

const added = () => readdirSync(join(game, 'godot/private_sounds')).sort();

describe('private sounds', () => {
  beforeEach(() => {
    dir = mkdtempSync(join(tmpdir(), 'pkd-sounds-'));
    game = join(dir, 'game');
    sounds = join(dir, 'sounds');
    mkdirSync(join(game, 'scripts'), {recursive: true});
    mkdirSync(join(game, 'godot'));
    mkdirSync(sounds);
    git(sounds, 'init', '-q');
    git(game, 'init', '-q');
    copyFileSync(
      'scripts/add-private-sounds.sh',
      join(game, 'scripts/add-private-sounds.sh')
    );
  });
  afterEach(() => {
    rmSync(dir, {recursive: true, force: true});
  });

  it('fetches the pinned commit and drops sounds that left the repo', () => {
    publish('sfx_a_fire_1.ogg', 'sfx_a_fire_2.ogg');
    expect(add(sounds).status).toBe(0);
    expect(added()).toEqual(['sfx_a_fire_1.ogg', 'sfx_a_fire_2.ogg']);
    publish('sfx_a_fire_2.ogg');
    expect(add(sounds).status).toBe(0);
    expect(added()).toEqual(['sfx_a_fire_2.ogg']);
  });

  it('stays on the pin when the sound repo has moved on', () => {
    publish('sfx_a_fire_1.ogg');
    writeFileSync(join(sounds, 'sfx', 'sfx_new_1.ogg'), 'new');
    git(sounds, 'add', '-A');
    git(sounds, 'commit', '-q', '-m', 'more');
    expect(add(sounds).status).toBe(0);
    expect(added()).toEqual(['sfx_a_fire_1.ogg']);
  });

  it('takes only what the pinned commit holds', () => {
    publish('sfx_a_fire_1.ogg');
    expect(add(sounds).status).toBe(0);
    writeFileSync(join(game, '.private-sounds/sfx/sfx_a_fire_1 2.ogg'), 'copy');
    expect(add(sounds).status).toBe(0);
    expect(added()).toEqual(['sfx_a_fire_1.ogg']);
  });

  it.each(['empty', 'without a HEAD'])(
    'never touches the game repo when the clone is %s',
    state => {
      publish('sfx_a_fire_1.ogg');
      writeFileSync(join(game, 'work.txt'), 'committed');
      git(game, 'add', 'work.txt');
      git(game, 'commit', '-q', '-m', 'game');
      const head = git(game, 'rev-parse', 'HEAD');
      writeFileSync(join(game, 'work.txt'), 'not committed');
      const clone = join(game, '.private-sounds');
      if (state === 'empty') {
        mkdirSync(join(clone, '.git'), {recursive: true});
      } else {
        expect(add(sounds).status).toBe(0);
        rmSync(join(clone, '.git/HEAD'));
      }
      expect(add(sounds).status).toBe(0);
      expect(added()).toEqual(['sfx_a_fire_1.ogg']);
      expect(git(game, 'rev-parse', 'HEAD')).toBe(head);
      expect(readFileSync(join(game, 'work.txt'), 'utf8')).toBe(
        'not committed'
      );
    }
  );

  it('finds the sound repo beside the origin of the game', () => {
    publish('sfx_a_fire_1.ogg');
    git(
      sounds,
      'clone',
      '-q',
      '--bare',
      '.',
      join(dir, 'kingdom-of-the-fold-audio.git')
    );
    git(game, 'remote', 'add', 'origin', join(dir, 'game.git'));
    expect(add('').status).toBe(0);
    expect(added()).toEqual(['sfx_a_fire_1.ogg']);
  });

  it('rejects a checkout at another commit than the pin', () => {
    publish('sfx_a_fire_1.ogg');
    writeFileSync(join(game, '.sounds-version'), '1'.repeat(40));
    expect(add('unused', sounds).status).toBe(1);
  });

  it('goes on without the sounds, and says so, when there is no access', () => {
    publish('sfx_a_fire_1.ogg');
    const run = add(join(dir, 'nowhere'));
    expect(run.status).toBe(0);
    expect(run.stderr).toContain('plays only the public ones');
    expect(existsSync(join(game, 'godot/private_sounds'))).toBe(false);
  });

  it('copies from a checkout, and fails when that has no sounds', () => {
    publish('sfx_a_fire_1.ogg');
    expect(add('unused', sounds).status).toBe(0);
    expect(added()).toEqual(['sfx_a_fire_1.ogg']);
    publish();
    expect(add('unused', sounds).status).toBe(1);
  });

  it('rejects a pin that is not a full commit id', () => {
    publish('sfx_a_fire_1.ogg');
    writeFileSync(join(game, '.sounds-version'), 'main');
    expect(add(sounds).status).toBe(1);
  });
});

describe('private sound check', () => {
  // stands in for a private sound, which no test may hold
  const SOUND = 'not really a sound';
  const HASH = createHash('sha256').update(SOUND).digest('hex');
  const list = (...lines: string[]) =>
    writeFileSync(
      join(dir, 'scripts/private-sounds.sha256'),
      [`# pin ${'1'.repeat(40)}`, ...lines, ''].join('\n')
    );
  const check = (repo: string) =>
    spawnSync('node', [resolve('scripts/check-private-sounds.mjs'), repo])
      .status;

  beforeEach(() => {
    dir = mkdtempSync(join(tmpdir(), 'pkd-sounds-'));
    git(dir, 'init', '-q');
    writeFileSync(join(dir, '.sounds-version'), '1'.repeat(40));
    mkdirSync(join(dir, 'scripts'));
    list(HASH);
  });
  afterEach(() => {
    rmSync(dir, {recursive: true, force: true});
  });

  it('passes this repo', () => {
    expect(check('.')).toBe(0);
  });

  it.each([
    'godot/private_sounds/anything.ogg',
    'godot/private_sounds 2/anything.ogg',
    '.private-sounds/README.md',
    'docs/sfx_thimble_mortar_fire_1 2.ogg',
    'godot/assets/audio/sfx/sfx_thimble_mortar_fire_1.ogg',
    'docs/sfx_thimble_mortar_fire_1.wav',
  ])('rejects %s', path => {
    mkdirSync(join(dir, path, '..'), {recursive: true});
    writeFileSync(join(dir, path), 'sound');
    expect(check(dir)).toBe(0);
    git(dir, 'add', '-A');
    expect(check(dir)).toBe(1);
  });

  it('rejects a bad pin', () => {
    writeFileSync(join(dir, '.sounds-version'), 'main');
    expect(check(dir)).toBe(1);
    rmSync(join(dir, '.sounds-version'));
    expect(check(dir)).toBe(1);
  });

  it.each([
    ['content', SOUND],
    [
      'Git LFS pointer',
      `version https://git-lfs.github.com/spec/v1\noid sha256:${HASH}\nsize 9\n`,
    ],
  ])('rejects a renamed private sound, by its %s', (_kind, content) => {
    writeFileSync(join(dir, 'clip.bin'), content);
    git(dir, 'add', 'clip.bin');
    // what is staged counts, whatever the working copy says by now
    writeFileSync(join(dir, 'clip.bin'), 'something else');
    expect(check(dir)).toBe(1);
  });

  it('finds a private sound of any size', () => {
    const music = 'x'.repeat(5_000_000);
    list(createHash('sha256').update(music).digest('hex'));
    writeFileSync(join(dir, 'tune.bin'), music);
    git(dir, 'add', 'tune.bin');
    expect(check(dir)).toBe(1);
  });

  it('rejects a list made from another commit than the pin', () => {
    writeFileSync(join(dir, '.sounds-version'), '2'.repeat(40));
    expect(check(dir)).toBe(1);
  });

  it.each(['', 'abc', `${HASH}  sfx_a_fire_1.ogg`])(
    'rejects the list line %j',
    line => {
      list(line);
      expect(check(dir)).toBe(1);
    }
  );

  it('has a list of hashes only, made from the pin', () => {
    const [header, ...lines] = readFileSync(
      'scripts/private-sounds.sha256',
      'utf8'
    )
      .trimEnd()
      .split('\n');
    const pin = readFileSync('.sounds-version', 'utf8').trim();
    expect(header).toBe(`# pin ${pin}`);
    expect(lines.length).toBeGreaterThanOrEqual(27);
    for (const line of lines) expect(line).toMatch(/^[0-9a-f]{64}$/);
  });

  it('rebuilds the list from the pinned commit and keeps the old hashes', () => {
    const clone = join(dir, '.private-sounds');
    mkdirSync(join(clone, 'sfx'), {recursive: true});
    git(clone, 'init', '-q');
    writeFileSync(join(clone, 'sfx/sfx_a_fire_1.ogg'), 'new sound');
    git(clone, 'add', '-A');
    git(clone, 'commit', '-q', '-m', 'sounds');
    const pin = git(clone, 'rev-parse', 'HEAD');
    writeFileSync(join(dir, '.sounds-version'), pin);
    expect(check(dir)).toBe(1);
    const run = spawnSync('node', ['scripts/list-private-sounds.mjs', dir]);
    expect(run.status).toBe(0);
    const added = createHash('sha256').update('new sound').digest('hex');
    expect(
      readFileSync(join(dir, 'scripts/private-sounds.sha256'), 'utf8')
    ).toBe([`# pin ${pin}`, ...[added, HASH].sort(), ''].join('\n'));
    expect(check(dir)).toBe(0);
  });

  it('accepts a public sound', () => {
    writeFileSync(join(dir, 'sfx_paper_tear_short.ogg'), 'sound');
    git(dir, 'add', '-A');
    expect(check(dir)).toBe(0);
  });
});
