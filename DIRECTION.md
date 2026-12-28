# Dot Matrix Deck development plan

Build a compatibility table from repeatable hardware tests and make the first divergence debuggable.

**Design reference** · [Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite)

These are proposed milestones. Each stage includes a check that demonstrates the result.

## Next · Compatibility runner

Run selected permitted test ROMs headlessly and record hardware target, suite revision and result.

**Acceptance check** · Distinguish pass, fail, timeout and unavailable. Run CI with redistributable fixtures only.

## Then · First divergence

Break on a register or memory mismatch and export the preceding instruction window.

**Acceptance check** · Replay a timer fixture and check the same cycle, program counter and register diff on two runs.

[Back to the README](README.md)
