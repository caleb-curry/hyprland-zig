//! Event listener for Hyprland IPC events (socket2)
const std = @import("std");
const log = std.log.scoped(.hyprland_events);

const Self = @This();

/// Maximum socket path length
const MAX_SOCKET_PATH = 108;

/// Maximum event buffer size
const MAX_EVENT_SIZE = 1024;

/// Errors that can occur
pub const Error = error{
    InstanceSignatureNotFound,
    SocketNotFound,
    ConnectionFailed,
    ParseError,
    OutOfMemory,
} || std.posix.SocketError || std.posix.ConnectError;

allocator: std.mem.Allocator,
socket_path: [MAX_SOCKET_PATH]u8,
socket_path_len: usize,
handlers: Handlers,

/// Event types that Hyprland emits
pub const Event = union(enum) {
    workspace: WorkspaceEvent,
    workspacev2: WorkspaceV2Event,
    focusedmon: FocusedMonEvent,
    activewindow: ActiveWindowEvent,
    activewindowv2: ActiveWindowV2Event,
    fullscreen: FullscreenEvent,
    monitorremoved: MonitorRemovedEvent,
    monitoradded: MonitorAddedEvent,
    monitoraddedv2: MonitorAddedV2Event,
    createworkspace: CreateWorkspaceEvent,
    createworkspacev2: CreateWorkspaceV2Event,
    destroyworkspace: DestroyWorkspaceEvent,
    destroyworkspacev2: DestroyWorkspaceV2Event,
    moveworkspace: MoveWorkspaceEvent,
    moveworkspacev2: MoveWorkspaceV2Event,
    renameworkspace: RenameWorkspaceEvent,
    activespecial: ActiveSpecialEvent,
    activespecialv2: ActiveSpecialV2Event,
    openwindow: OpenWindowEvent,
    closewindow: CloseWindowEvent,
    movewindow: MoveWindowEvent,
    movewindowv2: MoveWindowV2Event,
    windowfloating: WindowFloatingEvent,
    urgent: UrgentEvent,
    activelayout: ActiveLayoutEvent,
    submap: SubmapEvent,
    changetitle: ChangeTitleEvent,
    lockgroups: LockGroupsEvent,
    unknown: UnknownEvent,
};

/// Event data structures
pub const WorkspaceEvent = struct { name: []const u8 };
pub const WorkspaceV2Event = struct { workspace_id: i32, name: []const u8 };
pub const FocusedMonEvent = struct { monitor_name: []const u8, workspace_name: []const u8 };
pub const ActiveWindowEvent = struct { window_class: []const u8, window_title: []const u8 };
pub const ActiveWindowV2Event = struct { window_address: []const u8 };
pub const FullscreenEvent = struct { fullscreen_state: bool };
pub const MonitorRemovedEvent = struct { monitor_name: []const u8 };
pub const MonitorAddedEvent = struct { monitor_name: []const u8 };
pub const MonitorAddedV2Event = struct { monitor_id: i32, monitor_name: []const u8, description: []const u8 };
pub const CreateWorkspaceEvent = struct { workspace_name: []const u8 };
pub const CreateWorkspaceV2Event = struct { workspace_id: i32, name: []const u8 };
pub const DestroyWorkspaceEvent = struct { workspace_name: []const u8 };
pub const DestroyWorkspaceV2Event = struct { workspace_id: i32, name: []const u8 };
pub const MoveWorkspaceEvent = struct { workspace_name: []const u8, monitor_name: []const u8 };
pub const MoveWorkspaceV2Event = struct { workspace_id: i32, name: []const u8, monitor_name: []const u8 };
pub const RenameWorkspaceEvent = struct { workspace_id: i32, new_name: []const u8 };
pub const ActiveSpecialEvent = struct { workspace_name: []const u8, monitor_name: []const u8 };
pub const ActiveSpecialV2Event = struct { workspace_id: i32, name: []const u8, monitor_name: []const u8 };
pub const OpenWindowEvent = struct { window_address: []const u8, workspace_name: []const u8, window_class: []const u8, window_title: []const u8 };
pub const CloseWindowEvent = struct { window_address: []const u8 };
pub const MoveWindowEvent = struct { window_address: []const u8, workspace_name: []const u8 };
pub const MoveWindowV2Event = struct { window_address: []const u8, workspace_id: i32, workspace_name: []const u8 };
pub const WindowFloatingEvent = struct { window_address: []const u8, floating_state: bool };
pub const UrgentEvent = struct { window_address: []const u8 };
pub const ActiveLayoutEvent = struct { keyboard_name: []const u8, layout_name: []const u8 };
pub const SubmapEvent = struct { submap_name: []const u8 };
pub const ChangeTitleEvent = struct { window_address: []const u8, new_title: []const u8 };
pub const LockGroupsEvent = struct { lock_state: bool };
pub const UnknownEvent = struct { event_name: []const u8, data: []const u8 };

/// Event handler function type
pub const EventHandler = *const fn (event: Event, userdata: ?*anyopaque) void;

/// Container for event handlers
pub const Handlers = struct {
    workspace: ?EventHandler = null,
    workspacev2: ?EventHandler = null,
    focusedmon: ?EventHandler = null,
    activewindow: ?EventHandler = null,
    activewindowv2: ?EventHandler = null,
    fullscreen: ?EventHandler = null,
    monitorremoved: ?EventHandler = null,
    monitoradded: ?EventHandler = null,
    monitoraddedv2: ?EventHandler = null,
    createworkspace: ?EventHandler = null,
    createworkspacev2: ?EventHandler = null,
    destroyworkspace: ?EventHandler = null,
    destroyworkspacev2: ?EventHandler = null,
    moveworkspace: ?EventHandler = null,
    moveworkspacev2: ?EventHandler = null,
    renameworkspace: ?EventHandler = null,
    activespecial: ?EventHandler = null,
    activespecialv2: ?EventHandler = null,
    openwindow: ?EventHandler = null,
    closewindow: ?EventHandler = null,
    movewindow: ?EventHandler = null,
    movewindowv2: ?EventHandler = null,
    windowfloating: ?EventHandler = null,
    urgent: ?EventHandler = null,
    activelayout: ?EventHandler = null,
    submap: ?EventHandler = null,
    changetitle: ?EventHandler = null,
    lockgroups: ?EventHandler = null,
    default: ?EventHandler = null,
};

/// Event type enum for registration
pub const EventType = enum {
    workspace,
    workspacev2,
    focusedmon,
    activewindow,
    activewindowv2,
    fullscreen,
    monitorremoved,
    monitoradded,
    monitoraddedv2,
    createworkspace,
    createworkspacev2,
    destroyworkspace,
    destroyworkspacev2,
    moveworkspace,
    moveworkspacev2,
    renameworkspace,
    activespecial,
    activespecialv2,
    openwindow,
    closewindow,
    movewindow,
    movewindowv2,
    windowfloating,
    urgent,
    activelayout,
    submap,
    changetitle,
    lockgroups,
    default,
};

/// Initialize the event listener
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
        .handlers = .{},
    };

    // Build event socket path: $XDG_RUNTIME_DIR/hypr/$HIS/.socket2.sock
    const path = std.fmt.bufPrint(
        &self.socket_path,
        "{s}/hypr/{s}/.socket2.sock",
        .{ xdg_runtime, instance_sig },
    ) catch {
        log.err("Socket path too long", .{});
        return error.SocketNotFound;
    };
    self.socket_path_len = path.len;

    log.debug("Event socket path: {s}", .{self.getSocketPath()});

    return self;
}

/// Get the socket path as a string slice
fn getSocketPath(self: Self) []const u8 {
    return self.socket_path[0..self.socket_path_len];
}

/// Register an event handler
pub fn on(self: *Self, event_type: EventType, handler: EventHandler) void {
    switch (event_type) {
        .workspace => self.handlers.workspace = handler,
        .workspacev2 => self.handlers.workspacev2 = handler,
        .focusedmon => self.handlers.focusedmon = handler,
        .activewindow => self.handlers.activewindow = handler,
        .activewindowv2 => self.handlers.activewindowv2 = handler,
        .fullscreen => self.handlers.fullscreen = handler,
        .monitorremoved => self.handlers.monitorremoved = handler,
        .monitoradded => self.handlers.monitoradded = handler,
        .monitoraddedv2 => self.handlers.monitoraddedv2 = handler,
        .createworkspace => self.handlers.createworkspace = handler,
        .createworkspacev2 => self.handlers.createworkspacev2 = handler,
        .destroyworkspace => self.handlers.destroyworkspace = handler,
        .destroyworkspacev2 => self.handlers.destroyworkspacev2 = handler,
        .moveworkspace => self.handlers.moveworkspace = handler,
        .moveworkspacev2 => self.handlers.moveworkspacev2 = handler,
        .renameworkspace => self.handlers.renameworkspace = handler,
        .activespecial => self.handlers.activespecial = handler,
        .activespecialv2 => self.handlers.activespecialv2 = handler,
        .openwindow => self.handlers.openwindow = handler,
        .closewindow => self.handlers.closewindow = handler,
        .movewindow => self.handlers.movewindow = handler,
        .movewindowv2 => self.handlers.movewindowv2 = handler,
        .windowfloating => self.handlers.windowfloating = handler,
        .urgent => self.handlers.urgent = handler,
        .activelayout => self.handlers.activelayout = handler,
        .submap => self.handlers.submap = handler,
        .changetitle => self.handlers.changetitle = handler,
        .lockgroups => self.handlers.lockgroups = handler,
        .default => self.handlers.default = handler,
    }
}

/// Start listening for events (blocking)
/// Will run until an error occurs or the connection closes
pub fn startListening(self: *Self, userdata: ?*anyopaque) Error!void {
    const socket_path = self.getSocketPath();

    // Check if socket exists
    std.fs.accessAbsolute(socket_path, .{}) catch {
        log.err("Event socket not found at {s}", .{socket_path});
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
        log.err("Failed to connect to event socket: {s}", .{@errorName(err)});
        return error.ConnectionFailed;
    };

    log.info("Connected to Hyprland event socket", .{});

    // Buffer for reading events
    var buf: [MAX_EVENT_SIZE]u8 = undefined;
    var line_buf: std.ArrayList(u8) = .empty;
    defer line_buf.deinit(self.allocator);

    while (true) {
        const n = std.posix.recv(sock, &buf, 0) catch |err| {
            log.err("Failed to receive event: {s}", .{@errorName(err)});
            return error.ConnectionFailed;
        };

        if (n == 0) {
            log.info("Event socket closed", .{});
            break;
        }

        // Process received data line by line
        for (buf[0..n]) |byte| {
            if (byte == '\n') {
                // Process complete line
                if (line_buf.items.len > 0) {
                    self.processEvent(line_buf.items, userdata);
                    line_buf.clearRetainingCapacity();
                }
            } else {
                try line_buf.append(self.allocator, byte);
            }
        }
    }
}

/// Process a single event line
fn processEvent(self: *Self, line: []const u8, userdata: ?*anyopaque) void {
    log.debug("Event: {s}", .{line});

    // Parse event format: EVENT>>DATA
    const sep_idx = std.mem.indexOf(u8, line, ">>") orelse {
        log.warn("Invalid event format: {s}", .{line});
        return;
    };

    const event_name = line[0..sep_idx];
    const event_data = line[sep_idx + 2 ..];

    const event = parseEvent(self.allocator, event_name, event_data) catch |err| {
        log.err("Failed to parse event: {s}", .{@errorName(err)});
        return;
    };
    defer freeEvent(self.allocator, event);

    // Call appropriate handler
    const handler: ?EventHandler = switch (event) {
        .workspace => self.handlers.workspace,
        .workspacev2 => self.handlers.workspacev2,
        .focusedmon => self.handlers.focusedmon,
        .activewindow => self.handlers.activewindow,
        .activewindowv2 => self.handlers.activewindowv2,
        .fullscreen => self.handlers.fullscreen,
        .monitorremoved => self.handlers.monitorremoved,
        .monitoradded => self.handlers.monitoradded,
        .monitoraddedv2 => self.handlers.monitoraddedv2,
        .createworkspace => self.handlers.createworkspace,
        .createworkspacev2 => self.handlers.createworkspacev2,
        .destroyworkspace => self.handlers.destroyworkspace,
        .destroyworkspacev2 => self.handlers.destroyworkspacev2,
        .moveworkspace => self.handlers.moveworkspace,
        .moveworkspacev2 => self.handlers.moveworkspacev2,
        .renameworkspace => self.handlers.renameworkspace,
        .activespecial => self.handlers.activespecial,
        .activespecialv2 => self.handlers.activespecialv2,
        .openwindow => self.handlers.openwindow,
        .closewindow => self.handlers.closewindow,
        .movewindow => self.handlers.movewindow,
        .movewindowv2 => self.handlers.movewindowv2,
        .windowfloating => self.handlers.windowfloating,
        .urgent => self.handlers.urgent,
        .activelayout => self.handlers.activelayout,
        .submap => self.handlers.submap,
        .changetitle => self.handlers.changetitle,
        .lockgroups => self.handlers.lockgroups,
        .unknown => self.handlers.default,
    };

    if (handler) |h| {
        h(event, userdata);
    } else if (self.handlers.default) |default_handler| {
        default_handler(event, userdata);
    }
}

/// Helper to duplicate strings
fn dupStr(allocator: std.mem.Allocator, s: []const u8) Error![]u8 {
    return allocator.dupe(u8, s) catch return error.OutOfMemory;
}

/// Parse an event string into an Event union
fn parseEvent(allocator: std.mem.Allocator, name: []const u8, data: []const u8) Error!Event {
    if (std.mem.eql(u8, name, "workspace")) {
        return .{ .workspace = .{ .name = try dupStr(allocator, data) } };
    } else if (std.mem.eql(u8, name, "workspacev2")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const id_str = it.next() orelse return error.ParseError;
        const ws_name = it.rest();
        const id = std.fmt.parseInt(i32, id_str, 10) catch return error.ParseError;
        return .{ .workspacev2 = .{ .workspace_id = id, .name = try dupStr(allocator, ws_name) } };
    } else if (std.mem.eql(u8, name, "focusedmon")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const mon_name = it.next() orelse return error.ParseError;
        const ws_name = it.rest();
        return .{ .focusedmon = .{ .monitor_name = try dupStr(allocator, mon_name), .workspace_name = try dupStr(allocator, ws_name) } };
    } else if (std.mem.eql(u8, name, "activewindow")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const class = it.next() orelse return error.ParseError;
        const title = it.rest();
        return .{ .activewindow = .{ .window_class = try dupStr(allocator, class), .window_title = try dupStr(allocator, title) } };
    } else if (std.mem.eql(u8, name, "activewindowv2")) {
        return .{ .activewindowv2 = .{ .window_address = try dupStr(allocator, data) } };
    } else if (std.mem.eql(u8, name, "fullscreen")) {
        const state = std.mem.eql(u8, data, "1");
        return .{ .fullscreen = .{ .fullscreen_state = state } };
    } else if (std.mem.eql(u8, name, "monitorremoved")) {
        return .{ .monitorremoved = .{ .monitor_name = try dupStr(allocator, data) } };
    } else if (std.mem.eql(u8, name, "monitoradded")) {
        return .{ .monitoradded = .{ .monitor_name = try dupStr(allocator, data) } };
    } else if (std.mem.eql(u8, name, "monitoraddedv2")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const id_str = it.next() orelse return error.ParseError;
        const mon_name = it.next() orelse return error.ParseError;
        const desc = it.rest();
        const id = std.fmt.parseInt(i32, id_str, 10) catch return error.ParseError;
        return .{ .monitoraddedv2 = .{ .monitor_id = id, .monitor_name = try dupStr(allocator, mon_name), .description = try dupStr(allocator, desc) } };
    } else if (std.mem.eql(u8, name, "createworkspace")) {
        return .{ .createworkspace = .{ .workspace_name = try dupStr(allocator, data) } };
    } else if (std.mem.eql(u8, name, "createworkspacev2")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const id_str = it.next() orelse return error.ParseError;
        const ws_name = it.rest();
        const id = std.fmt.parseInt(i32, id_str, 10) catch return error.ParseError;
        return .{ .createworkspacev2 = .{ .workspace_id = id, .name = try dupStr(allocator, ws_name) } };
    } else if (std.mem.eql(u8, name, "destroyworkspace")) {
        return .{ .destroyworkspace = .{ .workspace_name = try dupStr(allocator, data) } };
    } else if (std.mem.eql(u8, name, "destroyworkspacev2")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const id_str = it.next() orelse return error.ParseError;
        const ws_name = it.rest();
        const id = std.fmt.parseInt(i32, id_str, 10) catch return error.ParseError;
        return .{ .destroyworkspacev2 = .{ .workspace_id = id, .name = try dupStr(allocator, ws_name) } };
    } else if (std.mem.eql(u8, name, "moveworkspace")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const ws_name = it.next() orelse return error.ParseError;
        const mon_name = it.rest();
        return .{ .moveworkspace = .{ .workspace_name = try dupStr(allocator, ws_name), .monitor_name = try dupStr(allocator, mon_name) } };
    } else if (std.mem.eql(u8, name, "moveworkspacev2")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const id_str = it.next() orelse return error.ParseError;
        const ws_name = it.next() orelse return error.ParseError;
        const mon_name = it.rest();
        const id = std.fmt.parseInt(i32, id_str, 10) catch return error.ParseError;
        return .{ .moveworkspacev2 = .{ .workspace_id = id, .name = try dupStr(allocator, ws_name), .monitor_name = try dupStr(allocator, mon_name) } };
    } else if (std.mem.eql(u8, name, "renameworkspace")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const id_str = it.next() orelse return error.ParseError;
        const new_name = it.rest();
        const id = std.fmt.parseInt(i32, id_str, 10) catch return error.ParseError;
        return .{ .renameworkspace = .{ .workspace_id = id, .new_name = try dupStr(allocator, new_name) } };
    } else if (std.mem.eql(u8, name, "activespecial")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const ws_name = it.next() orelse return error.ParseError;
        const mon_name = it.rest();
        return .{ .activespecial = .{ .workspace_name = try dupStr(allocator, ws_name), .monitor_name = try dupStr(allocator, mon_name) } };
    } else if (std.mem.eql(u8, name, "activespecialv2")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const id_str = it.next() orelse return error.ParseError;
        const ws_name = it.next() orelse return error.ParseError;
        const mon_name = it.rest();
        const id = std.fmt.parseInt(i32, id_str, 10) catch return error.ParseError;
        return .{ .activespecialv2 = .{ .workspace_id = id, .name = try dupStr(allocator, ws_name), .monitor_name = try dupStr(allocator, mon_name) } };
    } else if (std.mem.eql(u8, name, "openwindow")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const addr = it.next() orelse return error.ParseError;
        const ws_name = it.next() orelse return error.ParseError;
        const class = it.next() orelse return error.ParseError;
        const title = it.rest();
        return .{ .openwindow = .{ .window_address = try dupStr(allocator, addr), .workspace_name = try dupStr(allocator, ws_name), .window_class = try dupStr(allocator, class), .window_title = try dupStr(allocator, title) } };
    } else if (std.mem.eql(u8, name, "closewindow")) {
        return .{ .closewindow = .{ .window_address = try dupStr(allocator, data) } };
    } else if (std.mem.eql(u8, name, "movewindow")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const addr = it.next() orelse return error.ParseError;
        const ws_name = it.rest();
        return .{ .movewindow = .{ .window_address = try dupStr(allocator, addr), .workspace_name = try dupStr(allocator, ws_name) } };
    } else if (std.mem.eql(u8, name, "movewindowv2")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const addr = it.next() orelse return error.ParseError;
        const id_str = it.next() orelse return error.ParseError;
        const ws_name = it.rest();
        const id = std.fmt.parseInt(i32, id_str, 10) catch return error.ParseError;
        return .{ .movewindowv2 = .{ .window_address = try dupStr(allocator, addr), .workspace_id = id, .workspace_name = try dupStr(allocator, ws_name) } };
    } else if (std.mem.eql(u8, name, "windowfloating")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const addr = it.next() orelse return error.ParseError;
        const state_str = it.rest();
        const state = std.mem.eql(u8, state_str, "1");
        return .{ .windowfloating = .{ .window_address = try dupStr(allocator, addr), .floating_state = state } };
    } else if (std.mem.eql(u8, name, "urgent")) {
        return .{ .urgent = .{ .window_address = try dupStr(allocator, data) } };
    } else if (std.mem.eql(u8, name, "activelayout")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const kb_name = it.next() orelse return error.ParseError;
        const layout = it.rest();
        return .{ .activelayout = .{ .keyboard_name = try dupStr(allocator, kb_name), .layout_name = try dupStr(allocator, layout) } };
    } else if (std.mem.eql(u8, name, "submap")) {
        return .{ .submap = .{ .submap_name = try dupStr(allocator, data) } };
    } else if (std.mem.eql(u8, name, "changetitle")) {
        var it = std.mem.splitScalar(u8, data, ',');
        const addr = it.next() orelse return error.ParseError;
        const title = it.rest();
        return .{ .changetitle = .{ .window_address = try dupStr(allocator, addr), .new_title = try dupStr(allocator, title) } };
    } else if (std.mem.eql(u8, name, "lockgroups")) {
        const state = std.mem.eql(u8, data, "1");
        return .{ .lockgroups = .{ .lock_state = state } };
    } else {
        return .{ .unknown = .{ .event_name = try dupStr(allocator, name), .data = try dupStr(allocator, data) } };
    }
}

/// Free memory allocated for an event
fn freeEvent(allocator: std.mem.Allocator, event: Event) void {
    switch (event) {
        .workspace => |e| allocator.free(e.name),
        .workspacev2 => |e| {
            allocator.free(e.name);
        },
        .focusedmon => |e| {
            allocator.free(e.monitor_name);
            allocator.free(e.workspace_name);
        },
        .activewindow => |e| {
            allocator.free(e.window_class);
            allocator.free(e.window_title);
        },
        .activewindowv2 => |e| allocator.free(e.window_address),
        .fullscreen => {},
        .monitorremoved => |e| allocator.free(e.monitor_name),
        .monitoradded => |e| allocator.free(e.monitor_name),
        .monitoraddedv2 => |e| {
            allocator.free(e.monitor_name);
            allocator.free(e.description);
        },
        .createworkspace => |e| allocator.free(e.workspace_name),
        .createworkspacev2 => |e| allocator.free(e.name),
        .destroyworkspace => |e| allocator.free(e.workspace_name),
        .destroyworkspacev2 => |e| allocator.free(e.name),
        .moveworkspace => |e| {
            allocator.free(e.workspace_name);
            allocator.free(e.monitor_name);
        },
        .moveworkspacev2 => |e| {
            allocator.free(e.name);
            allocator.free(e.monitor_name);
        },
        .renameworkspace => |e| allocator.free(e.new_name),
        .activespecial => |e| {
            allocator.free(e.workspace_name);
            allocator.free(e.monitor_name);
        },
        .activespecialv2 => |e| {
            allocator.free(e.name);
            allocator.free(e.monitor_name);
        },
        .openwindow => |e| {
            allocator.free(e.window_address);
            allocator.free(e.workspace_name);
            allocator.free(e.window_class);
            allocator.free(e.window_title);
        },
        .closewindow => |e| allocator.free(e.window_address),
        .movewindow => |e| {
            allocator.free(e.window_address);
            allocator.free(e.workspace_name);
        },
        .movewindowv2 => |e| {
            allocator.free(e.window_address);
            allocator.free(e.workspace_name);
        },
        .windowfloating => |e| allocator.free(e.window_address),
        .urgent => |e| allocator.free(e.window_address),
        .activelayout => |e| {
            allocator.free(e.keyboard_name);
            allocator.free(e.layout_name);
        },
        .submap => |e| allocator.free(e.submap_name),
        .changetitle => |e| {
            allocator.free(e.window_address);
            allocator.free(e.new_title);
        },
        .lockgroups => {},
        .unknown => |e| {
            allocator.free(e.event_name);
            allocator.free(e.data);
        },
    }
}

test "event parsing" {
    const gpa = std.testing.allocator;

    // Test workspace event
    const ws_event = try parseEvent(gpa, "workspace", "1");
    defer freeEvent(gpa, ws_event);
    try std.testing.expectEqualStrings("1", ws_event.workspace.name);

    // Test activewindow event
    const aw_event = try parseEvent(gpa, "activewindow", "firefox,My Title");
    defer freeEvent(gpa, aw_event);
    try std.testing.expectEqualStrings("firefox", aw_event.activewindow.window_class);
    try std.testing.expectEqualStrings("My Title", aw_event.activewindow.window_title);

    // Test fullscreen event
    const fs_event = try parseEvent(gpa, "fullscreen", "1");
    defer freeEvent(gpa, fs_event);
    try std.testing.expect(fs_event.fullscreen.fullscreen_state);
}
