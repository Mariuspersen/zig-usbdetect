const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const mod = b.addModule("usbdetect", .{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    mod.linkSystemLibrary("advapi32", .{});

    const exe = b.addExecutable(.{
        .root_module = mod,
        .name = "usbdetect",
    });
    b.installArtifact(exe);
}
