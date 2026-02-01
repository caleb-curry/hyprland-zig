//! Core client for Hyprland IPC socket communication
const std = @import("std");
const log = std.log.scoped(.hyprland_client);

const Self = @This();

/// Maximum socket path length for Unix domain sockets
const MAX_SOCKET_PATH = 108;

/// Maximum response buffer size
const MAX_RESPONSE_SIZE = 65536;

/// Errors that can occur when using the client
pub const Error = error{
    InstanceSignatureNotFound,
    SocketNotFound,
    ConnectionFailed,
    CommandFailed,
    ParseError,
    HyprctlNotFound,
    OutOfMemory,
} || std.posix.SocketError || std.posix.ConnectError;

allocator: std.mem.Allocator,
socket_path: [MAX_SOCKET_PATH]u8,
socket_path_len: usize,

/// Initialize a new Hyprland client
/// Automatically discovers the socket path from environment
pub fn init(allocator: std.mem.Allocator) Error!Self {
    const instance_sig = std.process.getEnvVarOwned(allocator, "HYPRLAND_INSTANCE_SIGNATURE") catch |err| switch (err) {
        error.EnvironmentVariableNotFound => {
            log.err("HYPRLAND_INSTANCE_SIGNATURE not found - is Hyprland running?", .{});
            return error.InstanceSignatureNotFound;
        },
        else => return error.OutOfMemory,
    };
    defer allocator.free(instance_sig);

    const xdg_runtime = std.process.getEnvVarOwned(allocator, "XDG_RUNTIME_DIR") catch |err| switch (err) {
        error.EnvironmentVariableNotFound => {
            log.err("XDG_RUNTIME_DIR not found", .{});
            return error.InstanceSignatureNotFound;
        },
        else => return error.OutOfMemory,
    };
    defer allocator.free(xdg_runtime);

    var self = Self{
        .allocator = allocator,
        .socket_path = undefined,
        .socket_path_len = 0,
    };

    // Build socket path: $XDG_RUNTIME_DIR/hypr/$HIS/.socket.sock
    const path = std.fmt.bufPrint(
        &self.socket_path,
        "{s}/hypr/{s}/.socket.sock",
        .{ xdg_runtime, instance_sig },
    ) catch {
        log.err("Socket path too long", .{});
        return error.SocketNotFound;
    };
    self.socket_path_len = path.len;

    log.debug("Socket path: {s}", .{self.getSocketPath()});

    return self;
}

/// Get the socket path as a string slice
fn getSocketPath(self: *const Self) []const u8 {
    return self.socket_path[0..self.socket_path_len];
}

/// Execute a hyprctl command and return the response
/// Caller owns the returned memory
pub fn command(self: Self, cmd: []const u8) Error![]u8 {
    const socket_path = self.getSocketPath();

    // Check if socket exists
    std.fs.accessAbsolute(socket_path, .{}) catch {
        log.err("Socket not found at {s}", .{socket_path});
        return error.SocketNotFound;
    };

    // Create Unix socket
    const sock = std.posix.socket(
        std.posix.AF.UNIX,
        std.posix.SOCK.STREAM,
        0,
    ) catch |err| {
        log.err("Failed to create socket: {s}", .{@errorName(err)});
        return error.ConnectionFailed;
    };
    defer std.posix.close(sock);

    // Connect to socket
    const addr = std.net.Address.initUnix(socket_path) catch {
        return error.ConnectionFailed;
    };
    std.posix.connect(sock, &addr.any, addr.getOsSockLen()) catch |err| {
        log.err("Failed to connect to socket: {s}", .{@errorName(err)});
        return error.ConnectionFailed;
    };

    // Send command
    var total_sent: usize = 0;
    while (total_sent < cmd.len) {
        const sent = std.posix.send(sock, cmd[total_sent..], 0) catch |err| {
            log.err("Failed to send command: {s}", .{@errorName(err)});
            return error.ConnectionFailed;
        };
        if (sent == 0) break;
        total_sent += sent;
    }

    // Send newline to terminate command
    _ = std.posix.send(sock, "\n", 0) catch {};

    // Read response
    var response: std.ArrayList(u8) = .empty;
    errdefer response.deinit(self.allocator);

    var buf: [4096]u8 = undefined;
    while (true) {
        const n = std.posix.recv(sock, &buf, 0) catch |err| {
            log.err("Failed to receive response: {s}", .{@errorName(err)});
            return error.ConnectionFailed;
        };
        if (n == 0) break;
        try response.appendSlice(self.allocator, buf[0..n]);
    }

    return response.toOwnedSlice(self.allocator);
}

/// Execute a command that returns JSON and parse it
pub fn queryJson(self: Self, query: []const u8, comptime T: type) Error!T {
    const response = try self.command(query);
    defer self.allocator.free(response);

    return std.json.parseFromSlice(T, self.allocator, response, .{
        .ignore_unknown_fields = true,
    }) catch |err| {
        log.err("Failed to parse JSON response: {s}", .{@errorName(err)});
        return error.ParseError;
    };
}

/// Get raw response from a command (for custom parsing)
pub fn queryRaw(self: Self, query: []const u8) Error![]u8 {
    return self.command(query);
}

/// Execute hyprctl binary directly
/// Useful for commands that don't work via socket (e.g., 'version' in 0.49.0+)
/// Caller owns the returned memory
pub fn hyprctl(self: Self, args: []const []const u8) Error![]u8 {
    // Prepare argv - just use "hyprctl", let the OS search PATH
    var argv: std.ArrayList([]const u8) = .empty;
    defer argv.deinit(self.allocator);
    try argv.append(self.allocator, "hyprctl");
    for (args) |arg| {
        try argv.append(self.allocator, arg);
    }

    // Spawn hyprctl process
    var child = std.process.Child.init(argv.items, self.allocator);
    child.stdout_behavior = .Pipe;
    child.stderr_behavior = .Pipe;
    child.stdin_behavior = .Ignore;

    child.spawn() catch |err| {
        log.err("Failed to spawn hyprctl: {s}", .{@errorName(err)});
        return error.HyprctlNotFound;
    };

    // Read stdout
    var stdout: std.ArrayList(u8) = .empty;
    defer stdout.deinit(self.allocator);

    var stderr: std.ArrayList(u8) = .empty;
    defer stderr.deinit(self.allocator);

    child.collectOutput(self.allocator, &stdout, &stderr, 65536) catch |err| {
        log.err("Failed to collect output: {s}", .{@errorName(err)});
        return error.CommandFailed;
    };

    const term = child.wait() catch |err| {
        log.err("Failed to wait for process: {s}", .{@errorName(err)});
        return error.CommandFailed;
    };

    if (term.Exited != 0) {
        log.err("hyprctl failed: {s}", .{stderr.items});
        return error.CommandFailed;
    }

    return try self.allocator.dupe(u8, stdout.items);
}

/// Get Hyprland version information using hyprctl binary
/// For socket-based version, use getVersionSocket()
pub fn getVersion(self: Self) Error![]u8 {
    return self.hyprctl(&.{"version"});
}

/// Get system information using hyprctl binary
pub fn getSystemInfo(self: Self) Error![]u8 {
    return self.hyprctl(&.{"systeminfo"});
}

/// Get version via socket (may not work in 0.49.0+)
pub fn getVersionSocket(self: Self) Error![]u8 {
    return self.command("version");
}

/// Get system info via socket (may not work in 0.49.0+)
pub fn getSystemInfoSocket(self: Self) Error![]u8 {
    return self.command("systeminfo");
}

/// Get list of monitors
pub fn getMonitors(self: Self) Error![]u8 {
    return self.command("monitors");
}

/// Get list of workspaces
pub fn getWorkspaces(self: Self) Error![]u8 {
    return self.command("workspaces");
}

/// Get active window information
pub fn getActiveWindow(self: Self) Error![]u8 {
    return self.command("activewindow");
}

/// Get list of windows
pub fn getWindows(self: Self) Error![]u8 {
    return self.command("clients");
}

/// Reload Hyprland configuration
pub fn reload(self: Self) Error!void {
    _ = try self.command("reload");
}

test "client init requires environment" {
    // This will fail without Hyprland running
    const gpa = std.testing.allocator;
    _ = init(gpa) catch |err| {
        try std.testing.expect(err == error.InstanceSignatureNotFound or err == error.SocketNotFound);
    };
}
