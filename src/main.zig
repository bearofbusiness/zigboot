const std = @import("std");
const uefi = std.os.uefi;

pub export fn main() callconv(.c) uefi.Status {
    const out = uefi.system_table.con_out.?;

    // EFI uses \r\n for line breaks (like Windows gross).
    const msg = [_:0]u16{ 'U', 'r', 's', 'a', ' ', 'B', 'o', 'o', 't', 'l', 'o', 'a', 'd', 'e', 'r', '!', '\r', '\n' };

    _ = out.outputString(&msg) catch unreachable;

    while (true) {}

    //return .success;
}
