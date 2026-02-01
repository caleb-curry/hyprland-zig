//! Typed data structures for Hyprland query responses
const std = @import("std");

/// Monitor information
pub const Monitor = struct {
    id: i32,
    name: []const u8,
    description: []const u8,
    make: []const u8,
    model: []const u8,
    serial: []const u8,
    width: i32,
    height: i32,
    refreshRate: f64,
    x: i32,
    y: i32,
    activeWorkspace: WorkspaceRef,
    specialWorkspace: WorkspaceRef,
    reserved: [4]i32,
    scale: f64,
    transform: i32,
    focused: bool,
    dpmsStatus: bool,
    vrr: bool,
};

/// Workspace reference (used in Monitor)
pub const WorkspaceRef = struct {
    id: i32,
    name: []const u8,
};

/// Workspace information
pub const Workspace = struct {
    id: i32,
    name: []const u8,
    monitor: []const u8,
    monitorID: i32,
    windows: i32,
    hasfullscreen: bool,
    lastwindow: []const u8,
    lastwindowtitle: []const u8,
};

/// Client/window information
pub const Client = struct {
    address: []const u8,
    mapped: bool,
    hidden: bool,
    at: [2]i32,
    size: [2]i32,
    workspace: WorkspaceRef,
    floating: bool,
    monitor: i32,
    class: []const u8,
    title: []const u8,
    initialClass: []const u8,
    initialTitle: []const u8,
    pid: u32,
    xwayland: bool,
    pinned: bool,
    fullscreen: bool,
    fullscreenMode: i32,
    fakeFullscreen: bool,
    grouped: [][]const u8,
    swallowing: ?[]const u8,
    focusHistoryID: i32,
};

/// Active window information
pub const ActiveWindow = struct {
    address: []const u8,
    mapped: bool,
    hidden: bool,
    at: [2]i32,
    size: [2]i32,
    workspace: WorkspaceRef,
    floating: bool,
    monitor: i32,
    class: []const u8,
    title: []const u8,
    initialClass: []const u8,
    initialTitle: []const u8,
    pid: u32,
    xwayland: bool,
    pinned: bool,
    fullscreen: bool,
    fullscreenMode: i32,
    fakeFullscreen: bool,
    grouped: [][]const u8,
    swallowing: ?[]const u8,
};

/// Version information
pub const Version = struct {
    branch: []const u8,
    commit: []const u8,
    version: []const u8,
    flags: []const []const u8,
};

/// Device information (for input devices)
pub const Device = struct {
    address: []const u8,
    name: []const u8,
    type: []const u8,
};

/// Cursor position
pub const CursorPosition = struct {
    x: f64,
    y: f64,
};

/// Animation configuration
pub const Animation = struct {
    name: []const u8,
    bezier: []const u8,
    enabled: i32,
    speed: f64,
    style: []const u8,
};

/// Layer surface information
pub const LayerSurface = struct {
    address: []const u8,
    x: i32,
    y: i32,
    w: i32,
    h: i32,
    namespace: []const u8,
};

/// Layer information per monitor
pub const Layer = struct {
    address: []const u8,
    levels: struct {
        level0: []LayerSurface,
        level1: []LayerSurface,
        level2: []LayerSurface,
        level3: []LayerSurface,
    },
};

/// Layout information
pub const Layout = struct {
    address: []const u8,
    name: []const u8,
};

/// Config option (keyword)
pub const Option = struct {
    option: []const u8,
    value: []const u8,
};

/// Bind information
pub const Bind = struct {
    flags: []const u8,
    modifiers: []const u8,
    key: []const u8,
    keycode: i32,
    dispatcher: []const u8,
    arg: []const u8,
};
