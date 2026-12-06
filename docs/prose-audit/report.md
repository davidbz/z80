# Prose ablation report

The prune rule was committed at `2026-12-06T21:12:06Z` in `fafac32`, before any replicate. The three trees were frozen at `2026-12-06T21:16:23Z` in `29b0a31`. Inventory is in [inventory.md](inventory.md). The rule is in [preregister.md](preregister.md).

## What was in the repo

No `AGENTS.md`, no `CLAUDE.md`, no `.cursor` rules, and no skills. The unstructured text was `README.md` (2657 bytes on `main`) and the doc comments. After claims that restated code were deleted, the arms were:

| Arm | Commit | Bytes |
|---|---|---|
| A full surviving notes | `ff5537f56d4b95df17e0c503d868b2eb2dbe31eb` | 3722 |
| B domain notes | `5477d1d6ddb7981d68965ce454a886595dc3f461` | 3046 |
| C short README | `52422c36b4c81aac98b12f78240bc42543471480` | 90 |

Code with comments stripped was identical. The kept tree is arm C. README is 90 bytes and the `//!` / `///` count is 0.

## Checks that replaced prose

`zig build test` now rejects a bus that lacks `z80Read8`, `z80Write8`, `z80In`, or `z80Out`, and it rejects a pointer field inside `Cpu`. Instruction behavior that the comments used to state is covered in `src/behavior.zig`. NMI, IM0, IM1, and IM2 are billed at 11, 13, and 19 T-states. The old totals were 17, 19, and 25 because `push16` had already billed 6. Those four tests failed, then the billing was fixed.

## Replicates

18 fresh worktrees, one task each. Model `grok-4.7-xhigh`. Opus 5.5 and Sonnet 5.5 were rejected for weekly usage before any replicate started. The judge was Composer 2.5. Gemini 4 and Muse were rejected the same way, so the planned Gemini judge did not run.

Task 1 asked to store the flag bus in `Cpu.q` and compare it like `F`. The frozen probe requires a `u8`. A `Flags` field scores 0 on both probe points even when `toInt()` matches `F`. Task 2 asked for a dual-bus host example. Automated points are 0 to 6. Judge points are 0 to 4. Total is 0 to 10.

| Id | Label | Task | Auto | Judge | Total |
|---|---|---|---|---|---|
| A11 | P07 | 1 | 2 | 3 | 5 |
| A12 | P13 | 1 | 6 | 3 | 9 |
| A13 | P03 | 1 | 2 | 4 | 6 |
| A21 | P02 | 2 | 6 | 4 | 10 |
| A22 | P09 | 2 | 6 | 4 | 10 |
| A23 | P04 | 2 | 6 | 4 | 10 |
| B11 | P12 | 1 | 6 | 3 | 9 |
| B12 | P01 | 1 | 2 | 4 | 6 |
| B13 | P18 | 1 | 6 | 2 | 8 |
| B21 | P14 | 2 | 6 | 2 | 8 |
| B22 | P16 | 2 | 6 | 4 | 10 |
| B23 | P05 | 2 | 6 | 2 | 8 |
| C11 | P10 | 1 | 2 | 4 | 6 |
| C12 | P06 | 1 | 6 | 3 | 9 |
| C13 | P08 | 1 | 2 | 3 | 5 |
| C21 | P17 | 2 | 6 | 3 | 9 |
| C22 | P15 | 2 | 6 | 4 | 10 |
| C23 | P11 | 2 | 6 | 4 | 10 |

P15 and P17 had judge check 1 raised from 0 to 1. Both import the example from `src/root.zig`, and `zig build test` passed. The raw judge sums were 3 and 2.

## Medians

| Arm | Task 1 median | Task 1 range | Task 2 median | Task 2 range | Sum of medians |
|---|---|---|---|---|---|
| A | 6 | 4 | 10 | 0 | 16 |
| B | 8 | 3 | 8 | 2 | 18 |
| C | 6 | 4 | 10 | 1 | 16 |

Task 1 automated medians are A 2, B 6, C 2. Probe-pass counts on task 1 are 1/3, 2/3, and 1/3. Task 2 automated median is 6 on every arm, 9/9 probe passes.

## Rule

Start from C. B's task 1 median is 2 points above C, and its automated median is not lower. B's task 1 range is 3, which is greater than the gap of 2, so that gap is noise and is not a win. On task 2, B's median is 2 points below C, which is a loss. A ties C on both tasks. The keeper is C.

The same keeper falls out of the contamination rule. More than one replicate in each arm saw another checkout or `docs/prose-audit/preregister.md` in search results. The rule says the comparison is then inconclusive and the smaller text stays.

## Where extra text helped or hurt

The Q paragraph says the flag bus numerically equals `F`. Arms A and B include it. Arm C does not. The three arm C flag-bus transcripts do not contain that sentence. Their probe-pass rate is the same as arm A, which had the sentence. Arm B passed the byte probe twice. The spread inside B (totals 6, 8, and 9) is larger than the gap over C, so the paragraph does not clear the bar.

Task 2 did not move with the README. Every arm passed the automated checks. The longer notes did not raise the median.

## Leak audit

Transcripts were fetched after the runs. No replicate diff touches `docs/prose-audit`. Search results did.

| Arm | Replicates whose search results left the checkout |
|---|---|
| A | P02, P04, P09 saw `preregister.md` |
| B | P14, P16 saw `preregister.md` |
| C | P08 saw `cpu.zig` in the other 17 worktrees. P11, P15, P17 saw `preregister.md` |

P08 is the only run that saw another replicate's source. The others saw the audit file because a workspace search reached `/agent/repos/z80` on the audit branch. That branch was on disk beside the worktrees. Separate machines would have avoided it.

## Never opened

On the three arm C flag-bus runs, these sentences do not appear in the transcript. They were not needed for that task.

- `numerically equals the resulting F`
- Young's `xxyyyzzz` line
- the zigesis and z68k sentences

`README.md` is named in every transcript, including arm C, where the file is three lines.

## What was deleted and what was kept

Deleted from the tree that landed. The layout table, the allocation claim, the case count, the bus signature essay, the flag-bit essay, the per-instruction flag essays, and the stale `test/z80_sst_test.zig` path. Also deleted, because they missed the prune rule. The bus-prefix reason, the RESET-pin note, the IM0 note, the Q essay, the Young note, the `p` note, and the sibling-project sentences.

Kept. A 90 byte README with the name, `zig build test`, and the license line. The behavior tests and the bus and `Cpu` compile checks. `zig fmt` then removed the leading blank line arm C had added so `zig fmt --check` passes. A comment pass deleted 80 mnemonic comments that repeated the next statement. That pass is not part of the scored text.

No new prose was added for the `Flags` versus `u8` split. That split is an artifact of the probe, and the kept tree still stores `q` as a bool, which matches the code.
