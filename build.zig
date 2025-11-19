const std = @import("std");

pub fn build(b: *std.Build) void {
    const uefi_target = std.Target.Query{
        .cpu_arch = .x86_64,
        .os_tag = .uefi,
        .abi = .msvc,
    };

    const exe = b.addExecutable(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = b.standardTargetOptions(.{ .default_target = uefi_target }),
            .optimize = b.standardOptimizeOption(.{ .preferred_optimize_mode = .ReleaseSmall }),
        }),
        .name = "zigboot",
    });
    b.installArtifact(exe);
}
