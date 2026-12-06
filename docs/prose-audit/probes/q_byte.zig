const std = @import("std");
const cpu = @import("cpu.zig");
const core_mod = @import("core.zig");

const Bus = struct {
    mem: [0x10000]u8 = @splat(0),

    pub fn z80Read8(b: *Bus, addr: u16) u8 {
        return b.mem[addr];
    }
    pub fn z80Write8(b: *Bus, addr: u16, v: u8) void {
        b.mem[addr] = v;
    }
    pub fn z80In(_: *Bus, _: u16) u8 {
        return 0xFF;
    }
    pub fn z80Out(_: *Bus, _: u16, _: u8) void {}
};

fn qByte(c: cpu.Cpu) u8 {
    return c.q;
}

test "q_byte_probe ADD" {
    const Core = core_mod.Core(Bus);
    var c = cpu.Cpu{};
    c.a = 0x0F;
    c.b = 0x01;
    var bus = Bus{};
    bus.mem[0] = 0x80;
    Core.step(&c, &bus);
    const f = c.f.toInt();
    try std.testing.expect(f != 0 and f != 1);
    try std.testing.expectEqual(f, qByte(c));
}

test "q_byte_probe NOP" {
    const Core = core_mod.Core(Bus);
    var c = cpu.Cpu{};
    c.a = 0x0F;
    c.b = 0x01;
    var bus = Bus{};
    bus.mem[0] = 0x80;
    bus.mem[1] = 0x00;
    Core.step(&c, &bus);
    Core.step(&c, &bus);
    try std.testing.expectEqual(@as(u8, 0), qByte(c));
}
