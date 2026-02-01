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

    std.log.info("Hyprland Dispatcher Demo", .{});
    std.log.info("========================\n", .{});

    // Example 1: Toggle floating on active window
    std.log.info("1. Toggling floating on active window...", .{});
    _ = try hypr.dispatch.Dispatchers.toggleFloating(client);

    // Example 2: Move focus right
    std.log.info("2. Moving focus right...", .{});
    _ = try hypr.dispatch.Dispatchers.moveFocus(client, .r);

    // Example 3: Toggle fullscreen
    std.log.info("3. Toggling fullscreen...", .{});
    _ = try hypr.dispatch.Dispatchers.toggleFullscreen(client, .full);

    // Example 4: Switch to workspace 1
    std.log.info("4. Switching to workspace 1...", .{});
    _ = try hypr.dispatch.Dispatchers.workspace(client, "1");

    // Example 5: Move active window to workspace 2
    std.log.info("5. Moving active window to workspace 2...", .{});
    _ = try hypr.dispatch.Dispatchers.moveToWorkspace(client, "2");

    // Example 6: Execute a command (open terminal)
    std.log.info("6. Opening terminal (you may need to configure keybinds to close it)...", .{});
    _ = try hypr.dispatch.Dispatchers.execCommand(client, "alacritty");

    // Example 7: Use raw dispatch command
    std.log.info("7. Using raw dispatch command (kill active)...", .{});
    _ = try hypr.dispatch.Dispatchers.exec(client, "killactive");

    std.log.info("\nDemo completed!", .{});
}
