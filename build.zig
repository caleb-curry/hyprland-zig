const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const mod = b.addModule("hyprland", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
    });

    const exe = b.addExecutable(.{
        .name = "hyprland-zig",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "hyprland", .module = mod },
            },
        }),
    });

    b.installArtifact(exe);

    const run_step = b.step("run", "Run the app");

    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    // Examples
    const simple_query = b.addExecutable(.{
        .name = "simple_query",
        .root_module = b.createModule(.{
            .root_source_file = b.path("examples/simple_query.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "hyprland", .module = mod },
            },
        }),
    });

    const event_listener = b.addExecutable(.{
        .name = "event_listener",
        .root_module = b.createModule(.{
            .root_source_file = b.path("examples/event_listener.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "hyprland", .module = mod },
            },
        }),
    });

    const dispatcher_demo = b.addExecutable(.{
        .name = "dispatcher_demo",
        .root_module = b.createModule(.{
            .root_source_file = b.path("examples/dispatcher_demo.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "hyprland", .module = mod },
            },
        }),
    });

    // Install examples
    b.installArtifact(simple_query);
    b.installArtifact(event_listener);
    b.installArtifact(dispatcher_demo);

    // Add run steps for examples
    const run_simple_query = b.step("run-simple-query", "Run simple_query example");
    const simple_query_cmd = b.addRunArtifact(simple_query);
    simple_query_cmd.step.dependOn(b.getInstallStep());
    run_simple_query.dependOn(&simple_query_cmd.step);

    const run_event_listener = b.step("run-event-listener", "Run event_listener example");
    const event_listener_cmd = b.addRunArtifact(event_listener);
    event_listener_cmd.step.dependOn(b.getInstallStep());
    run_event_listener.dependOn(&event_listener_cmd.step);

    const run_dispatcher_demo = b.step("run-dispatcher-demo", "Run dispatcher_demo example");
    const dispatcher_demo_cmd = b.addRunArtifact(dispatcher_demo);
    dispatcher_demo_cmd.step.dependOn(b.getInstallStep());
    run_dispatcher_demo.dependOn(&dispatcher_demo_cmd.step);

    const mod_tests = b.addTest(.{
        .root_module = mod,
    });

    const run_mod_tests = b.addRunArtifact(mod_tests);

    const exe_tests = b.addTest(.{
        .root_module = exe.root_module,
    });

    const run_exe_tests = b.addRunArtifact(exe_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_mod_tests.step);
    test_step.dependOn(&run_exe_tests.step);
}
