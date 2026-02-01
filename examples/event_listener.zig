const std = @import("std");
const hypr = @import("hyprland");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    // Initialize event listener
    var listener = hypr.EventListener.init(allocator) catch |err| {
        std.log.err("Failed to initialize event listener: {s}", .{@errorName(err)});
        return;
    };

    std.log.info("Listening for Hyprland events...", .{});
    std.log.info("Press Ctrl+C to stop", .{});

    // Register event handlers
    listener.on(.activewindow, handleActiveWindow);
    listener.on(.workspace, handleWorkspace);
    listener.on(.fullscreen, handleFullscreen);
    listener.on(.openwindow, handleOpenWindow);
    listener.on(.closewindow, handleCloseWindow);

    // Start listening (blocking)
    try listener.startListening(null);

    // Start listening (blocking)
    try listener.startListening(null);
}

fn handleActiveWindow(event: hypr.Event, userdata: ?*anyopaque) void {
    _ = userdata;
    if (event != .activewindow) return;

    const aw = event.activewindow;
    if (aw.window_class.len == 0) {
        std.log.info("No active window", .{});
    } else {
        std.log.info("Active Window: {s} - {s}", .{ aw.window_class, aw.window_title });
    }
}

fn handleWorkspace(event: hypr.Event, userdata: ?*anyopaque) void {
    _ = userdata;
    if (event != .workspace) return;

    const ws = event.workspace;
    std.log.info("Workspace changed to: {s}", .{ws.name});
}

fn handleFullscreen(event: hypr.Event, userdata: ?*anyopaque) void {
    _ = userdata;
    if (event != .fullscreen) return;

    const fs = event.fullscreen;
    const state = if (fs.fullscreen_state) "ON" else "OFF";
    std.log.info("Fullscreen: {s}", .{state});
}

fn handleOpenWindow(event: hypr.Event, userdata: ?*anyopaque) void {
    _ = userdata;
    if (event != .openwindow) return;

    const ow = event.openwindow;
    std.log.info("Window opened: {s} - {s} on {s}", .{ ow.window_class, ow.window_title, ow.workspace_name });
}

fn handleCloseWindow(event: hypr.Event, userdata: ?*anyopaque) void {
    _ = userdata;
    if (event != .closewindow) return;

    const cw = event.closewindow;
    std.log.info("Window closed: {s}", .{cw.window_address});
}
