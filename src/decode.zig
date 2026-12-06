const cpu = @import("cpu.zig");
const Flags = cpu.Flags;

pub const Fields = struct {
    x: u2,
    y: u3,
    z: u3,
    p: u2,
    q: u1,
};

pub fn decompose(op: u8) Fields {
    const y: u3 = @truncate(op >> 3);
    return .{
        .x = @truncate(op >> 6),
        .y = y,
        .z = @truncate(op),
        .p = @truncate(y >> 1),
        .q = @truncate(y),
    };
}

pub const Reg8 = enum(u3) { b, c, d, e, h, l, hl_ind, a };

pub const Reg16 = enum(u2) { bc, de, hl, sp };

pub const Reg16Alt = enum(u2) { bc, de, hl, af };

pub const Cond = enum(u3) { nz, z, nc, c, po, pe, p, m };

pub fn testCond(cc: Cond, f: Flags) bool {
    return switch (cc) {
        .nz => !f.z,
        .z => f.z,
        .nc => !f.c,
        .c => f.c,
        .po => !f.pv,
        .pe => f.pv,
        .p => !f.s,
        .m => f.s,
    };
}

pub const AluOp = enum(u3) { add, adc, sub, sbc, and_, xor, or_, cp };

pub const RotOp = enum(u3) { rlc, rrc, rl, rr, sla, sra, sll, srl };

const testing = @import("std").testing;

test "decompose splits an opcode into x/y/z and y into p/q" {
    // LD (nn),HL = 0x22 = 00 100 010: x=0 y=4(p=2,q=0) z=2.
    const f = decompose(0x22);
    try testing.expectEqual(@as(u2, 0), f.x);
    try testing.expectEqual(@as(u3, 4), f.y);
    try testing.expectEqual(@as(u3, 2), f.z);
    try testing.expectEqual(@as(u2, 2), f.p);
    try testing.expectEqual(@as(u1, 0), f.q);
}

test "condition table matches the flag it names" {
    const set = Flags{ .z = true, .c = true, .s = true, .pv = true };
    try testing.expect(testCond(.z, set));
    try testing.expect(!testCond(.nz, set));
    try testing.expect(testCond(.c, set));
    try testing.expect(testCond(.pe, set));
    try testing.expect(testCond(.m, set));
    try testing.expect(!testCond(.p, set));
}
