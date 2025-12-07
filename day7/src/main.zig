const std = @import("std");
const day7_lib = @import("day7_lib");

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

    var lines = std.ArrayListUnmanaged([]const u8){};
    defer {
        for (lines.items) |line| {
            alloc.free(line);
        }
        lines.deinit(alloc);
    }

    var line_iter = std.mem.splitScalar(u8, contents, '\n');
    while (line_iter.next()) |line| {
        const trimmed = std.mem.trimRight(u8, line, "\r");
        if (trimmed.len > 0) {
            const line_copy = try alloc.dupe(u8, trimmed);
            try lines.append(alloc, line_copy);
        }
    }

    const result = try day7_lib.solve(lines.items, alloc);

    std.debug.print("Part 1: {d}\n", .{result.part1});
    std.debug.print("Part 2: {d}\n", .{result.part2});
}
