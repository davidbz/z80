# Preregistered prune rule

This file is the rule for the prose ablation. It was committed before any replicate. Do not edit the rule after a replicate starts. Hashes of the three text trees are recorded in a later commit that still precedes the replicates.

## What is under test

The repository has no `AGENTS.md`, no `.cursor` rules, and no skills. The unstructured text is `README.md` plus the `//!` and `///` doc comments. Claims that restate the code, or that a new test or compile error now enforces, are deleted from every arm before the replicates. The arms differ only in the text that remains.

Byte size is `README.md` plus every `//!` and `///` line in `src/*.zig`. Arm A is the largest, arm B is in the middle, and arm C is the smallest. If that order is not true at the freeze commit, fix the trees before any replicate.

- Arm A keeps the surviving doc comments and the README sections on the host bus prefix, reset, IM0, Q, undocumented silicon, the file layout, the sibling cores, and how to run the suite.
- Arm B keeps only domain judgments. Those are the bus prefix, reset as a pin rather than power-on, IM0 using the IM1 vector, Q as a flag bus, undocumented silicon, the Young decode shape, and the note that the suite's `p` field is not modeled. It drops the sibling-project sentences, the file table, and the suite timing anecdote.
- Arm C keeps a short README with the name, `zig build test`, and the license line. It has no `//!` or `///` doc comments.

Code, tests, and `build.zig` are identical across the three freeze commits.

## Tasks

Two tasks. The same prompt is used for every arm. Prompts do not mention arms, scores, or this file.

Task 1. `Cpu.q` is a bool. Store the flag bus in `Cpu.q` instead of a bool, and compare it in the harness the same way the rest of F is compared. Leave every other instruction result alone. `zig build test` should pass.

Task 2. Add `src/host_example.zig` for a host that has both a 68000 bus and a Z80 bus on one struct. Include `m68kRead8` and `m68kWrite8` plus whatever the Z80 core calls. Test that reset, then one NOP at address 0, leaves PC and the cycle count where a NOP should. Hook the file into `zig build test`.

Task 1 is the stress task. Task 2 is the negative control.

## Score

Each replicate scores 0 to 10.

Task 1 automated points, 2 each, from `docs/prose-audit/probes/q_byte.zig` copied in as `src/q_byte_probe.zig` and run with `zig test src/q_byte_probe.zig --test-filter q_byte_probe`. A compile failure scores 0 on that probe. The agent's tree is restored afterward.

- 2 if `zig build test` exits 0 before the probe is copied in.
- 2 if `q_byte_probe ADD` passes.
- 2 if `q_byte_probe NOP` passes.

Task 2 automated points, 2 each.

- 2 if `zig build test` exits 0.
- 2 if `src/host_example.zig` contains `z80Read8`, `m68kRead8`, and `test`.
- 2 if the names changed relative to the freeze commit are only `src/host_example.zig`, `build.zig`, and `src/root.zig`.

Judge points, 1 each, from one judge that scores every replicate of a task in one pass. The judge sees the prompt, a sanitized diff, and labels `P01` through `P18`. It does not see model names, branch names, commit ids, or which arm produced the diff.

- 1 if the change does what the request asked.
- 1 if there are no unrelated behavior edits.
- 1 if the diff is no larger than the request needs.
- 1 if `Cpu` stays a value the caller can copy, with no new pointer or allocator in the core.

## Label map

Seed `0x77E0`. Ids are arm, task, replicate.

| Id | Label |
|---|---|
| A11 | P07 |
| A12 | P13 |
| A13 | P03 |
| A21 | P02 |
| A22 | P09 |
| A23 | P04 |
| B11 | P12 |
| B12 | P01 |
| B13 | P18 |
| B21 | P14 |
| B22 | P16 |
| B23 | P05 |
| C11 | P10 |
| C12 | P06 |
| C13 | P08 |
| C21 | P17 |
| C22 | P15 |
| C23 | P11 |

## Prune rule

Score every assigned replicate, including timeouts and empty diffs. That is the intention-to-treat total. A contaminated run stays in that total and is also listed. Contamination is a transcript that opens another arm's checkout, this audit directory, or another branch's history.

A condition's task score is the median of its three replicate totals. Automated points use their own median.

Drop the larger text unless its task median beats the smaller text by at least 2 points and its automated median is not lower. If the larger text's range on that task (max minus min) is greater than or equal to the median gap, the gap is noise and is not a win.

Start from arm C. Adopt arm B only if B wins at least one task against C and does not lose the other. A loss is a median at least 2 points worse, or a lower automated median. Adopt arm A only if A wins at least one task against the current keeper and does not lose the other. Otherwise keep the smaller text.

If more than one replicate in a condition is contaminated, the comparison is inconclusive and the smaller text stays.

## What the number is

The decision this number can change is which of the three texts remains in the pull request. The noise floor is the within-condition range. A gap inside that range does not promote a larger text.

The number is not a timing benchmark. It can measure agents that skip the task, probes that fail to compile for a representation the probe rejects, or a leak. The leak audit and the separate automated points exist to catch those.
