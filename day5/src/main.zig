const std = @import("std");
const day5_lib = @import("day5_lib");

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

    const result = try day5_lib.solve(contents, alloc);

    std.debug.print("Part 1: {d}\n", .{result.part1});
    std.debug.print("Part 2: {d}\n", .{result.part2});
}
