---
type: lesson
date: 2026-12-26
area: ci
links: [#751]
promote: none
promoted-to:
---
# Share built maps in a test script, and refresh the test times when shards drift apart

## What happened
CI's game tests grew to 12 minutes at the median and 21 at the 95th percentile (20 to 26 December).

## Evidence
`test_valley_layout.gd` took 1,000 s in one run (51462866689) and bounded its shard. 106 of 263 scripts had no entry in `scripts/gut-times.json`, so each weighed 20 s when the shards were dealt.

## What we learnt
One layout valley takes about a second to build on CI, and tests of one script built the same seeds several times. Shards cannot finish before their longest script.

## Rule next time
In a test that only reads a layout valley, take it from `ValleyCache`; split a script over about 200 s; after adding slow tests run `scripts/run-gut-parallel.sh --write-times`.
