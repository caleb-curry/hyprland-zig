# hyprland-zig

A Zig library for interacting with Hyprland via its IPC sockets and the hyprctl command-line tool.

## Features

- **Client API**: Query Hyprland state and execute commands via IPC socket
- **Event Streaming**: Real-time event monitoring via socket2
- **Typed Data Structures**: Predefined structs for common Hyprland data
- **Dispatcher Commands**: Helper functions for common Hyprland actions
- **hyprctl Integration**: Fallback to hyprctl binary for commands not available via socket

## Requirements

- Zig 0.15.1 or later
- Hyprland compositor (running)

## Installation

Add hyprland-zig to your project's `build.zig.zon`:

```zig
.{
    .name = "your_project",
    .version = "0.1.0",
    .paths = .{ "src", "build.zig", "build.zig.zon" },
    .dependencies = .{
        .hyprland = .{
            .url = "https://github.com/yourusername/hyprland-zig/archive/refs/tags/v0.1.0.tar.gz",
            .hash = "sha1220...",
        },
    },
}
```

Import in your `build.zig`:

```zig
const hyprland_dep = b.dependency("hyprland", .{
    .target = target,
});
const hyprland_mod = hyprland_dep.module("hyprland");

// Add to your module's imports
.root_module.imports = &.{
    .{ .name = "hyprland", .module = hyprland_mod },
};
```

## Quick Start

```zig
const std = @import("std");
const hypr = @import("hyprland");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    // Initialize client
    const client = try hypr.Client.init(allocator);

    // Get monitors
    const monitors = try client.getMonitors();
    defer allocator.free(monitors);
    std.log.info("Monitors: {s}", .{monitors});

    // Get active window
    const window = try client.getActiveWindow();
    defer allocator.free(window);
    std.log.info("Active Window: {s}", .{window});
}
```

## API Reference

### Client API

The `Client` type provides methods for querying Hyprland state:

```zig
const client = try hypr.Client.init(allocator);

// Raw command execution
const response = try client.command("monitors");
defer allocator.free(response);

// Get specific data
const monitors = try client.getMonitors();
const workspaces = try client.getWorkspaces();
const windows = try client.getWindows();
const active_window = try client.getActiveWindow();
const version = try client.getVersion();

// Reload config
try client.reload();
```

### hyprctl Integration

For commands that don't work via socket (e.g., `version` in Hyprland 0.49.0+):

```zig
const version = try client.getVersion();
const system_info = try client.getSystemInfo();
```

### Event Listener

Monitor Hyprland events in real-time:

```zig
const listener = try hypr.EventListener.init(allocator);

// Register event handler
listener.on(.activewindow, handleActiveWindow);

// Start listening (blocking)
try listener.startListening(null);

fn handleActiveWindow(event: hypr.Event, userdata: ?*anyopaque) void {
    if (event == .activewindow) {
        const aw = event.activewindow;
        std.log.info("Window: {s} - {s}", .{aw.window_class, aw.window_title});
    }
}
```

### Event Types

Available event types:

- `workspace`, `workspacev2` - Workspace changes
- `focusedmon` - Focused monitor changes
- `activewindow`, `activewindowv2` - Active window changes
- `fullscreen` - Fullscreen state changes
- `monitoradded`, `monitoraddedv2`, `monitorremoved` - Monitor changes
- `createworkspace`, `destroyworkspace`, `renameworkspace` - Workspace lifecycle
- `moveworkspace`, `moveworkspacev2` - Workspace moves
- `openwindow`, `closewindow` - Window lifecycle
- `movewindow`, `movewindowv2` - Window moves
- `windowfloating` - Floating state changes
- `urgent` - Urgent window changes
- `activelayout` - Keyboard layout changes
- `submap` - Submap changes
- `changetitle` - Window title changes
- `lockgroups` - Group lock changes

### Dispatcher Commands

Execute Hyprland dispatchers with typed helpers:

```zig
// Window management
try hypr.dispatch.killActive(client);
try hypr.dispatch.toggleFloating(client);
try hypr.dispatch.toggleFullscreen(client, .full);

// Workspace management
try hypr.dispatch.workspace(client, "1");
try hypr.dispatch.moveToWorkspace(client, "2");
try hypr.dispatch.toggleSpecialWorkspace(client, "special");

// Window movement
try hypr.dispatch.moveFocus(client, .r);
try hypr.dispatch.swapWindow(client, .l);
try hypr.dispatch.resizeWindow(client, .r, 100);

// Execute programs
try hypr.dispatch.execCommand(client, "alacritty");
```

### Data Structures

Typed structs for Hyprland data (in `hypr.data`):

```zig
const Monitor = hypr.data.Monitor;
const Workspace = hypr.data.Workspace;
const Client = hypr.data.Client;
const ActiveWindow = hypr.data.ActiveWindow;
const Version = hypr.data.Version;

// Parse JSON responses
const parsed_monitors = try client.queryJson("monitors", []Monitor);
defer {
    for (parsed_monitors) |m| allocator.free(m.name);
    allocator.free(parsed_monitors);
}
```

## Example Programs

### Monitor Active Window

```zig
const std = @import("std");
const hypr = @import("hyprland");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const client = try hypr.Client.init(allocator);
    const listener = try hypr.EventListener.init(allocator);

    listener.on(.activewindow, handleActiveWindow);
    try listener.startListening(null);
}

fn handleActiveWindow(event: hypr.Event, userdata: ?*anyopaque) void {
    if (event == .activewindow) {
        const aw = event.activewindow;
        std.log.info("Active: {s} - {s}", .{aw.window_class, aw.window_title});
    }
}
```

### Toggle Workspaces with Keybinds

```zig
const std = @import("std");
const hypr = @import("hyprland");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const client = try hypr.Client.init(allocator);

    // Cycle through workspaces
    try hypr.dispatch.workspace(client, "next");
}
```

## Error Handling

The library uses Zig's error union for all operations:

```zig
const result = client.getMonitors() catch |err| {
    switch (err) {
        error.InstanceSignatureNotFound => {
            std.log.err("HYPRLAND_INSTANCE_SIGNATURE not set", .{});
            return;
        },
        error.SocketNotFound => {
            std.log.err("Hyprland socket not found", .{});
            return;
        },
        else => |e| {
            std.log.err("Error: {}", .{e});
            return e;
        },
    }
};
```

## Environment Variables

- `HYPRLAND_INSTANCE_SIGNATURE` - Required for socket discovery
- `XDG_RUNTIME_DIR` - Required for socket path resolution

These are automatically read by the library.

## License

MIT License - see [LICENSE](LICENSE) for details.

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues.

## Resources

- [Hyprland Documentation](https://wiki.hyprland.org/)
- [Hyprland IPC](https://wiki.hyprland.org/IPC/)
- [Zig Standard Library](https://ziglang.org/documentation/master/)
