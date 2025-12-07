const std = @import("std");
const day3_lib = @import("day3_lib");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    const cwd = std.fs.cwd();
    const file = try cwd.openFile("puzzle.txt", .{});
    defer file.close();
    const stat = try file.stat();

    const contents = try cwd.readFileAlloc(alloc, "puzzle.txt", stat.size);
    defer alloc.free(contents);

    // Part 1: find the maximum 2-digit joltage from each battery bank
    // each line is a bank of batteries labeled 1-9
    // select exactly 2 batteries to form the largest 2-digit number
    // example: "987654321111111" -> select positions 0 and 1 (digits 9 and 8) -> joltage 98
    // example: "811111111111119" -> select positions 0 and last (digits 8 and 9) -> joltage 89
    // algorithm: scan right-to-left, tracking max digit seen so far (suffix_max)
    //   for each digit, form candidate = digit*10 + suffix_max, keeping the best candidate
    var total_part1: u64 = 0;
    var lines_part1 = std.mem.splitScalar(u8, contents, '\n');
    while (lines_part1.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len < 2) continue; // need at least 2 digits for a 2-digit number
        total_part1 += day3_lib.bestJoltagePart1(trimmed);
    }
    std.debug.print("Part 1: {d}\n", .{total_part1});

    // Part 2: find the maximum 12-digit joltage from each battery bank
    // same concept but select exactly 12 batteries
    // example: "987654321111111" -> select first 12 digits -> 987654321111
    // example: "234234234234278" -> skip some digits to maximize
    //   use greedy: for each of 12 positions, pick the max digit available
    //   while making sure we can still fill the remaining positions
    // algorithm: for each output position (0 to 11):
    //   - find max digit in available range (must leave enough digits for remaining positions)
    //   - add that digit to result, then move search start past the selected position
    const TARGET_DIGITS: comptime_int = 12;
    var total_part2: u128 = 0;
    var lines_part2 = std.mem.splitScalar(u8, contents, '\n');
    while (lines_part2.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len < TARGET_DIGITS) continue; // need at least 12 digits for a 12-digit number
        total_part2 += day3_lib.bestJoltagePart2(trimmed, TARGET_DIGITS);
    }
    std.debug.print("Part 2: {d}\n", .{total_part2});
}
