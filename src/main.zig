const std = @import("std");
const detect = @import("usbdetect");

pub fn main(init: std.process.Init) !void {
    var listener = detect.init(init.io,init.gpa,handleDrive);
    defer listener.deinit();
    var listen = try init.io.concurrent(
        detect.listen,
        .{
            &listener,
        },
    );
    listen.await(init.io) catch |e| {
        printError(init.io, e);
    };
}

fn handleDrive(io: std.Io, alloc: std.mem.Allocator, dl: detect.DriveLetter) void {
    const path = std.mem.join(
        alloc,
        "",
        &.{ @tagName(dl), ":", std.fs.path.sep_str },
    ) catch |e| {
        printError(io, e);
        return;
    };
    defer alloc.free(path);
    var dir = std.Io.Dir.openDirAbsolute(
        io,
        path,
        .{ .iterate = true },
    ) catch |e| {
        printError(io, e);
        return;
    };
    defer dir.close(io);

    var walker = dir.walk(alloc) catch |e| {
        printError(io, e);
        return;
    };
    defer walker.deinit();

    const buffer = alloc.alloc(u8, 1024) catch |e| {
        printError(io, e);
        return;
    };
    defer alloc.free(buffer);

    var stdout_writer = std.Io.File.stdout().writer(io, buffer);
    const stdout = &stdout_writer.interface;

    while (walker.next(io) catch |e| {
        printError(io, e);
        return;
    }) |entry| {
        stdout.print("{s}\n", .{entry.path}) catch |e| {
            printError(io, e);
            return;
        };
    }
    stdout.flush() catch |e| {
        printError(io, e);
        return;
    };
}

fn printError(io: std.Io, e: anyerror) void {
    var buffer: [64]u8 = undefined;
    var lstderr = io.lockStderr(&buffer, null) catch return;
    lstderr.file_writer.interface.print("ERROR: {any}\n", .{e}) catch return;
}
