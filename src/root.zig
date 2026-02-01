//! Hyprland IPC client library for Zig
//!
//! Provides an interface for communicating with Hyprland via its IPC sockets.
//!
//! Import with: `const hypr = @import("hyprland");`
//!
//! ## Architecture
//! - `Client`: Core socket management for hyprctl commands
//! - `EventListener`: Event stream handling from socket2
//! - `data`: Typed data structures for common queries
//! - `dispatch`: Dispatcher command wrappers

const std = @import("std");
const log = std.log.scoped(.hyprland);

pub const Client = @import("client.zig");
pub const EventListener = @import("events.zig");
pub const Event = @import("events.zig").Event;
pub const data = @import("data.zig");
pub const dispatch = @import("dispatch.zig");

/// Errors that can occur when using the Hyprland API
pub const Error = Client.Error;

test {
    _ = @import("client.zig");
    _ = @import("events.zig");
    _ = @import("data.zig");
    _ = @import("dispatch.zig");
}
