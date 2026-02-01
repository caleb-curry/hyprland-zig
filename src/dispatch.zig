//! Dispatcher commands for Hyprland
//!
//! Dispatchers are actions that can be triggered in Hyprland.
//! They can be called via the IPC socket with the syntax: `dispatch <dispatcher> <args>`
const std = @import("std");
const Client = @import("client.zig");

/// Common dispatcher commands
pub const Dispatchers = struct {
    /// Execute a raw dispatch command
    pub fn exec(client: Client, command: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch {s}", .{command});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Execute a program
    pub fn execCommand(client: Client, program: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "exec {s}", .{program});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Kill the active window
    pub fn killActive(client: Client) Client.Error![]u8 {
        return client.command("dispatch killactive");
    }

    /// Close a window by address
    pub fn closeWindow(client: Client, window: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch closewindow {s}", .{window});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Toggle workspace
    pub fn workspace(client: Client, name: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch workspace {s}", .{name});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Move to workspace
    pub fn moveToWorkspace(client: Client, name: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch movetoworkspace {s}", .{name});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Move to workspace and follow
    pub fn moveToWorkspaceSilent(client: Client, name: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch movetoworkspacesilent {s}", .{name});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Toggle floating on active window
    pub fn toggleFloating(client: Client) Client.Error![]u8 {
        return client.command("dispatch togglefloating");
    }

    /// Toggle fullscreen on active window
    pub fn toggleFullscreen(client: Client, mode: ?FullscreenMode) Client.Error![]u8 {
        const mode_str = if (mode) |m| switch (m) {
            .full => "1",
            .maximize => "2",
        } else "0";
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch fullscreen {s}", .{mode_str});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Toggle pseudo-tiling
    pub fn togglePseudo(client: Client) Client.Error![]u8 {
        return client.command("dispatch pseudo");
    }

    /// Change split ratio
    pub fn splitRatio(client: Client, ratio: f64) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch splitratio {d}", .{ratio});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Toggle opacity
    pub fn toggleOpacity(client: Client) Client.Error![]u8 {
        return client.command("dispatch toggleopaque");
    }

    /// Toggle pinned status
    pub fn togglePinned(client: Client) Client.Error![]u8 {
        return client.command("dispatch pin");
    }

    /// Toggle grouping
    pub fn toggleGroup(client: Client) Client.Error![]u8 {
        return client.command("dispatch togglegroup");
    }

    /// Change active group window
    pub fn changeGroupActive(client: Client, direction: GroupDirection) Client.Error![]u8 {
        const dir = switch (direction) {
            .next => "b",
            .prev => "f",
        };
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch changegroupactive {s}", .{dir});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Move focus
    pub fn moveFocus(client: Client, direction: Direction) Client.Error![]u8 {
        const dir = @tagName(direction);
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch movefocus {s}", .{dir});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Swap windows
    pub fn swapWindow(client: Client, direction: Direction) Client.Error![]u8 {
        const dir = @tagName(direction);
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch swapwindow {s}", .{dir});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Center window
    pub fn centerWindow(client: Client) Client.Error![]u8 {
        return client.command("dispatch centerwindow");
    }

    /// Move active window
    pub fn moveWindow(client: Client, direction: Direction) Client.Error![]u8 {
        const dir = @tagName(direction);
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch movewindow {s}", .{dir});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Resize active window
    pub fn resizeWindow(client: Client, direction: Direction, pixels: i32) Client.Error![]u8 {
        const dir = @tagName(direction);
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch resizewindowpixel {d} {s}", .{ pixels, dir });
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Move active window to monitor
    pub fn moveWindowToMonitor(client: Client, monitor: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch movewindowtomonitor {s}", .{monitor});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Move active workspace to monitor
    pub fn moveWorkspaceToMonitor(client: Client, monitor: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch moveworkspacetomonitor {s}", .{monitor});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Swap active workspaces with another monitor
    pub fn swapActiveWorkspaces(client: Client, monitor: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch swapactiveworkspaces {s}", .{monitor});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Bring active window to top
    pub fn bringActiveToTop(client: Client) Client.Error![]u8 {
        return client.command("dispatch bringactivetotop");
    }

    /// Toggle special workspace
    pub fn toggleSpecialWorkspace(client: Client, name: ?[]const u8) Client.Error![]u8 {
        const ws_name = name orelse "";
        if (ws_name.len == 0) {
            return client.command("dispatch togglespecialworkspace");
        } else {
            const cmd = try std.fmt.allocPrint(client.allocator, "dispatch togglespecialworkspace {s}", .{ws_name});
            defer client.allocator.free(cmd);
            return client.command(cmd);
        }
    }

    /// Force render reload
    pub fn forceRendererReload(client: Client) Client.Error![]u8 {
        return client.command("dispatch forcerendererreload");
    }

    /// Lock active groups
    pub fn lockGroups(client: Client, lock: LockMode) Client.Error![]u8 {
        const mode = switch (lock) {
            .toggle => "toggle",
            .lock => "lock",
            .unlock => "unlock",
        };
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch lockgroups {s}", .{mode});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Lock a specific group
    pub fn lockActiveGroup(client: Client, lock: LockMode) Client.Error![]u8 {
        const mode = switch (lock) {
            .toggle => "toggle",
            .lock => "lock",
            .unlock => "unlock",
        };
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch lockactivegroup {s}", .{mode});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Move window to workspace by name
    pub fn moveWindowToWorkspace(client: Client, ws_name: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch movetoworkspace {s}", .{ws_name});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Move window to workspace silently
    pub fn moveWindowToWorkspaceSilent(client: Client, ws_name: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "dispatch movetoworkspacesilent {s}", .{ws_name});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Toggle the state of a window (e.g., floating)
    pub fn alterZOrder(client: Client, action: ZOrderAction, window: ?[]const u8) Client.Error![]u8 {
        const act = @tagName(action);
        if (window) |w| {
            const cmd = try std.fmt.allocPrint(client.allocator, "dispatch alterzorder {s},{s}", .{ act, w });
            defer client.allocator.free(cmd);
            return client.command(cmd);
        } else {
            const cmd = try std.fmt.allocPrint(client.allocator, "dispatch alterzorder {s}", .{act});
            defer client.allocator.free(cmd);
            return client.command(cmd);
        }
    }
};

/// Direction for window/workspace movement
pub const Direction = enum {
    l, // left
    r, // right
    u, // up
    d, // down
};

/// Fullscreen mode
pub const FullscreenMode = enum {
    full, // Fullscreen (0 or 1)
    maximize, // Maximize (2)
};

/// Group navigation direction
pub const GroupDirection = enum {
    next,
    prev,
};

/// Lock mode for groups
pub const LockMode = enum {
    toggle,
    lock,
    unlock,
};

/// Z-order action
pub const ZOrderAction = enum {
    top,
    bottom,
};

/// Keyword configuration
pub const Keyword = struct {
    /// Set a keyword value
    pub fn set(client: Client, keyword: []const u8, value: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "keyword {s} {s}", .{ keyword, value });
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }

    /// Get a keyword value
    pub fn get(client: Client, keyword: []const u8) Client.Error![]u8 {
        const cmd = try std.fmt.allocPrint(client.allocator, "getoption {s}", .{keyword});
        defer client.allocator.free(cmd);
        return client.command(cmd);
    }
};
