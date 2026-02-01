const std = @import("std");
const hypr = @import("hyprland");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    // Initialize client
    const client = hypr.Client.init(allocator) catch |err| {
        std.log.err("Failed to initialize Hyprland client: {s}", .{@errorName(err)});
        return;
    };

    std.log.info("Connected to Hyprland", .{});

    // Get version
    const version = client.getVersion() catch |err| {
        std.log.err("Failed to get version: {s}", .{@errorName(err)});
        return;
    };
    defer allocator.free(version);
    std.log.info("\n=== Hyprland Version ===\n{s}", .{version});

    // Get monitors
    const monitors = client.getMonitors() catch |err| {
        std.log.err("Failed to get monitors: {s}", .{@errorName(err)});
        return;
    };
    defer allocator.free(monitors);
    std.log.info("\n=== Monitors ===\n{s}", .{monitors});

    // Get workspaces
    const workspaces = client.getWorkspaces() catch |err| {
        std.log.err("Failed to get workspaces: {s}", .{@errorName(err)});
        return;
    };
    defer allocator.free(workspaces);
    std.log.info("\n=== Workspaces ===\n{s}", .{workspaces});

    // Get active window
    const active_window = client.getActiveWindow() catch |err| {
        std.log.err("Failed to get active window: {s}", .{@errorName(err)});
        return;
    };
    defer allocator.free(active_window);
    std.log.info("\n=== Active Window ===\n{s}", .{active_window});

    // Get all windows
    const windows = client.getWindows() catch |err| {
        std.log.err("Failed to get windows: {s}", .{@errorName(err)});
        return;
    };
    defer allocator.free(windows);
    std.log.info("\n=== All Windows ===\n{s}", .{windows});

    std.log.info("\nAll queries completed!", .{});
}
