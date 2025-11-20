const std = @import("std");
const uefi = std.os.uefi;

pub fn panic(msg: []const u8, trace: ?*std.builtin.StackTrace, ret: ?usize) noreturn {
    _ = msg;
    _ = trace;
    _ = ret;
    while (true) {}
}

///print a static string
fn print(s: []const u8) void {
    const out = uefi.system_table.con_out.?;
    var buf: [256]u16 = undefined;

    const len = @min(s.len, buf.len - 1);
    var i: usize = 0;
    while (i < len) : (i += 1) buf[i] = s[i];
    buf[len] = 0;

    _ = out.outputString(@ptrCast(&buf)) catch false;
}

/// print a comptime string that is u8
/// converts to u16 at comptime
fn printComp(comptime s: []const u8) void {
    const str = efiString(s);

    const out = uefi.system_table.con_out.?;

    _ = out.outputString(&str) catch false;
}

fn efiString(comptime s: []const u8) [s.len + 1:0]u16 {
    var tmp: [s.len + 1:0]u16 = undefined;
    for (s, 0..) |c, i| {
        tmp[i] = c;
    }
    tmp[s.len] = 0;
    return tmp;
}

pub export fn main() callconv(.c) uefi.Status {
    const bs = uefi.system_table.boot_services.?;
    const image_handle = uefi.handle;

    // EFI uses \r\n for line breaks (like Windows gross).
    printComp("Ursa Bootloader!\r\n");

    // get loaded image protocols

    const loaded_image = bs.openProtocol(
        uefi.protocol.LoadedImage,
        image_handle,
        .{ .get_protocol = .{} },
    ) catch {
        printComp("OpenProtocol(LoadedImage) failed\r\n");
        while (true) {}
    };

    printComp("LoadedImage\r\n");

    if (loaded_image == null) {
        printComp("LoadedImage null\r\n");
        while (true) {}
    }

    if (loaded_image.?.device_handle == null) {
        printComp("LoadedImage device_handle null\r\n");
        while (true) {}
    }

    const fs = bs.openProtocol(
        uefi.protocol.SimpleFileSystem,
        loaded_image.?.device_handle.?,
        .{ .get_protocol = .{} },
    ) catch {
        printComp("OpenProtocol(SimpleFileSystem) failed\r\n");
        while (true) {}
    };

    printComp("fs loaded\r\n");

    if (fs == null) {
        printComp("fs null\r\n");
        while (true) {}
    }

    var root = fs.?.openVolume() catch {
        printComp("openVolume failed\r\n");
        while (true) {}
    };

    printComp("volume opened\r\n");

    const kernel_path = efiString("EFI\\URSA\\KERNEL.BIN");

    const file = root.open(
        &kernel_path,
        .read,
        .{},
    ) catch {
        printComp("open KERNEL.BIN failed\r\n");
        while (true) {}
    };

    printComp("KERNEL.BIN opened!\r\n");

    var buf: [128]u8 = undefined;
    const n = file.read(buf[0..]) catch {
        printComp("read failed\r\n");
        while (true) {}
    };

    printComp("Read bytes: ");
    print(buf[0..n]);
    printComp("\r\n");

    while (true) {}

    //return .success;
}
