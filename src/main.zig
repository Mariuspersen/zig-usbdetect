const std = @import("std");
const driveLetter = @import("driveLetter.zig");

const Io = std.Io;

const w = @cImport({
    @cInclude("windows.h");
    @cInclude("dbt.h");
});

const DriveLetter = driveLetter.get();

fn handleDrive(dl: DriveLetter) !void {
    const alloc = std.heap.smp_allocator;
    var threaded = std.Io.Threaded.init_single_threaded;
    const io = threaded.io();

    const path = try std.mem.join(
        alloc,
        "",
        &.{ @tagName(dl), ":", std.fs.path.sep_str },
    );
    defer alloc.free(path);
    
    var dir = try std.Io.Dir.openDirAbsolute(
        io,
        path,
        .{ .iterate = true },
    );
    defer dir.close(io);

    var walker = try dir.walk(alloc);
    defer walker.deinit();

    const buffer = try alloc.alloc(u8, 1024);
    defer alloc.free(buffer);

    var stdout_writer = std.Io.File.stdout().writer(io, buffer);
    const stdout = &stdout_writer.interface;

    while (try walker.next(io)) |entry| {
        try stdout.print("{s}\n", .{entry.path});
    }
    try stdout.flush();
}

fn WndProc(hwnd: [*c]w.HWND__, msg: c_uint, wp: c_ulonglong, lp: c_longlong) callconv(.c) c_longlong {
    if (msg == w.WM_DEVICECHANGE and
        wp == w.DBT_DEVICEARRIVAL)
    blk: {
        const ptr: usize = @bitCast(lp);
        const vol: w.PDEV_BROADCAST_VOLUME = @ptrFromInt(ptr);
        if (vol.*.dbcv_devicetype != w.DBT_DEVTYP_VOLUME) break :blk;
        const dl: DriveLetter = @enumFromInt(vol.*.dbcv_unitmask);
        handleDrive(dl) catch {};
    }
    return w.DefWindowProcA(hwnd, msg, wp, lp);
}

pub fn main(init: std.process.Init) !void {
    var wc = std.mem.zeroes(w.WNDCLASS);
    wc.lpfnWndProc = WndProc;
    wc.lpszClassName = "UsbMonitorClass";
    _ = w.RegisterClassA(&wc);
    _ = init;

    const hwnd = w.CreateWindowA(
        "UsbMonitorClass",
        "USB Monitor",
        0,
        0,
        0,
        0,
        0,
        null,
        null,
        null,
        null,
    );
    var msg: w.MSG = undefined;
    while (w.GetMessageA(&msg, hwnd, 0, 0) == w.TRUE) {
        _ = w.DispatchMessageA(&msg);
    }
}
