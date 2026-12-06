const std = @import("std");

pub const Flags = packed struct(u8) {
    c: bool = false,
    n: bool = false,
    pv: bool = false,
    x: bool = false,
    h: bool = false,
    y: bool = false,
    z: bool = false,
    s: bool = false,

    pub fn toInt(f: Flags) u8 {
        return @bitCast(f);
    }
    pub fn fromInt(v: u8) Flags {
        return @bitCast(v);
    }
};

pub const Im = enum(u2) { im0 = 0, im1 = 1, im2 = 2 };

pub const Interrupt = struct {
    nmi: bool = false,
    int: bool = false,
    data: u8 = 0xFF,
};

pub const Cpu = struct {
    a: u8 = 0,
    f: Flags = .{},
    b: u8 = 0,
    c: u8 = 0,
    d: u8 = 0,
    e: u8 = 0,
    h: u8 = 0,
    l: u8 = 0,

    af_: u16 = 0,
    bc_: u16 = 0,
    de_: u16 = 0,
    hl_: u16 = 0,

    ix: u16 = 0,
    iy: u16 = 0,
    sp: u16 = 0,
    pc: u16 = 0,

    i: u8 = 0,
    r: u8 = 0,

    iff1: bool = false,
    iff2: bool = false,
    im: Im = .im0,

    wz: u16 = 0,
    q: bool = false,

    halted: bool = false,
    cycles: u64 = 0,
    ei_delay: bool = false,

    pub fn bc(c: *const Cpu) u16 {
        return @as(u16, c.b) << 8 | c.c;
    }
    pub fn setBc(c: *Cpu, v: u16) void {
        c.b = @truncate(v >> 8);
        c.c = @truncate(v);
    }
    pub fn de(c: *const Cpu) u16 {
        return @as(u16, c.d) << 8 | c.e;
    }
    pub fn setDe(c: *Cpu, v: u16) void {
        c.d = @truncate(v >> 8);
        c.e = @truncate(v);
    }
    pub fn hl(c: *const Cpu) u16 {
        return @as(u16, c.h) << 8 | c.l;
    }
    pub fn setHl(c: *Cpu, v: u16) void {
        c.h = @truncate(v >> 8);
        c.l = @truncate(v);
    }
    pub fn af(c: *const Cpu) u16 {
        return @as(u16, c.a) << 8 | c.f.toInt();
    }
    pub fn setAf(c: *Cpu, v: u16) void {
        c.a = @truncate(v >> 8);
        c.f = Flags.fromInt(@truncate(v));
    }

    pub fn bumpR(c: *Cpu) void {
        c.r = (c.r & 0x80) | ((c.r +% 1) & 0x7F);
    }
};

fn assertPlainValue(comptime T: type) void {
    switch (@typeInfo(T)) {
        .pointer => @compileError("Cpu must stay a plain value so a host can copy it. Pointer field: " ++ @typeName(T)),
        .@"struct" => |s| inline for (s.field_types) |ft| {
            assertPlainValue(ft);
        },
        .optional => |o| assertPlainValue(o.child),
        .array => |a| assertPlainValue(a.child),
        else => {},
    }
}

comptime {
    assertPlainValue(Cpu);
}

test "F bit 0 is C and bit 7 is S" {
    try std.testing.expectEqual(@as(u8, 0x01), (Flags{ .c = true }).toInt());
    try std.testing.expectEqual(@as(u8, 0x02), (Flags{ .n = true }).toInt());
    try std.testing.expectEqual(@as(u8, 0x04), (Flags{ .pv = true }).toInt());
    try std.testing.expectEqual(@as(u8, 0x08), (Flags{ .x = true }).toInt());
    try std.testing.expectEqual(@as(u8, 0x10), (Flags{ .h = true }).toInt());
    try std.testing.expectEqual(@as(u8, 0x20), (Flags{ .y = true }).toInt());
    try std.testing.expectEqual(@as(u8, 0x40), (Flags{ .z = true }).toInt());
    try std.testing.expectEqual(@as(u8, 0x80), (Flags{ .s = true }).toInt());
}

test "register pair accessors compose big-endian halves" {
    var c = Cpu{};
    c.setBc(0x1234);
    try std.testing.expectEqual(@as(u8, 0x12), c.b);
    try std.testing.expectEqual(@as(u8, 0x34), c.c);
    try std.testing.expectEqual(@as(u16, 0x1234), c.bc());

    c.setAf(0xABCD);
    try std.testing.expectEqual(@as(u8, 0xAB), c.a);
    try std.testing.expectEqual(@as(u8, 0xCD), c.f.toInt());
}

test "bumpR wraps at 7 bits and preserves bit 7" {
    var c = Cpu{ .r = 0x7F };
    c.bumpR();
    try std.testing.expectEqual(@as(u8, 0x00), c.r);

    c.r = 0xFF;
    c.bumpR();
    try std.testing.expectEqual(@as(u8, 0x80), c.r);
}
