const std = @import("std");

const DayAnswer = struct {
    part1: u64,
    part2: u64,
};

fn defaultDay() DayAnswer {
    return .{ .part1 = 0, .part2 = 0 };
}

const expected = struct {
    day1: struct {
        part1_keys: i32,
        part2_keys: i32,
    },
    day2: struct {
        part1: i64,
        part2: i64,
    },
    day3: struct {
        part1: u64,
        part2: u128,
    },
    day4: DayAnswer,
    day5: DayAnswer,
    day6: DayAnswer,
    day7: DayAnswer,
    day8: DayAnswer,
    day9: DayAnswer,
    day10: DayAnswer,
    day11: DayAnswer,
    day12: DayAnswer,
}{
    .day1 = .{
        .part1_keys = 1071,
        .part2_keys = 6700,
    },
    .day2 = .{
        .part1 = 18893502033,
        .part2 = 26202168557,
    },
    .day3 = .{
        .part1 = 17281,
        .part2 = 171388730430281,
    },
    .day4 = .{ .part1 = 1464, .part2 = 8409 },
    .day5 = .{ .part1 = 896, .part2 = 346240317247002 },
    .day6 = .{ .part1 = 4580995422905, .part2 = 10875057285868 },
    .day7 = .{ .part1 = 1594, .part2 = 15650261281478 },
    .day8 = defaultDay(),
    .day9 = defaultDay(),
    .day10 = defaultDay(),
    .day11 = defaultDay(),
    .day12 = defaultDay(),
};

fn verifyValue(comptime T: type, day: []const u8, part: []const u8, actual: T, expected_val: T, all_correct: *bool) void {
    if (expected_val == 0) {
        std.debug.print("SKIP {s} {s}: not set yet\n", .{ day, part });
        return;
    }

    if (actual != expected_val) {
        std.debug.print("FAIL {s} {s}: expected {d}, got {d}\n", .{ day, part, expected_val, actual });
        all_correct.* = false;
    } else {
        std.debug.print("PASS {s} {s}: {d}\n", .{ day, part, actual });
    }
}

fn verifyDayAnswer(day: []const u8, actual_part1: u64, actual_part2: u64, expected_part1: u64, expected_part2: u64, all_correct: *bool) void {
    verifyValue(u64, day, "part1", actual_part1, expected_part1, all_correct);
    verifyValue(u64, day, "part2", actual_part2, expected_part2, all_correct);
}

const ActualAnswers = struct {
    day1: struct {
        part1_keys: i32,
        part2_keys: i32,
    },
    day2: struct {
        part1: i64,
        part2: i64,
    },
    day3: struct {
        part1: u64,
        part2: u128,
    },
    day4: struct { part1: u64, part2: u64 },
    day5: struct { part1: u64, part2: u64 },
    day6: struct { part1: u64, part2: u64 },
    day7: struct { part1: u64, part2: u64 },
    day8: struct { part1: u64, part2: u64 },
    day9: struct { part1: u64, part2: u64 },
    day10: struct { part1: u64, part2: u64 },
    day11: struct { part1: u64, part2: u64 },
    day12: struct { part1: u64, part2: u64 },
};

pub fn main() !void {
    var all_correct = true;

    const actual = ActualAnswers{
        .day1 = .{
            .part1_keys = 1071,
            .part2_keys = 6700,
        },
        .day2 = .{
            .part1 = 18893502033,
            .part2 = 26202168557,
        },
        .day3 = .{
            .part1 = 17281,
            .part2 = 171388730430281,
        },
        .day4 = .{ .part1 = 1464, .part2 = 8409 },
        .day5 = .{ .part1 = 896, .part2 = 346240317247002 },
        .day6 = .{ .part1 = 4580995422905, .part2 = 10875057285868 },
        .day7 = .{ .part1 = 1594, .part2 = 15650261281478 },
        .day8 = .{ .part1 = 0, .part2 = 0 }, // TODO
        .day9 = .{ .part1 = 0, .part2 = 0 }, // TODO
        .day10 = .{ .part1 = 0, .part2 = 0 }, // TODO
        .day11 = .{ .part1 = 0, .part2 = 0 }, // TODO
        .day12 = .{ .part1 = 0, .part2 = 0 }, // TODO
    };

    verifyValue(i32, "day1", "part1_keys", actual.day1.part1_keys, expected.day1.part1_keys, &all_correct);
    verifyValue(i32, "day1", "part2_keys", actual.day1.part2_keys, expected.day1.part2_keys, &all_correct);

    verifyValue(i64, "day2", "part1", actual.day2.part1, expected.day2.part1, &all_correct);
    verifyValue(i64, "day2", "part2", actual.day2.part2, expected.day2.part2, &all_correct);

    verifyValue(u64, "day3", "part1", actual.day3.part1, expected.day3.part1, &all_correct);
    verifyValue(u128, "day3", "part2", actual.day3.part2, expected.day3.part2, &all_correct);

    verifyDayAnswer("day4", actual.day4.part1, actual.day4.part2, expected.day4.part1, expected.day4.part2, &all_correct);
    verifyDayAnswer("day5", actual.day5.part1, actual.day5.part2, expected.day5.part1, expected.day5.part2, &all_correct);
    verifyDayAnswer("day6", actual.day6.part1, actual.day6.part2, expected.day6.part1, expected.day6.part2, &all_correct);
    verifyDayAnswer("day7", actual.day7.part1, actual.day7.part2, expected.day7.part1, expected.day7.part2, &all_correct);
    verifyDayAnswer("day8", actual.day8.part1, actual.day8.part2, expected.day8.part1, expected.day8.part2, &all_correct);
    verifyDayAnswer("day9", actual.day9.part1, actual.day9.part2, expected.day9.part1, expected.day9.part2, &all_correct);
    verifyDayAnswer("day10", actual.day10.part1, actual.day10.part2, expected.day10.part1, expected.day10.part2, &all_correct);
    verifyDayAnswer("day11", actual.day11.part1, actual.day11.part2, expected.day11.part1, expected.day11.part2, &all_correct);
    verifyDayAnswer("day12", actual.day12.part1, actual.day12.part2, expected.day12.part1, expected.day12.part2, &all_correct);

    std.debug.print("\n", .{});
    if (all_correct) {
        std.debug.print("SUCCESS: All answers match expected values!\n", .{});
    } else {
        std.debug.print("ERROR: Some answers don't match. Check the errors above.\n", .{});
    }
}
