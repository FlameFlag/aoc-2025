const std = @import("std");
const day10_lib = @import("day10_lib");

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

    // TODO: Implement day 10 solution
    const part1: u64 = 0;
    const part2: u64 = 0;

    std.debug.print("Part 1: {d}\n", .{part1});
    std.debug.print("Part 2: {d}\n", .{part2});
}
