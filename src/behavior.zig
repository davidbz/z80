const std = @import("std");
const cpu = @import("cpu.zig");
const core_mod = @import("core.zig");

const testing = std.testing;
const Cpu = cpu.Cpu;

const Bus = struct {
    mem: [0x10000]u8 = @splat(0),
    io: [0x100]u8 = @splat(0),
    last_out: ?u16 = null,
    last_out_val: u8 = 0,

    pub fn z80Read8(b: *Bus, addr: u16) u8 {
        return b.mem[addr];
    }
    pub fn z80Write8(b: *Bus, addr: u16, v: u8) void {
        b.mem[addr] = v;
    }
    pub fn z80In(b: *Bus, port: u16) u8 {
        return b.io[@as(u8, @truncate(port))];
    }
    pub fn z80Out(b: *Bus, port: u16, v: u8) void {
        b.last_out = port;
        b.last_out_val = v;
        b.io[@as(u8, @truncate(port))] = v;
    }
};

const Core = core_mod.Core(Bus);

fn wordAt(b: *const Bus, addr: u16) u16 {
    return b.mem[addr] | (@as(u16, b.mem[addr +% 1]) << 8);
}

test "reset clears control state and keeps the register file" {
    var c = Cpu{
        .a = 0x11,
        .b = 0x22,
        .c = 0x33,
        .d = 0x44,
        .e = 0x55,
        .h = 0x66,
        .l = 0x77,
        .ix = 0x1111,
        .iy = 0x2222,
        .sp = 0x3333,
        .pc = 0x4444,
        .i = 0x55,
        .r = 0x66,
        .af_ = 0x7777,
        .bc_ = 0x8888,
        .de_ = 0x9999,
        .hl_ = 0xAAAA,
        .iff1 = true,
        .iff2 = true,
        .im = .im2,
        .wz = 0xBBBB,
        .q = true,
        .halted = true,
        .ei_delay = true,
    };
    Core.reset(&c);
    try testing.expectEqual(@as(u8, 0x11), c.a);
    try testing.expectEqual(@as(u16, 0x2233), c.bc());
    try testing.expectEqual(@as(u16, 0x4455), c.de());
    try testing.expectEqual(@as(u16, 0x6677), c.hl());
    try testing.expectEqual(@as(u16, 0x1111), c.ix);
    try testing.expectEqual(@as(u16, 0x2222), c.iy);
    try testing.expectEqual(@as(u16, 0x3333), c.sp);
    try testing.expectEqual(@as(u16, 0x7777), c.af_);
    try testing.expectEqual(@as(u16, 0x8888), c.bc_);
    try testing.expectEqual(@as(u16, 0), c.pc);
    try testing.expectEqual(@as(u8, 0), c.i);
    try testing.expectEqual(@as(u8, 0), c.r);
    try testing.expectEqual(@as(u16, 0), c.wz);
    try testing.expect(!c.iff1);
    try testing.expect(!c.iff2);
    try testing.expectEqual(cpu.Im.im0, c.im);
    try testing.expect(!c.q);
    try testing.expect(!c.halted);
    try testing.expect(!c.ei_delay);
}

test "NMI beats INT, vectors to 0066 in 11 T-states, and leaves IFF2" {
    var c = Cpu{ .pc = 0x1234, .sp = 0x8000, .iff1 = true, .iff2 = true, .halted = true, .q = true };
    var b = Bus{};
    try testing.expect(Core.interrupt(&c, &b, .{ .nmi = true, .int = true }));
    try testing.expectEqual(@as(u16, 0x0066), c.pc);
    try testing.expectEqual(@as(u16, 0x0066), c.wz);
    try testing.expect(!c.iff1);
    try testing.expect(c.iff2);
    try testing.expect(!c.halted);
    try testing.expect(!c.q);
    try testing.expectEqual(@as(u64, 11), c.cycles);
    try testing.expectEqual(@as(u16, 0x1234), wordAt(&b, 0x7FFE));
}

test "a second call with nmi still set accepts NMI again" {
    var c = Cpu{ .pc = 0x0100, .sp = 0x8000, .iff1 = true, .iff2 = true };
    var b = Bus{};
    _ = Core.interrupt(&c, &b, .{ .nmi = true });
    _ = Core.interrupt(&c, &b, .{ .nmi = true });
    try testing.expectEqual(@as(u16, 0x0066), c.pc);
    try testing.expectEqual(@as(u64, 22), c.cycles);
    try testing.expectEqual(@as(u16, 0x0066), wordAt(&b, 0x7FFC));
}

test "IM0 and IM1 both take 0038 in 13 T-states and ignore the data bus" {
    for ([_]cpu.Im{ .im0, .im1 }) |im| {
        var c = Cpu{ .pc = 0x0100, .sp = 0x8000, .iff1 = true, .iff2 = true, .im = im };
        var b = Bus{};
        try testing.expect(Core.interrupt(&c, &b, .{ .int = true, .data = 0x00 }));
        try testing.expectEqual(@as(u16, 0x0038), c.pc);
        try testing.expect(!c.iff1);
        try testing.expect(!c.iff2);
        try testing.expectEqual(@as(u64, 13), c.cycles);
        try testing.expectEqual(@as(u16, 0x0100), wordAt(&b, 0x7FFE));
    }
}

test "IM2 builds the vector from I and the data bus in 19 T-states" {
    var c = Cpu{ .pc = 0x0100, .sp = 0x8000, .iff1 = true, .iff2 = true, .im = .im2, .i = 0x80 };
    var b = Bus{};
    b.mem[0x8010] = 0x34;
    b.mem[0x8011] = 0x12;
    try testing.expect(Core.interrupt(&c, &b, .{ .int = true, .data = 0x10 }));
    try testing.expectEqual(@as(u16, 0x1234), c.pc);
    try testing.expectEqual(@as(u16, 0x1234), c.wz);
    try testing.expectEqual(@as(u64, 19), c.cycles);
}

test "INT is ignored when IFF1 is clear" {
    var c = Cpu{ .pc = 0x0100, .iff1 = false, .im = .im1 };
    var b = Bus{};
    try testing.expect(!Core.interrupt(&c, &b, .{ .int = true }));
    try testing.expectEqual(@as(u16, 0x0100), c.pc);
    try testing.expectEqual(@as(u64, 0), c.cycles);
}

test "NMI is accepted during the EI delay" {
    var c = Cpu{ .pc = 0x0000, .sp = 0x8000, .im = .im1 };
    var b = Bus{};
    b.mem[0] = 0xFB;
    Core.step(&c, &b);
    try testing.expect(Core.interrupt(&c, &b, .{ .nmi = true }));
    try testing.expectEqual(@as(u16, 0x0066), c.pc);
}

test "the last DD or FD prefix wins" {
    var c = Cpu{};
    var b = Bus{};
    // FD DD 26 n = LD H,n under DD, so the high half of IX changes.
    b.mem[0] = 0xFD;
    b.mem[1] = 0xDD;
    b.mem[2] = 0x26;
    b.mem[3] = 0x5A;
    Core.step(&c, &b);
    try testing.expectEqual(@as(u16, 0x5A00), c.ix);
    try testing.expectEqual(@as(u16, 0), c.iy);
}

test "DD EB exchanges DE and HL and leaves IX alone" {
    var c = Cpu{ .d = 0x12, .e = 0x34, .h = 0x56, .l = 0x78, .ix = 0xABCD };
    var b = Bus{};
    b.mem[0] = 0xDD;
    b.mem[1] = 0xEB;
    Core.step(&c, &b);
    try testing.expectEqual(@as(u16, 0x5678), c.de());
    try testing.expectEqual(@as(u16, 0x1234), c.hl());
    try testing.expectEqual(@as(u16, 0xABCD), c.ix);
    try testing.expectEqual(@as(u64, 8), c.cycles);
}

test "DDCB rotate writes memory and copies the result into the named register" {
    var c = Cpu{ .ix = 0x1000, .b = 0 };
    var b = Bus{};
    b.mem[0] = 0xDD;
    b.mem[1] = 0xCB;
    b.mem[2] = 0x00;
    b.mem[3] = 0x00; // RLC (IX+0) with copy-back into B
    b.mem[0x1000] = 0x81;
    Core.step(&c, &b);
    try testing.expectEqual(@as(u8, 0x03), b.mem[0x1000]);
    try testing.expectEqual(@as(u8, 0x03), c.b);
    try testing.expect(c.f.c);
    try testing.expectEqual(@as(u64, 23), c.cycles);
}

test "BIT n,(IX+d) takes X and Y from the address high byte" {
    var c = Cpu{ .ix = 0x2800 };
    var b = Bus{};
    b.mem[0] = 0xDD;
    b.mem[1] = 0xCB;
    b.mem[2] = 0x00;
    b.mem[3] = 0x7E; // BIT 7,(IX+0)
    b.mem[0x2800] = 0x80;
    Core.step(&c, &b);
    try testing.expect(c.f.s);
    try testing.expect(!c.f.z);
    try testing.expect(c.f.h);
    try testing.expect(!c.f.n);
    try testing.expect(c.f.x);
    try testing.expect(c.f.y);
    try testing.expectEqual(@as(u64, 20), c.cycles);
}

test "OUT (C) with register index 6 writes zero" {
    var c = Cpu{ .b = 0x12, .c = 0x34 };
    var b = Bus{};
    b.mem[0] = 0xED;
    b.mem[1] = 0x71;
    Core.step(&c, &b);
    try testing.expectEqual(@as(u16, 0x1234), b.last_out.?);
    try testing.expectEqual(@as(u8, 0), b.last_out_val);
    try testing.expectEqual(@as(u64, 12), c.cycles);
}

test "IN (C) with register index 6 updates flags and no register" {
    var c = Cpu{ .b = 0x11, .c = 0x22 };
    var b = Bus{};
    b.mem[0] = 0xED;
    b.mem[1] = 0x70;
    b.io[0x22] = 0x00;
    Core.step(&c, &b);
    try testing.expectEqual(@as(u8, 0x11), c.b);
    try testing.expect(c.f.z);
    try testing.expect(c.f.pv);
}

test "an undefined ED opcode is an 8 T-state NOP" {
    var c = Cpu{ .a = 0x42 };
    var b = Bus{};
    b.mem[0] = 0xED;
    b.mem[1] = 0x00;
    Core.step(&c, &b);
    try testing.expectEqual(@as(u8, 0x42), c.a);
    try testing.expectEqual(@as(u16, 2), c.pc);
    try testing.expectEqual(@as(u64, 8), c.cycles);
}

test "LD R,A can set bit 7 of R" {
    var c = Cpu{ .a = 0xC5 };
    var b = Bus{};
    b.mem[0] = 0xED;
    b.mem[1] = 0x4F;
    Core.step(&c, &b);
    try testing.expectEqual(@as(u8, 0xC5), c.r);
    try testing.expectEqual(@as(u64, 9), c.cycles);
}

test "INC A leaves carry alone" {
    var c = Cpu{ .a = 0x0F };
    c.f.c = true;
    var b = Bus{};
    b.mem[0] = 0x3C;
    Core.step(&c, &b);
    try testing.expectEqual(@as(u8, 0x10), c.a);
    try testing.expect(c.f.c);
    try testing.expect(c.f.h);
}

test "RLCA leaves S, Z, and P/V alone" {
    var c = Cpu{ .a = 0x80 };
    c.f.s = true;
    c.f.z = true;
    c.f.pv = true;
    var b = Bus{};
    b.mem[0] = 0x07;
    Core.step(&c, &b);
    try testing.expectEqual(@as(u8, 0x01), c.a);
    try testing.expect(c.f.c);
    try testing.expect(c.f.s);
    try testing.expect(c.f.z);
    try testing.expect(c.f.pv);
    try testing.expect(!c.f.h);
    try testing.expect(!c.f.n);
}

test "SLL shifts a 1 into bit 0" {
    var c = Cpu{ .b = 0x00 };
    var b = Bus{};
    b.mem[0] = 0xCB;
    b.mem[1] = 0x30;
    Core.step(&c, &b);
    try testing.expectEqual(@as(u8, 0x01), c.b);
    try testing.expect(!c.f.c);
}

test "ADD sets Q and the following NOP clears it" {
    var c = Cpu{ .a = 0x0F, .b = 0x01 };
    var b = Bus{};
    b.mem[0] = 0x80;
    b.mem[1] = 0x00;
    Core.step(&c, &b);
    try testing.expect(c.q);
    try testing.expect(c.f.toInt() != 0);
    Core.step(&c, &b);
    try testing.expect(!c.q);
}
