const std = @import("std");
const day2_lib = @import("day2_lib");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    const cwd = std.fs.cwd();
    const file = try cwd.openFile("puzzle.txt", .{});
    defer file.close();
    const stat = try file.stat();

    const fileContents = try cwd.readFileAlloc(alloc, "puzzle.txt", stat.size);
    defer alloc.free(fileContents);

    // Input format: comma-separated ranges like "11-22,95-115,998-1012"
    // Part 1: find ids that are made of a digit sequence repeated exactly twice
    // examples of invalid ids: 11 (1 twice), 6464 (64 twice), 123123 (123 twice)
    // examples of valid ids: 12, 123, 1234, 101 (not 0101 - no leading zeros), 111 (1 three times, not exactly two)
    // for range 11-22: invalid ids are 11 and 22 (both are single digit repeated twice)
    // for range 95-115: invalid id is 99 (9 repeated twice)
    // sum all invalid ids found across all ranges
    const part1 = try day2_lib.validate(fileContents, '-', alloc, false);

    // Part 2: find ids that are made of a digit sequence repeated at least twice
    // examples: 11 (1 twice), 111 (1 three times), 1212 (12 twice), 123123123 (123 three times)
    // now 111, 121212, etc. are also invalid
    const part2 = try day2_lib.validate(fileContents, '-', alloc, true);

    std.debug.print("Part 1: {d}\n", .{part1});
    std.debug.print("Part 2: {d}\n", .{part2});
}
