const std = @import("std");
const testing = std.testing;

// The safe dial has numbers 0 through 99 arranged in a circle
// When you turn left from 0, you wrap to 99. When you turn right from 99, you wrap to 0
// The dial starts at position 50 (as specified in the challenge)
const DIAL_SIZE: comptime_int = 100;
const START_POSITION: comptime_int = 50;

pub const Direction = enum { left, right };
pub const Move = struct {
    amount: i32,
    move: Direction,
};

pub const Dial = struct {
    position: i32 = START_POSITION,
    keys: i32 = 0,

    pub fn turn(self: *Dial, move: Move) i32 {
        const change = switch (move.move) {
            Direction.left => -move.amount,
            Direction.right => move.amount,
        };

        const raw_value = self.position + change;
        self.position = @mod(raw_value, DIAL_SIZE);

        if (self.position == 0) {
            self.keys += 1;
        }

        return self.position;
    }

    // Part 2: Count how many times we pass through 0 DURING a rotation, not just at the end
    //
    // Example from challenge: if dial is at 50 and we do R1000, we pass through 0 ten times:
    //   50 -> 51 -> ... -> 99 -> 0 -> 1 -> ... -> 49 -> 50 (back to start)
    //   We count each time we hit 0 during the rotation (10 times total)
    //
    // Another example: dial at 50, rotation L68
    //   50 -> 49 -> ... -> 0 -> 99 -> ... -> 82
    //   We pass through 0 once during this rotation
    //
    // When going forward (positive change), we pass through 0
    // every time we complete a full wrap. When going backward (negative change),
    // we need to count backward wraps differently.
    pub fn countZerosDuringRotation(start_pos: i32, change: i32) i32 {
        if (change == 0) return 0;

        // Normalize start position to 0-99 range
        const start_norm = @mod(start_pos, DIAL_SIZE);
        const end_pos_raw = start_pos + change;

        if (change > 0) {
            // Going forward (right): count how many full wraps we complete
            // e.g: start at 50, change +100
            //   total = 50 + 100 = 150
            //   floor(150/100) = 1, so we passed through 0 once
            // e.g: start at 50, change +1000
            //   total = 50 + 1000 = 1050
            //   floor(1050/100) = 10, so we passed through 0 ten times
            const total = start_norm + change;
            return @intCast(@divFloor(total, DIAL_SIZE));
        } else {
            // Going backward (left): more complex because we wrap from 0 to 99
            // e.g: start at 50, change -68
            //   We go: 50 -> 49 -> ... -> 0 -> 99 -> ... -> 82
            //   We need to count when we cross from 0 to 99 (backward wrap)
            const start_quotient = @divFloor(start_pos, DIAL_SIZE);
            const end_quotient = @divFloor(end_pos_raw, DIAL_SIZE);
            var count = start_quotient - end_quotient;

            // Edge case: if we end exactly at 0, we passed through it during rotation
            // But only if we didn't start at 0 (starting at 0 doesn't count as "during")
            const end_mod = @mod(end_pos_raw, DIAL_SIZE);
            if (end_mod == 0 and end_pos_raw != start_pos) {
                count += 1;
            }
            // If we started at 0, we need to subtract one because we don't count
            // the starting position as "during the rotation"
            const start_mod = @mod(start_pos, DIAL_SIZE);
            if (start_mod == 0) {
                count -= 1;
            }
            return @intCast(count);
        }
    }

    pub fn turnPart2Correct(self: *Dial, move: Move) i32 {
        const start_pos = self.position;
        const change = switch (move.move) {
            Direction.left => -move.amount,
            Direction.right => move.amount,
        };

        // Part 2: count every time we hit 0 during the rotation, not just at the end
        const zeros_during = countZerosDuringRotation(start_pos, change);

        const raw_value = start_pos + change;
        self.position = @mod(raw_value, 100);

        self.keys += zeros_during;

        return self.position;
    }

    // Parse the input file - each line is a rotation instruction
    // Format: "L68" means rotate left 68 clicks, "R48" means rotate right 48 clicks
    // e.g: input:
    //   L68
    //   L30
    //   R48
    //   L5
    //
    // We parse this into a list of Move structs so we can process them efficiently
    pub fn convert(file: []const u8, allocator: std.mem.Allocator) !std.ArrayListUnmanaged(Move) {
        var split = std.mem.splitSequence(u8, file, "\n");
        var move_array = std.ArrayListUnmanaged(Move){};
        // Pre-allocate with reasonable capacity to avoid multiple reallocations
        // Most inputs will have hundreds to thousands of moves
        try move_array.ensureTotalCapacity(allocator, 1000);

        while (split.next()) |line| {
            if (line.len == 0)
                continue;

            // First character is direction: L (left) or R (right)
            const slice_letter = line[0];
            if (slice_letter != 'L' and slice_letter != 'R') {
                return error.InvalidDirection;
            }

            // Rest of the line is the number of clicks
            const slice_number = line[1..];
            const number = try std.fmt.parseInt(i32, slice_number, 10);
            const dir: Direction = if (slice_letter == 'L') .left else .right;
            const move = Move{ .amount = number, .move = dir };
            try move_array.append(allocator, move);
        }

        return move_array;
    }
};

test "part1 counts zeros only at end" {
    var dial = Dial{};
    dial.position = 50;
    dial.keys = 0;

    _ = dial.turn(Move{ .amount = 68, .move = Direction.left });
    try testing.expectEqual(@as(i32, 82), dial.position);
    try testing.expectEqual(@as(i32, 0), dial.keys); // doesn't end at 0

    dial.position = 50;
    _ = dial.turn(Move{ .amount = 50, .move = Direction.right });
    try testing.expectEqual(@as(i32, 0), dial.position);
    try testing.expectEqual(@as(i32, 1), dial.keys); // ends at 0
}

test "part2 counts zeros during rotation" {
    var dial = Dial{};
    dial.position = 50;
    dial.keys = 0;

    _ = dial.turnPart2Correct(Move{ .amount = 68, .move = Direction.left });
    try testing.expectEqual(@as(i32, 82), dial.position);
    try testing.expectEqual(@as(i32, 1), dial.keys); // passes through 0 once

    dial.position = 50;
    dial.keys = 0;
    _ = dial.turnPart2Correct(Move{ .amount = 50, .move = Direction.right });
    try testing.expectEqual(@as(i32, 0), dial.position);
    try testing.expectEqual(@as(i32, 1), dial.keys); // ends at 0

    dial.position = 50;
    dial.keys = 0;
    _ = dial.turnPart2Correct(Move{ .amount = 1000, .move = Direction.right });
    try testing.expectEqual(@as(i32, 50), dial.position);
    try testing.expectEqual(@as(i32, 10), dial.keys); // passes through 0 ten times
}

test "part2 example from description" {
    // e.g: L68 from 50 -> passes through 0 once, ends at 82
    var count = Dial.countZerosDuringRotation(50, -68);
    try testing.expectEqual(@as(i32, 1), count);

    // e.g: R48 from 52 -> ends at 0
    count = Dial.countZerosDuringRotation(52, 48);
    try testing.expectEqual(@as(i32, 1), count);

    // e.g: R60 from 95 -> passes through 0 once, ends at 55
    count = Dial.countZerosDuringRotation(95, 60);
    try testing.expectEqual(@as(i32, 1), count);

    // e.g: L82 from 14 -> passes through 0 once, ends at 32
    count = Dial.countZerosDuringRotation(14, -82);
    try testing.expectEqual(@as(i32, 1), count);
}

test "part2 full example sequence" {
    var dial = Dial{};
    dial.position = 50;
    dial.keys = 0;

    _ = dial.turnPart2Correct(Move{ .amount = 68, .move = Direction.left });
    try testing.expectEqual(@as(i32, 82), dial.position);

    _ = dial.turnPart2Correct(Move{ .amount = 30, .move = Direction.left });
    try testing.expectEqual(@as(i32, 52), dial.position);

    _ = dial.turnPart2Correct(Move{ .amount = 48, .move = Direction.right });
    try testing.expectEqual(@as(i32, 0), dial.position);

    _ = dial.turnPart2Correct(Move{ .amount = 5, .move = Direction.left });
    try testing.expectEqual(@as(i32, 95), dial.position);

    _ = dial.turnPart2Correct(Move{ .amount = 60, .move = Direction.right });
    try testing.expectEqual(@as(i32, 55), dial.position);

    _ = dial.turnPart2Correct(Move{ .amount = 55, .move = Direction.left });
    try testing.expectEqual(@as(i32, 0), dial.position);

    _ = dial.turnPart2Correct(Move{ .amount = 1, .move = Direction.left });
    try testing.expectEqual(@as(i32, 99), dial.position);

    _ = dial.turnPart2Correct(Move{ .amount = 99, .move = Direction.left });
    try testing.expectEqual(@as(i32, 0), dial.position);

    _ = dial.turnPart2Correct(Move{ .amount = 14, .move = Direction.right });
    try testing.expectEqual(@as(i32, 14), dial.position);

    _ = dial.turnPart2Correct(Move{ .amount = 82, .move = Direction.left });
    try testing.expectEqual(@as(i32, 32), dial.position);

    // Should have 6 total zeros (3 at end + 3 during rotation)
    try testing.expectEqual(@as(i32, 6), dial.keys);
}

test "part2 edge cases zero counting" {
    // Edge case: move left 1 from position 1 -> ends at 0, passes through 0 once
    const count1 = Dial.countZerosDuringRotation(1, -1);
    try testing.expectEqual(@as(i32, 1), count1);

    // Edge case: move right 1 from position 99 -> ends at 0, passes through 0 once
    const count2 = Dial.countZerosDuringRotation(99, 1);
    try testing.expectEqual(@as(i32, 1), count2);

    // Edge case: move right 50 from position 50 -> ends at 0, passes through 0 once
    const count3 = Dial.countZerosDuringRotation(50, 50);
    try testing.expectEqual(@as(i32, 1), count3);

    // Edge case: move left 50 from position 50 -> ends at 0, passes through 0 once
    const count4 = Dial.countZerosDuringRotation(50, -50);
    try testing.expectEqual(@as(i32, 1), count4);

    // Edge case: start at 0, move right 1 -> doesn't pass through 0 (starts at 0, but we count during rotation, not at start)
    const count5 = Dial.countZerosDuringRotation(0, 1);
    try testing.expectEqual(@as(i32, 0), count5);

    // Edge case: start at 0, move left 1 -> passes through 0 once (wraps to 99, then we count when we hit 0 going backwards)
    const count6 = Dial.countZerosDuringRotation(0, -1);
    try testing.expectEqual(@as(i32, 0), count6);
}
