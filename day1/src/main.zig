const std = @import("std");
const day1_lib = @import("day1_lib");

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

    // Parsing the input - each line is a rotation like "L68" or "R48"
    // so "L68" means rotate left 68 clicks, "R48" means rotate right 48 clicks
    var move_array = try day1_lib.Dial.convert(fileContents, alloc);
    defer move_array.deinit(alloc);

    // Part 1: count how many times the dial points at 0 after each rotation completes
    // the dial is circular (0-99) and starts at position 50
    // for example: if the dial is at 11 and we do R8, it goes to 19. if we then do L19, it goes to 0 (count this!)
    var dial1 = day1_lib.Dial{};
    var result_position1: i32 = 0;
    for (move_array.items) |move| {
        result_position1 = dial1.turn(move);
        // turn() increments dial1.keys each time position becomes 0 after rotation
    }
    std.debug.print("Part 1: {d}\n", .{dial1.keys});

    // Part 2: count how many times the dial points at 0 during each rotation (not just at the end)
    // for example: if the dial is at 50 and we do R1000, we pass through 0 ten times:
    //   50 -> 51 -> ... -> 99 -> 0 -> 1 -> ... -> 49 -> 50 (back to start)
    //   count each time we hit 0 during the rotation
    var dial2 = day1_lib.Dial{};
    var result_position2: i32 = 0;
    for (move_array.items) |move| {
        result_position2 = dial2.turnPart2Correct(move);
        // turnPart2Correct() counts zeros during rotation by simulating each step
    }
    std.debug.print("Part 2: {d}\n", .{dial2.keys});
}
