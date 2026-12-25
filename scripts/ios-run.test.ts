import {spawnSync} from 'node:child_process';
import {
  chmodSync,
  copyFileSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {afterAll, describe, expect, it} from 'vitest';

const dir = mkdtempSync(join(tmpdir(), 'ios-run-'));
afterAll(() => rmSync(dir, {recursive: true, force: true}));

// The script runs from a copy, because it works in the folder above its own.
const log = join(dir, 'calls.log');
for (const path of ['bin', 'scripts', 'godot', 'derived']) {
  mkdirSync(join(dir, path));
}
copyFileSync('scripts/ios-run.sh', join(dir, 'scripts/ios-run.sh'));
// It adds the private sounds first; they have tests of their own.
writeFileSync(
  join(dir, 'scripts/add-private-sounds.sh'),
  '#!/usr/bin/env bash\n'
);
chmodSync(join(dir, 'scripts/add-private-sounds.sh'), 0o755);
writeFileSync(join(dir, '.godot-version'), '4.7.2\n');
writeFileSync(
  join(dir, 'godot/export_presets.cfg'),
  'application/app_store_team_id=""\n'
);
for (const config of ['Debug', 'Release']) {
  mkdirSync(join(dir, `derived/Build/Products/${config}-iphoneos/Game.app`), {
    recursive: true,
  });
}
// Stand-ins for the Mac's tools: each writes its arguments to the log.
const stubs = {
  uname: 'echo Darwin',
  xcrun: `echo "xcrun $*" >> "${log}"`,
  xcodebuild: `echo "xcodebuild $*" >> "${log}"`,
  godot: `echo "godot $*" >> "${log}"; mkdir -p build/ios/PapercraftKD.xcodeproj`,
};
for (const [name, body] of Object.entries(stubs)) {
  writeFileSync(join(dir, 'bin', name), `#!/usr/bin/env bash\n${body}\n`);
  chmodSync(join(dir, 'bin', name), 0o755);
}

function run(args: string[], release = ''): string[] {
  writeFileSync(log, '');
  const result = spawnSync('bash', [join(dir, 'scripts/ios-run.sh'), ...args], {
    encoding: 'utf8',
    env: {
      ...process.env,
      PATH: `${join(dir, 'bin')}:${process.env['PATH']}`,
      GODOT: 'godot',
      PKD_DEVICE: 'UDID',
      PKD_TEAM_ID: 'ABCDE12345',
      PKD_DERIVED: join(dir, 'derived'),
      PKD_RELEASE: release,
    },
  });
  expect(result.status, result.stderr).toBe(0);
  return readFileSync(log, 'utf8').trim().split('\n');
}

const LAUNCH =
  'xcrun devicectl device process launch --terminate-existing --device UDID com.juanpalopez.papercraftkd';

describe('ios-run', () => {
  it('launches a debug build with no arguments for the game', () => {
    const calls = run([]);
    expect(calls.at(-1)).toBe(LAUNCH);
    expect(calls.join('\n')).toContain('--export-debug iOS');
    expect(calls.join('\n')).toContain('-configuration Debug');
  });

  it('passes its arguments to the game after ++, in a release build', () => {
    const calls = run(['--stress=80', '--fps'], '1');
    expect(calls.at(-1)).toBe(`${LAUNCH} ++ --stress=80 --fps`);
    expect(calls.join('\n')).toContain('--export-release iOS');
    expect(calls.join('\n')).toContain('-configuration Release');
    expect(calls.join('\n')).toContain('Release-iphoneos/Game.app');
  });
});
