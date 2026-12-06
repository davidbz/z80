# Inventory

Taken from `6d5e9fb` (main) before the edits. There is no `AGENTS.md`, no `CLAUDE.md`, no `.cursor/rules`, and no `.cursor/skills`. The unstructured text is `README.md` (2657 bytes) and the doc comments in `src/*.zig`.

| File | Bytes | Doc-comment bytes |
|---|---|---|
| README.md | 2657 | 0 |
| src/core.zig | 40922 | 5738 |
| src/cpu.zig | 4445 | 1879 |
| src/decode.zig | 3100 | 1364 |
| src/flags.zig | 12201 | 3210 |
| src/harness.zig | 14469 | 2110 |
| src/root.zig | 740 | 363 |

Doc-comment bytes count `//`, `///`, and `//!` lines. The ablation size later counts only `//!` and `///`, plus `README.md`.

## Claims

Restates code or types, deleted on every arm once a check existed.

- README layout table. The files are the source.
- README "nothing allocates" and "copy Cpu". `Cpu` is walked at compile time and rejected if it grows a pointer.
- README case count. `zig build sst` is the gate. The count rots.
- Bus method signatures in `core.zig`. `requireBus` fails the build when a method is missing or has the wrong type.
- Flag bit order. `F bit 0 is C and bit 7 is S`.
- `bumpR` keeps bit 7. Existing unit test, plus `LD R,A`.
- `ei_delay` delays INT by one instruction. Existing unit test.
- `step` runs one instruction. Unit tests.
- Stale pointer at `test/z80_sst_test.zig`. The runner is `src/harness.zig`.
- Per-function flag essays that repeated `add`, `cp`, `add16`, `scf`, `daa`, and the rotate helpers.
- Decode enum one-liners that only named the enum.

Mechanically enforceable, now a test or a compile error, then the prose went away.

- `reset` clears PC, I, R, IFF, IM, WZ, Q, halt, and the EI delay, and keeps the register file.
- NMI vectors to `0x0066` in 11 T-states, beats INT, clears IFF1, and leaves IFF2. A second call with `nmi` still set accepts NMI again.
- IM0 and IM1 both vector to `0x0038` in 13 T-states and ignore `Interrupt.data`.
- IM2 reads the vector from `I` and `data` in 19 T-states.
- INT does nothing when IFF1 is clear. NMI is accepted during the EI delay.
- The last DD or FD prefix wins. `DD EB` exchanges DE and HL.
- DDCB rotate copies the result into the named register. `BIT n,(IX+d)` takes X and Y from the address high byte.
- `OUT (C)` with register index 6 writes 0. `IN (C)` with index 6 writes no register.
- An undefined ED opcode is an 8 T-state NOP. `SLL` shifts in a 1. `INC A` leaves carry. `RLCA` leaves S, Z, and P/V.
- The old interrupt totals were 17, 19, and 25 because `push16` had already billed 6. The tests failed, then the billing was fixed.

Irreducible on the larger arms, and the text the replicates actually differ on.

- Bus methods are prefixed `z80` so they do not collide with another CPU on the same struct.
- `reset` is the RESET pin, not power-on.
- IM0 has no bus-supplied opcode.
- Q is the flag bus. After a flag write it matches F, including when F is 0. It is not a dirty bit.
- Young's `xxyyyzzz` fields are why undocumented opcodes share the documented tables.
- The suite's `p` field is an NMOS interrupt race this core does not model.
- Sibling-project sentences and the note that `zig build sst` ignores `-Doptimize`. Arm A only.
