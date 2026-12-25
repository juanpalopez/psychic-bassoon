import {execFileSync, spawnSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readdirSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {afterEach, beforeEach, describe, expect, it} from 'vitest';

const NAME = 'sfx_scrap_goblin_death_1.ogg';
const SOUND = 'not really a sound';
const HASH = createHash('sha256').update(SOUND).digest('hex');

let root = '';
let commit = '';

// A local stand-in for the private repository: no network, no credential.
beforeEach(() => {
  root = mkdtempSync(join(tmpdir(), 'fetch-audio-'));
  const remote = join(root, 'remote');
  mkdirSync(join(remote, 'sfx'), {recursive: true});
  writeFileSync(join(remote, 'sfx', NAME), SOUND);
  const git = (...args: string[]) =>
    execFileSync('git', ['-C', remote, ...args], {encoding: 'utf8'});
  git('init', '-q');
  git('add', '.');
  git('-c', 'user.name=t', '-c', 'user.email=t@t', 'commit', '-qm', 'sounds');
  commit = git('rev-parse', 'HEAD').trim();
  writeFileSync(join(root, 'list.sha256'), `${HASH}  ${NAME}\n`);
});

afterEach(() => rmSync(root, {recursive: true, force: true}));

function fetch(env: Record<string, string> = {}) {
  return spawnSync('bash', ['scripts/fetch-private-audio.sh'], {
    encoding: 'utf8',
    env: {
      PATH: process.env.PATH ?? '',
      HOME: root,
      PKD_AUDIO_REMOTE: join(root, 'remote'),
      PKD_AUDIO_COMMIT: commit,
      PKD_AUDIO_LIST: join(root, 'list.sha256'),
      PKD_AUDIO_DEST: join(root, 'dest'),
      ...env,
    },
  });
}

const fetched = () =>
  existsSync(join(root, 'dest')) ? readdirSync(join(root, 'dest')) : [];

describe('private sound fetch', () => {
  it('copies the listed files of the pinned commit', () => {
    expect(fetch().status).toBe(0);
    expect(fetched()).toEqual([NAME]);
    expect(fetch().stdout).toContain('already there');
  });

  it('passes with a notice and nothing fetched without access', () => {
    const result = fetch({CI: 'true', PKD_AUDIO_REMOTE: ''});
    expect(result.status).toBe(0);
    expect(result.stdout).toContain('plays the public sounds');
    expect(fetched()).toEqual([]);
  });

  it('fails on a file that does not match the list', () => {
    writeFileSync(join(root, 'list.sha256'), `${'0'.repeat(64)}  ${NAME}\n`);
    expect(fetch().status).not.toBe(0);
    expect(fetched()).toEqual([]);
  });

  it('removes sounds that no longer match, also without access', () => {
    fetch();
    writeFileSync(join(root, 'dest', NAME), 'from another commit');
    expect(fetch({CI: 'true', PKD_AUDIO_REMOTE: ''}).status).toBe(0);
    expect(fetched()).toEqual([]);
  });

  it('fails when it has a key and cannot fetch, without printing the key', () => {
    const result = fetch({
      PKD_AUDIO_DEPLOY_KEY: 'SECRET-KEY-TEXT',
      PKD_AUDIO_REMOTE: join(root, 'nowhere'),
    });
    expect(result.status).not.toBe(0);
    expect(result.stdout + result.stderr).not.toContain('SECRET-KEY-TEXT');
  });
});
