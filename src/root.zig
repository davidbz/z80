const std = @import("std");

pub const cpu = @import("cpu.zig");
pub const decode = @import("decode.zig");
pub const flags = @import("flags.zig");
pub const core = @import("core.zig");

pub const Cpu = cpu.Cpu;
pub const Flags = cpu.Flags;
pub const Im = cpu.Im;
pub const Interrupt = cpu.Interrupt;
pub const Core = core.Core;

test {
    std.testing.refAllDecls(@This());
    _ = @import("behavior.zig");
}
