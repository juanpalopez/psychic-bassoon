#!/usr/bin/env python3
"""Reads the output of scripts/balance_sweep.py and prints the wins of each strategy.

usage: python3 scripts/balance_wins.py <sweep output file>

A run is won when it cleared all `WIN_WAVE` waves and lost when it appears in `died_on`; any
other run was cut off by the bot's tick limit and is reported apart as unfinished.
Each config block in the file (a line starting with `{`) is printed with its five strategies.
"""
import re
import sys

# the sweep plays 20 waves (`--waves=20`), the run's `WIN_WAVE`
WIN_WAVE = 20


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    row = re.compile(
        r"\s+(\w+)\s+cleared \[(.*?)\] died_on \[(.*?)\] heart ([0-9.]+) buttons_left (\d+)"
    )
    for line in open(sys.argv[1]):
        if line.startswith("{"):
            print("CONFIG", line[:100].strip())
        match = row.match(line)
        if match:
            cleared = [int(x) for x in match.group(2).split(",") if x.strip()]
            lost = len([x for x in match.group(3).split(",") if x.strip()])
            wins = sum(waves >= WIN_WAVE for waves in cleared)
            print(
                "  %-12s wins %2d/%d  lost %2d  unfinished %2d  heart %s left %s"
                % (
                    match.group(1),
                    wins,
                    len(cleared),
                    lost,
                    len(cleared) - wins - lost,
                    match.group(4),
                    match.group(5),
                )
            )


if __name__ == "__main__":
    main()
