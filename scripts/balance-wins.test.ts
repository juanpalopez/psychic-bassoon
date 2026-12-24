import {execFileSync} from 'node:child_process';
import {mkdtempSync, rmSync, writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join, resolve} from 'node:path';
import {afterAll, describe, expect, it} from 'vitest';

const SCRIPT = resolve('scripts/balance_wins.py');
const dir = mkdtempSync(join(tmpdir(), 'balance-wins-'));

afterAll(() => rmSync(dir, {recursive: true, force: true}));

function report(row: string): string {
  const file = join(dir, 'sweep.txt');
  writeFileSync(file, `{"waves:X": 1}\n${row}\n`);
  return execFileSync('python3', ['-I', SCRIPT, file], {encoding: 'utf8'});
}

describe('balance_wins: what a run counts as', () => {
  it('reports a run the tick limit cut off as unfinished, not as a win', () => {
    // 4 seeds: two won, one died on wave 12, one still on wave 14 at the limit
    const out = report(
      '  mix          cleared [11, 14, 20, 20] died_on [12] heart 9.5 buttons_left 40'
    );
    expect(out).toContain('mix          wins  2/4  lost  1  unfinished  1');
  });

  it('counts no unfinished run when every run was won or lost', () => {
    const out = report(
      '  guardMix     cleared [9, 20] died_on [10] heart 1.0 buttons_left 0'
    );
    expect(out).toContain('guardMix     wins  1/2  lost  1  unfinished  0');
  });
});
