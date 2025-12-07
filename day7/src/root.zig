const std = @import("std");
const testing = std.testing;

const BEAM_DIRECTION_DOWN: comptime_int = 1;

pub const Beam = struct {
    x: usize,
    y: usize,
    direction: enum { down },
};

pub const Solution = struct {
    part1: u64,
    part2: u128,
};

const Pos = struct {
    x: usize,
    y: usize,
};

fn addCount(map: *std.AutoHashMap(Pos, u128), pos: Pos, delta: u128) !void {
    const gop = try map.getOrPut(pos);
    if (!gop.found_existing) {
        gop.value_ptr.* = delta;
    } else {
        gop.value_ptr.* += delta;
    }
}

pub fn solve(lines: []const []const u8, allocator: std.mem.Allocator) !Solution {
    if (lines.len == 0) {
        return Solution{ .part1 = 0, .part2 = 0 };
    }

    const height = lines.len;
    const width = blk: {
        var max: usize = 0;
        for (lines) |line| {
            if (line.len > max) max = line.len;
        }
        break :blk max;
    };

    // Find starting position 'S'
    var start_x: ?usize = null;
    var start_y: ?usize = null;

    for (lines, 0..) |line, y| {
        for (line, 0..) |ch, x| {
            if (ch == 'S') {
                start_x = x;
                start_y = y;
                break;
            }
        }
        if (start_x != null) break;
    }

    if (start_x == null or start_y == null) {
        return Solution{ .part1 = 0, .part2 = 0 };
    }

    // Create a grid to track beam positions
    var grid = try allocator.alloc([]u8, height);
    defer allocator.free(grid);
    for (lines, 0..) |line, y| {
        grid[y] = try allocator.dupe(u8, line);
    }
    defer {
        for (grid) |row| {
            allocator.free(row);
        }
    }

    // Part 1:
    //
    // Challenge rules:
    //   - Beam starts at 'S' and always moves downward
    //   - Beam passes through empty space (.)
    //   - When beam hits a splitter (^), it stops and creates two new beams:
    //     one going left, one going right (both continue downward)
    //   - We count how many times a beam is split
    //
    // e.g: Beam splits 21 times total
    //
    // So we're going to use BFS (breadth-first search) - process all beams at current level,
    // then move to next level. Use a visited set to avoid processing same beam twice.
    // Reference: https://cp-algorithms.com/graph/breadth-first-search.html
    var beams = std.ArrayListUnmanaged(Beam){};
    defer beams.deinit(allocator);
    // Pre-allocate large capacity because beams can split exponentially
    try beams.ensureTotalCapacity(allocator, 10000);

    var split_count: u64 = 0;

    // Start with the initial beam at position S
    try beams.append(allocator, Beam{ .x = start_x.?, .y = start_y.?, .direction = .down });

    // Track visited positions to avoid processing the same beam multiple times
    // e.g: Two beams might converge on the same position - we only process it once
    var visited = std.AutoHashMap(Pos, void).init(allocator);
    defer visited.deinit();
    try visited.ensureTotalCapacity(10000);

    while (beams.items.len > 0) {
        // Process all beams at the current level, then move to next level
        // e.g: If we have 5 beams and 3 of them hit splitters, we'll have:
        //   2 beams that continue + 3*2 = 6 new beams from splitters = 8 beams total
        var new_beams = std.ArrayListUnmanaged(Beam){};
        defer new_beams.deinit(allocator);
        // Each beam can split into 2, so we need at least 2x capacity
        // Use 3x to be safe and avoid reallocations
        try new_beams.ensureTotalCapacity(allocator, beams.items.len * 3);

        for (beams.items) |beam| {
            const new_y = beam.y + 1;

            if (new_y >= height) {
                continue;
            }

            // Grid might have variable width, so expand if needed
            if (beam.x >= grid[new_y].len) {
                const new_len = beam.x + 1;
                const new_row = try allocator.realloc(grid[new_y], new_len);
                for (grid[new_y].len..new_len) |i| {
                    new_row[i] = ' ';
                }
                grid[new_y] = new_row;
            }

            const ch = grid[new_y][beam.x];

            if (ch == '^') {
                // Splitter encountered! The original beam stops here.
                // Two new beams are created: one going left, one going right.
                // Both continue moving downward from their new positions.
                //
                // e.g: Beam at (5, 10) hits splitter at (5, 11)
                //   Original beam stops
                //   New beam 1: starts at (4, 11), moves down
                //   New beam 2: starts at (6, 11), moves down
                split_count += 1;

                // Create beam going left (if not at left edge)
                if (beam.x > 0) {
                    const left_key = Pos{ .x = beam.x - 1, .y = new_y };
                    // Only add if we haven't processed this position before
                    // (multiple beams might try to go to the same position)
                    if (!visited.contains(left_key)) {
                        try visited.put(left_key, {});
                        try new_beams.append(allocator, Beam{ .x = beam.x - 1, .y = new_y, .direction = .down });
                    }
                }

                // Create beam going right
                const right_x = beam.x + 1;
                if (right_x < width) {
                    // Grid might have variable width, so expand if needed
                    if (right_x >= grid[new_y].len) {
                        const new_len = right_x + 1;
                        const new_row = try allocator.realloc(grid[new_y], new_len);
                        for (grid[new_y].len..new_len) |i| {
                            new_row[i] = ' ';
                        }
                        grid[new_y] = new_row;
                    }

                    const right_key = Pos{ .x = right_x, .y = new_y };
                    if (!visited.contains(right_key)) {
                        try visited.put(right_key, {});
                        try new_beams.append(allocator, Beam{ .x = right_x, .y = new_y, .direction = .down });
                    }
                }
            } else {
                // Not a splitter, just continue downward
                const key = Pos{ .x = beam.x, .y = new_y };
                if (!visited.contains(key)) {
                    try visited.put(key, {});
                    try new_beams.append(allocator, Beam{ .x = beam.x, .y = new_y, .direction = .down });
                }
            }
        }

        beams.clearRetainingCapacity();
        for (new_beams.items) |beam| {
            try beams.append(allocator, beam);
        }
    }

    // Part 2:
    //
    // The challenge: A single particle goes through the manifold, but at each splitter,
    // it takes BOTH paths (left AND right), creating two timelines.
    // We need to count all distinct timelines (unique path histories), even if multiple
    // timelines exit at the same position.
    //
    // e.g: The particle can end up on 40 different timelines
    // Some examples:
    //   - Timeline where particle always went left
    //   - Timeline where particle alternated left/right
    //   - Timeline where particle took a different path but ended at same position
    //
    // So we'll use a hashmap to track all positions where particles could be
    // (quantum superposition) along with how many timelines occupy that cell.
    // At each step, particles at splitters create two new positions (one left, one right).
    // When particles exit, we add their counts to the total timeline count.
    var quantum_positions = std.AutoHashMap(Pos, u128).init(allocator);
    defer quantum_positions.deinit();
    try quantum_positions.ensureTotalCapacity(10000);

    var next_positions = std.AutoHashMap(Pos, u128).init(allocator);
    defer next_positions.deinit();
    try next_positions.ensureTotalCapacity(10000);

    var timeline_count: u128 = 0;

    try quantum_positions.put(Pos{ .x = start_x.?, .y = start_y.? }, 1);

    while (quantum_positions.count() > 0) {
        // Each position can split into 2, so we need extra capacity
        try next_positions.ensureTotalCapacity(quantum_positions.count() * 3);
        next_positions.clearRetainingCapacity();

        var pos_iter = quantum_positions.iterator();
        while (pos_iter.next()) |entry| {
            const pos = entry.key_ptr.*;
            const count = entry.value_ptr.*;

            const next_y = pos.y + 1;
            if (next_y >= height) {
                // Particle exited - every timeline reaching this cell is complete
                timeline_count += count;
                continue;
            }

            if (pos.x >= grid[next_y].len) {
                const new_len = pos.x + 1;
                const new_row = try allocator.realloc(grid[next_y], new_len);
                for (grid[next_y].len..new_len) |i| {
                    new_row[i] = ' ';
                }
                grid[next_y] = new_row;
            }

            const ch = grid[next_y][pos.x];

            if (ch == '^') {
                // Quantum split: the particle takes BOTH paths simultaneously.
                if (pos.x > 0) {
                    const left_pos = Pos{ .x = pos.x - 1, .y = next_y };
                    try addCount(&next_positions, left_pos, count);
                }

                const right_x = pos.x + 1;
                if (right_x < width) {
                    if (right_x >= grid[next_y].len) {
                        const new_len = right_x + 1;
                        const new_row = try allocator.realloc(grid[next_y], new_len);
                        for (grid[next_y].len..new_len) |i| {
                            new_row[i] = ' ';
                        }
                        grid[next_y] = new_row;
                    }

                    const right_pos = Pos{ .x = right_x, .y = next_y };
                    try addCount(&next_positions, right_pos, count);
                }
            } else {
                // No split, just continue down with the same count
                const next_pos = Pos{ .x = pos.x, .y = next_y };
                try addCount(&next_positions, next_pos, count);
            }
        }

        quantum_positions.clearRetainingCapacity();
        var next_iter = next_positions.iterator();
        while (next_iter.next()) |entry| {
            try quantum_positions.put(entry.key_ptr.*, entry.value_ptr.*);
        }
    }

    return Solution{
        .part1 = split_count,
        .part2 = timeline_count,
    };
}

test "day7 part1 example" {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    // Example from challenge:
    // The beam splits 21 times total
    const input = [_][]const u8{
        ".......S.......",
        "...............",
        ".......^.......",
        "...............",
        "......^.^......",
        "...............",
        ".....^.^.^.....",
        "...............",
        "....^.^...^....",
        "...............",
        "...^.^...^.^...",
        "...............",
        "..^...^.....^..",
        "...............",
        ".^.^.^.^.^...^.",
        "...............",
    };

    const result = try solve(&input, alloc);
    try testing.expectEqual(@as(u64, 21), result.part1);
}

test "day7 part2 example" {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    // Example from challenge:
    // The particle ends up on 40 different timelines
    const input = [_][]const u8{
        ".......S.......",
        "...............",
        ".......^.......",
        "...............",
        "......^.^......",
        "...............",
        ".....^.^.^.....",
        "...............",
        "....^.^...^....",
        "...............",
        "...^.^...^.^...",
        "...............",
        "..^...^.....^..",
        "...............",
        ".^.^.^.^.^...^.",
        "...............",
    };

    const result = try solve(&input, alloc);
    try testing.expectEqual(@as(u128, 40), result.part2);
}
