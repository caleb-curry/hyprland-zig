const std = @import("std");
const hypr = @import("hyprland");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    // Initialize Hyprland client
    const client = hypr.Client.init(allocator) catch |err| {
        std.log.err("Failed to initialize Hyprland client: {s}", .{@errorName(err)});
        return;
    };

    std.log.info("Hyprland client initialized successfully", .{});

    // Get version using hyprctl binary (works in all versions)
    const version = client.getVersion() catch |err| {
        std.log.err("Failed to get version: {s}", .{@errorName(err)});
        return;
    };
    defer allocator.free(version);
    std.log.info("Hyprland Version:\n{s}", .{version});

    // Get system info using hyprctl
    const systeminfo = client.getSystemInfo() catch |err| {
        std.log.err("Failed to get system info: {s}", .{@errorName(err)});
        return;
    };
    defer allocator.free(systeminfo);
    std.log.info("System Info:\n{s}", .{systeminfo});

    // Get monitors using socket (fast, efficient)
    const monitors = client.getMonitors() catch |err| {
        std.log.err("Failed to get monitors: {s}", .{@errorName(err)});
        return;
    };
    defer allocator.free(monitors);
    std.log.info("Monitors:\n{s}", .{monitors});

    std.log.info("All commands executed successfully!", .{});
}
