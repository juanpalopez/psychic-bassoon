import {spawnSync} from 'node:child_process';
import {
  chmodSync,
  copyFileSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {afterAll, beforeEach, describe, expect, it} from 'vitest';

const dir = mkdtempSync(join(tmpdir(), 'ios-testflight-'));
afterAll(() => rmSync(dir, {recursive: true, force: true}));

const log = join(dir, 'calls.log');
const out = join(dir, 'out');
const preset = join(dir, 'godot/export_presets.cfg');
const PRESET = 'application/app_store_team_id=""\n';

for (const path of ['bin', 'scripts', 'godot']) mkdirSync(join(dir, path));
copyFileSync(
  'scripts/ios-testflight.sh',
  join(dir, 'scripts/ios-testflight.sh')
);
writeFileSync(join(dir, '.godot-version'), '4.7.2\n');
writeFileSync(
  join(dir, '.release-please-manifest.json'),
  '{\n  ".": "0.1.0-alpha.12"\n}\n'
);

function stub(path: string, body: string) {
  writeFileSync(join(dir, path), `#!/usr/bin/env bash\n${body}\n`);
  chmodSync(join(dir, path), 0o755);
}
// Stand-ins for the Mac's tools: each writes its arguments to the log.
stub(
  'scripts/add-private-sounds.sh',
  'rm -rf godot/private_sounds; [ -n "$NO_SOUNDS" ] && exit; mkdir -p godot/private_sounds; touch godot/private_sounds/a.ogg'
);
stub('bin/uname', 'echo Darwin');
stub('bin/git', 'echo abc1234');
stub(
  'bin/godot',
  `echo "godot $*" >> "${log}"; cat godot/export_presets.cfg >> "${log}"; [ -z "$GODOT_FAILS" ] || exit 1; mkdir -p build/ios/PapercraftKD.xcodeproj`
);
stub(
  'bin/xcodebuild',
  `if [ "$1" = "-version" ]; then [ -n "$XCODE" ] || exit 1; echo "Xcode $XCODE"; exit; fi
echo "xcodebuild $*" >> "${log}"
if [ "$1" = "-exportArchive" ]; then mkdir -p "$5"; touch "$5/game.ipa"; cat "$7" >> "${log}"; fi`
);
stub('bin/unzip', 'mkdir -p "$4/Payload/Game.app"');
stub('bin/codesign', `echo "codesign $*" >> "${log}"; exit "$BAD_SIGNATURE"`);

function run(env: Record<string, string> = {}) {
  const result = spawnSync('bash', [join(dir, 'scripts/ios-testflight.sh')], {
    encoding: 'utf8',
    env: {
      ...process.env,
      PATH: `${join(dir, 'bin')}:${process.env['PATH']}`,
      HOME: dir,
      GODOT: 'godot',
      PKD_TEAM_ID: 'ABCDE12345',
      PKD_ARCHIVES: out,
      PKD_BUILD: '7',
      XCODE: '26.2',
      BAD_SIGNATURE: '0',
      GODOT_FAILS: '',
      NO_SOUNDS: '',
      PKD_PUBLIC_SOUNDS: '',
      ...env,
    },
  });
  return {
    status: result.status,
    stderr: result.stderr,
    calls: existsSync(log) ? readFileSync(log, 'utf8') : '',
  };
}

const UPLOAD = '<key>destination</key><string>upload</string>';

describe('ios-testflight', () => {
  beforeEach(() => {
    rmSync(log, {force: true});
    writeFileSync(preset, PRESET);
  });

  it('archives the release build, checks it, then uploads it', () => {
    const {status, stderr, calls} = run();
    expect(status, stderr).toBe(0);
    expect(calls).toContain('--export-release iOS');
    expect(calls).toContain(
      'PRODUCT_BUNDLE_IDENTIFIER=com.juanpalopez.kingdomofthefold'
    );
    expect(calls).toContain(
      'MARKETING_VERSION=0.1.0 CURRENT_PROJECT_VERSION=7'
    );
    expect(calls).toContain('<string>app-store-connect</string>');
    expect(calls.indexOf(UPLOAD)).toBeGreaterThan(
      calls.indexOf('codesign --verify')
    );
  });

  it('writes the team id for the export only', () => {
    const {calls} = run();
    expect(calls).toContain('application/app_store_team_id="ABCDE12345"');
    expect(readFileSync(preset, 'utf8')).toBe(PRESET);
  });

  it('uploads nothing when it only checks, or when the signature is bad', () => {
    const check = run({PKD_CHECK_ONLY: '1'});
    expect(check.status, check.stderr).toBe(0);
    expect(check.calls).not.toContain(UPLOAD);
    const bad = run({BAD_SIGNATURE: '3'});
    expect(bad.status).toBe(1);
    expect(bad.stderr).toContain('the signature is not valid');
    expect(bad.calls).not.toContain(UPLOAD);
  });

  it('puts the preset back and keeps other files when the build fails', () => {
    mkdirSync(out, {recursive: true});
    writeFileSync(join(out, 'mine.txt'), 'keep');
    const {status, stderr} = run({GODOT_FAILS: '1'});
    expect(status).toBe(1);
    expect(stderr).toContain('the Godot import failed');
    expect(readFileSync(preset, 'utf8')).toBe(PRESET);
    expect(existsSync(join(out, 'mine.txt'))).toBe(true);
  });

  it('needs the private sounds unless told otherwise', () => {
    expect(run({NO_SOUNDS: '1'}).stderr).toContain(
      'private sounds are missing'
    );
    expect(run({NO_SOUNDS: '1', PKD_PUBLIC_SOUNDS: '1'}).status).toBe(0);
  });

  it('stops before the build without a team id or with an old Xcode', () => {
    expect(run({PKD_TEAM_ID: ''}).stderr).toContain('no team id');
    expect(run({XCODE: '16.4'}).stderr).toContain('too old');
    expect(run({XCODE: ''}).stderr).toContain('xcodebuild not found');
    expect(existsSync(log)).toBe(false);
  });
});
