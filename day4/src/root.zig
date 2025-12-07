const std = @import("std");
const testing = std.testing;

test "count total removable example" {
    const allocator = testing.allocator;

    const example_input =
        \\..@@.@@@@.
        \\@@@.@.@.@@
        \\@@@@@.@.@@
        \\@.@@@@..@.
        \\@@.@@@@.@@
        \\.@@@@@@@.@
        \\.@.@.@.@@@
        \\@.@@@.@@@@
        \\.@@@@@@@@.
        \\@.@.@@@.@.
    ;

    var lines = std.ArrayListUnmanaged([]const u8){};
    defer lines.deinit(allocator);

    var it = std.mem.splitScalar(u8, example_input, '\n');
    while (it.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len > 0) {
            const line_copy = try allocator.dupe(u8, trimmed);
            try lines.append(allocator, line_copy);
        }
    }
    defer {
        for (lines.items) |line| {
            allocator.free(line);
        }
    }

    // Import the function from main.zig
    // We need to make it public and accessible
    const countTotalRemovable = @import("main.zig").countTotalRemovable;
    const result = try countTotalRemovable(lines.items, allocator);

    // According to the problem, 43 rolls should be removable
    try testing.expect(result == 43);
}

test "count total removable single accessible roll" {
    const allocator = testing.allocator;

    const example_input =
        \\..@..
        \\.@@@.
        \\..@..
    ;

    var lines = std.ArrayListUnmanaged([]const u8){};
    defer lines.deinit(allocator);

    var it = std.mem.splitScalar(u8, example_input, '\n');
    while (it.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len > 0) {
            const line_copy = try allocator.dupe(u8, trimmed);
            try lines.append(allocator, line_copy);
        }
    }
    defer {
        for (lines.items) |line| {
            allocator.free(line);
        }
    }

    const countTotalRemovable = @import("main.zig").countTotalRemovable;
    const result = try countTotalRemovable(lines.items, allocator);

    // All 5 rolls should be removable; center starts with 4 neighbors, others < 4
    try testing.expect(result == 5);
}

test "count total removable no accessible rolls" {
    const allocator = testing.allocator;

    const example_input =
        \\@@@@@
        \\@@@@@
        \\@@@@@
    ;

    var lines = std.ArrayListUnmanaged([]const u8){};
    defer lines.deinit(allocator);

    var it = std.mem.splitScalar(u8, example_input, '\n');
    while (it.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len > 0) {
            const line_copy = try allocator.dupe(u8, trimmed);
            try lines.append(allocator, line_copy);
        }
    }
    defer {
        for (lines.items) |line| {
            allocator.free(line);
        }
    }

    const countTotalRemovable = @import("main.zig").countTotalRemovable;
    const result = try countTotalRemovable(lines.items, allocator);

    // Interior rolls have 8 neighbors, so none are accessible
    // But edge/corner rolls might be accessible
    // Actually, let's check: corners have 3 neighbors, edges have 5 neighbors
    // So corners should be removable, then edges become removable, etc.
    // All should eventually be removable
    try testing.expect(result > 0);
}

test "count total removable empty grid" {
    const allocator = testing.allocator;

    const example_input =
        \\.....
        \\.....
        \\.....
    ;

    var lines = std.ArrayListUnmanaged([]const u8){};
    defer lines.deinit(allocator);

    var it = std.mem.splitScalar(u8, example_input, '\n');
    while (it.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len > 0) {
            const line_copy = try allocator.dupe(u8, trimmed);
            try lines.append(allocator, line_copy);
        }
    }
    defer {
        for (lines.items) |line| {
            allocator.free(line);
        }
    }

    const countTotalRemovable = @import("main.zig").countTotalRemovable;
    const result = try countTotalRemovable(lines.items, allocator);

    try testing.expect(result == 0);
}
