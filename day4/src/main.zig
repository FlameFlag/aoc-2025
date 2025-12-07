const std = @import("std");

// Part 1:
// The challenge says "fewer than four rolls of paper in the eight adjacent positions"
// So a roll with 0, 1, 2, or 3 neighbors is accessible
// A roll with 4 or more neighbors is NOT accessible
const MIN_NEIGHBORS_FOR_ACCESS: comptime_int = 4;

// The 8 directions around a cell (including diagonals)
// These are the offsets to check: top-left, top, top-right, left, right, bottom-left, bottom, bottom-right
// e.g: For cell at (x,y), we check (x-1,y-1), (x,y-1), (x+1,y-1), etc.
const NEIGHBOR_OFFSETS: [8][2]i32 = .{
    .{ -1, -1 }, .{ 0, -1 }, .{ 1, -1 },
    .{ -1, 0 },              .{ 1, 0 },
    .{ -1, 1 },  .{ 0, 1 },  .{ 1, 1 },
};

// Part 1:
//
// e.g: grid:
//   ..@@.@@@@.
//   @@@.@.@.@@
//   ...
// The '@' at position (0,2) has 4 neighbors, so it's NOT accessible
// The '@' at position (0,3) has 4 neighbors, so it's NOT accessible
// Only rolls with < 4 neighbors are accessible
//
// So we'll build a boolean grid where true = roll exists, false = empty
// Then for each roll, count its 8 neighbors (including diagonals)
fn countAccessible(lines: []const []const u8, allocator: std.mem.Allocator) !u64 {
    if (lines.len == 0) return 0;

    var width: usize = 0;
    for (lines) |line| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len > width) {
            width = trimmed.len;
        }
    }
    if (width == 0) return 0;

    const height = lines.len;
    // Build a boolean grid so we can quickly check if a cell has a roll
    const grid = try allocator.alloc(bool, width * height);
    defer allocator.free(grid);
    @memset(grid, false);

    // Mark all '@' positions in the grid
    for (lines, 0..) |line, y| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len == 0) continue;
        for (trimmed, 0..) |ch, x| {
            if (ch == '@') {
                grid[y * width + x] = true;
            }
        }
    }

    var accessible: u64 = 0;
    // Count neighbors for each roll
    for (lines, 0..) |line, y| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len == 0) continue;
        for (trimmed, 0..) |ch, x| {
            if (ch != '@') continue;

            // Count how many of the 8 adjacent cells contain a roll
            // e.g: For cell at (2,1), we check:
            //   (1,0), (2,0), (3,0)  <- top row
            //   (1,1), (3,1)         <- same row (left and right)
            //   (1,2), (2,2), (3,2)  <- bottom row
            var neighbors: u8 = 0;
            // Use 'inline' to unroll the loop at compile time - the compiler generates
            // 8 separate blocks of code instead of a loop, which is faster
            inline for (NEIGHBOR_OFFSETS) |offset| {
                const nx = @as(i32, @intCast(x)) + offset[0];
                const ny = @as(i32, @intCast(y)) + offset[1];
                // Combine bounds checks: check both x and y in one if statement
                // This is faster than separate checks because of branch prediction
                if (nx >= 0 and ny >= 0) {
                    const ux = @as(usize, @intCast(nx));
                    const uy = @as(usize, @intCast(ny));
                    if (uy < height and ux < width) {
                        // @intFromBool converts true->1, false->0 without a branch
                        // This is faster than: if (grid[...]) neighbors += 1;
                        neighbors += @intFromBool(grid[uy * width + ux]);
                    }
                }
            }

            if (neighbors < MIN_NEIGHBORS_FOR_ACCESS) {
                accessible += 1;
            }
        }
    }

    return accessible;
}

// Part 2:
//
// The challenge: Once a roll is removed, its neighbors might now have fewer neighbors,
// making them accessible. So we need to keep checking and removing in rounds.
//
// e.g: progression:
//   Initial: 13 rolls accessible, remove them
//   Round 2: 12 more become accessible (because their neighbors were removed), remove them
//   Round 3: 7 more become accessible, remove them
//   ... continue until no more can be removed
//   Total removed: 43 rolls
//
// So instead of checking the entire grid every round (slow!),
// we only check cells that might have changed: neighbors of removed cells.
// This is a huge optimization - we go from O(grid_size) per round to O(removed_count) per round.
pub fn countTotalRemovable(lines: []const []const u8, allocator: std.mem.Allocator) !u64 {
    if (lines.len == 0) return 0;

    var width: usize = 0;
    for (lines) |line| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len > width) {
            width = trimmed.len;
        }
    }
    if (width == 0) return 0;

    const height = lines.len;
    // Mutable grid - we'll set cells to false as we remove rolls
    var grid = try allocator.alloc(bool, width * height);
    defer allocator.free(grid);
    @memset(grid, false);

    for (lines, 0..) |line, y| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len == 0) continue;
        for (trimmed, 0..) |ch, x| {
            if (ch == '@') {
                grid[y * width + x] = true;
            }
        }
    }

    var total_removed: u64 = 0;
    
    // Optimization: Only check cells that might have changed accessibility
    // When we remove a roll, only its neighbors could potentially become accessible
    // So we maintain a list of cells to check, starting with all rolls, then
    // only adding neighbors of removed cells for the next round
    var to_check = std.ArrayListUnmanaged(usize){};
    defer to_check.deinit(allocator);
    // Track which cells we've already checked this round to avoid duplicates
    var checked_this_iter = std.AutoHashMap(usize, void).init(allocator);
    defer checked_this_iter.deinit();
    
    // Initialize: add all rolls to the check list
    var y: usize = 0;
    while (y < height) : (y += 1) {
        var x: usize = 0;
        while (x < width) : (x += 1) {
            if (grid[y * width + x]) {
                try to_check.append(allocator, y * width + x);
            }
        }
    }

    while (to_check.items.len > 0) {
        var to_remove = std.ArrayListUnmanaged(usize){};
        defer to_remove.deinit(allocator);
        checked_this_iter.clearRetainingCapacity();

        for (to_check.items) |pos| {
            if (checked_this_iter.contains(pos)) continue;
            if (!grid[pos]) continue;
            
            checked_this_iter.put(pos, {}) catch unreachable;
            
            const px = pos % width;
            const py = pos / width;

            var neighbors: u8 = 0;
            inline for (NEIGHBOR_OFFSETS) |offset| {
                const nx = @as(i32, @intCast(px)) + offset[0];
                const ny = @as(i32, @intCast(py)) + offset[1];
                if (nx >= 0 and ny >= 0) {
                    const ux = @as(usize, @intCast(nx));
                    const uy = @as(usize, @intCast(ny));
                    if (uy < height and ux < width) {
                        neighbors += @intFromBool(grid[uy * width + ux]);
                    }
                }
            }

            if (neighbors < MIN_NEIGHBORS_FOR_ACCESS) {
                try to_remove.append(allocator, pos);
            }
        }

        if (to_remove.items.len == 0) break;

        // Remove the accessible rolls and mark their neighbors for next iteration
        to_check.clearRetainingCapacity();
        var neighbors_to_check = std.AutoHashMap(usize, void).init(allocator);
        defer neighbors_to_check.deinit();

        for (to_remove.items) |pos| {
            if (grid[pos]) {
                grid[pos] = false;
                total_removed += 1;

                const px = pos % width;
                const py = pos / width;

                // When we remove a roll, its neighbors might now have fewer neighbors
                // e.g: A roll had 5 neighbors, so it wasn't accessible.
                //          We remove one of its neighbors.
                //          Now it has 4 neighbors, still not accessible.
                //          We remove another neighbor.
                //          Now it has 3 neighbors - it becomes accessible!
                // So we add all neighbors of removed cells to check next round
                inline for (NEIGHBOR_OFFSETS) |offset| {
                    const nx = @as(i32, @intCast(px)) + offset[0];
                    const ny = @as(i32, @intCast(py)) + offset[1];
                    if (nx >= 0 and ny >= 0) {
                        const ux = @as(usize, @intCast(nx));
                        const uy = @as(usize, @intCast(ny));
                        if (uy < height and ux < width) {
                            const neighbor_pos = uy * width + ux;
                            if (grid[neighbor_pos] and !neighbors_to_check.contains(neighbor_pos)) {
                                try neighbors_to_check.put(neighbor_pos, {});
                            }
                        }
                    }
                }
            }
        }

        // Add the neighbors to check next time
        var iter = neighbors_to_check.keyIterator();
        while (iter.next()) |key_ptr| {
            try to_check.append(allocator, key_ptr.*);
        }
    }

    return total_removed;
}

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

    var line_list = std.ArrayListUnmanaged([]const u8){};
    defer line_list.deinit(alloc);

    var it = std.mem.splitScalar(u8, contents, '\n');
    while (it.next()) |line| {
        try line_list.append(alloc, line);
    }

    const lines_slice = line_list.items;
    const part1 = try countAccessible(lines_slice, alloc);
    const part2 = try countTotalRemovable(lines_slice, alloc);
    std.debug.print("Part 1: {d}\n", .{part1});
    std.debug.print("Part 2: {d}\n", .{part2});
}
