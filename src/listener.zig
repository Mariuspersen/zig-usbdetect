const std = @import("std");
const driveLetter = @import("driveLetter.zig");
const w = @cImport({
    @cInclude("windows.h");
    @cInclude("dbt.h");
});

const Self = @This();

pub const DriveLetter = driveLetter.get();

const HandlerFn = *const fn (std.Io, std.mem.Allocator, DriveLetter) void;
const CLASS_NAME = "UsbMonitorClass";

handler: HandlerFn,
io: std.Io,
alloc: std.mem.Allocator,
wc: w.WNDCLASS,
atom: w.ATOM,
hwnd: w.HWND,
msg: w.MSG,

pub fn init(
    io: std.Io,
    alloc: std.mem.Allocator,
    func: HandlerFn,
) Self {
    var wc = std.mem.zeroes(w.WNDCLASS);
    wc.lpfnWndProc = WndProc;
    wc.lpszClassName = CLASS_NAME;
    const atom = w.RegisterClassA(&wc);

    return .{
        .alloc = alloc,
        .atom = atom,
        .handler = func,
        .hwnd = undefined,
        .io = io,
        .msg = undefined,
        .wc = wc,
    };
}

pub fn deinit(self: *Self) void {
    _ = w.UnregisterClassA(CLASS_NAME, self.wc.hInstance);
    _ = w.DestroyWindow(self.hwnd);
}

pub fn listen(self: *Self) !void {
    self.hwnd = w.CreateWindowA(
        CLASS_NAME,
        CLASS_NAME,
        0,
        0,
        0,
        0,
        0,
        null,
        null,
        w.GetModuleHandleA(null),
        self,
    );
    while (self.io.checkCancel()) {
        if (w.GetMessageA(
            &self.msg,
            null,
            0,
            0,
        ) == w.TRUE) {
            _ = w.DispatchMessageA(&self.msg);
        }
    } else |e| return e;
}

fn WndProc(hwnd: [*c]w.HWND__, msg: c_uint, wp: c_ulonglong, lp: c_longlong) callconv(.c) c_longlong {
    if (msg == w.WM_NCCREATE) {
        const cstruct: *w.CREATESTRUCT = @ptrFromInt(@as(usize, @bitCast(lp)));
        if (cstruct.lpCreateParams) |self_ptr| {
            _ = w.SetWindowLongPtrA(
                hwnd,
                w.GWLP_USERDATA,
                @bitCast(@intFromPtr(self_ptr)),
            );
        }
    }
    if (msg == w.WM_DEVICECHANGE and
        wp == w.DBT_DEVICEARRIVAL)
    blk: {
        const ptr: usize = @bitCast(lp);
        const vol: w.PDEV_BROADCAST_VOLUME = @ptrFromInt(ptr);
        if (vol.*.dbcv_devicetype != w.DBT_DEVTYP_VOLUME) break :blk;
        const dl: DriveLetter = @enumFromInt(vol.*.dbcv_unitmask);
        const self_ptr: usize = @bitCast(w.GetWindowLongPtrA(hwnd, w.GWLP_USERDATA));
        const self: *Self = @ptrFromInt(self_ptr);
        self.handler(self.io, self.alloc, dl);
    }
    return w.DefWindowProcA(hwnd, msg, wp, lp);
}
