const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const lib = b.addModule("usbdetect", .{
        .root_source_file = b.path("src/listener.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });

    const main = b.addModule("main", .{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });
    main.addImport("usbdetect", lib);

    const exe = b.addExecutable(.{
        .root_module = main,
        .name = "main",
    });
    b.installArtifact(exe);
}
