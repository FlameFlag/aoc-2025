const std = @import("std");

const Day = struct {
    name: []const u8,
};

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const days = [_]Day{
        .{ .name = "day1" },
        .{ .name = "day2" },
        .{ .name = "day3" },
        .{ .name = "day4" },
        .{ .name = "day5" },
        .{ .name = "day6" },
        .{ .name = "day7" },
        .{ .name = "day8" },
        .{ .name = "day9" },
        .{ .name = "day10" },
        .{ .name = "day11" },
        .{ .name = "day12" },
    };

    const install_all = b.getInstallStep();

    inline for (days) |day| {
        const dep = b.dependency(day.name, .{
            .target = target,
            .optimize = optimize,
        });

        const exe = dep.artifact(day.name);
        const install_exe = b.addInstallArtifact(exe, .{});

        install_all.dependOn(&install_exe.step);

        const day_step = b.step(day.name, b.fmt("Build {s}", .{day.name}));
        day_step.dependOn(&install_exe.step);
    }

    const test_all = b.step("test-all", "Run all day test suites");
    inline for (days) |day| {
        var cmd = b.addSystemCommand(&.{ "zig", "build", "test" });
        cmd.cwd = .{ .cwd_relative = day.name };
        cmd.stdio = .inherit;
        test_all.dependOn(&cmd.step);
    }
}
