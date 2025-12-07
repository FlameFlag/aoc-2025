const std = @import("std");
const testing = std.testing;

pub const Solution = struct {
    part1: u64,
    part2: u64,
};

pub fn solve(lines: []const []const u8, allocator: std.mem.Allocator) !Solution {
    if (lines.len == 0) {
        return Solution{ .part1 = 0, .part2 = 0 };
    }

    const max_width = blk: {
        var max: usize = 0;
        for (lines) |line| {
            if (line.len > max) max = line.len;
        }
        break :blk max;
    };

    // Part 1:
    //
    // e.g:
    //   123 328  51 64
    //    45 64  387 23
    //     6 98  215 314
    //   *   +   *   +
    //
    // Problems are separated by blank columns (all spaces).
    // Within each problem, numbers are arranged vertically.
    // The operator is at the bottom row.
    //
    // Problem 1: 123 * 45 * 6 = 33210
    // Problem 2: 328 + 64 + 98 = 490
    // Problem 3: 51 * 387 * 215 = 4243455
    // Problem 4: 64 + 23 + 314 = 401
    // Grand total: 33210 + 490 + 4243455 + 401 = 4277556
    var total_part1: u64 = 0;
    var col: usize = 0;

    while (col < max_width) {
        // Check if this column is completely blank (all spaces or empty)
        // Blank columns separate problems
        var all_spaces = true;
        for (lines) |line| {
            if (col < line.len and line[col] != ' ') {
                all_spaces = false;
                break;
            }
        }

        if (all_spaces) {
            col += 1;
            continue;
        }

        // Find where this problem ends (next blank column)
        // e.g: If col=0 and we find blank at col=4, then problem spans columns 0-3
        var problem_end = col;
        while (problem_end < max_width) {
            var is_blank = true;
            for (lines) |line| {
                if (problem_end < line.len and line[problem_end] != ' ') {
                    is_blank = false;
                    break;
                }
            }
            if (is_blank) break;
            problem_end += 1;
        }

        // Parse all numbers and the operator from this problem
        // e.g: For problem "123 * 45 * 6":
        //   Row 0: "123" -> parse as 123
        //   Row 1: " 45" -> parse as 45
        //   Row 2: "  6" -> parse as 6
        //   Row 3: "  *" -> operator is '*'
        var numbers = std.ArrayListUnmanaged(u64){};
        defer numbers.deinit(allocator);
        try numbers.ensureTotalCapacity(allocator, 20);

        var op: ?u8 = null;

        for (lines) |line| {
            const start = col;
            const end = @min(problem_end, line.len);
            if (start >= end) continue;

            // Extract the slice for this row within the problem's column range
            const row_slice = line[start..end];
            const trimmed = std.mem.trim(u8, row_slice, " ");
            if (trimmed.len == 0) continue;

            // Check if this is the operator (single character: + or *)
            if (trimmed.len == 1 and (trimmed[0] == '+' or trimmed[0] == '*')) {
                op = trimmed[0];
            } else {
                // Otherwise, it's a number
                if (std.fmt.parseInt(u64, trimmed, 10)) |num| {
                    try numbers.append(allocator, num);
                } else |_| {}
            }
        }

        // Calculate the result: apply operator to all numbers
        // e.g: numbers=[123, 45, 6], op='*'
        //   result = 123
        //   result = 123 * 45 = 5535
        //   result = 5535 * 6 = 33210 ✓
        if (numbers.items.len > 0 and op != null) {
            var result: u64 = numbers.items[0];
            for (numbers.items[1..]) |num| {
                if (op.? == '+') {
                    result += num;
                } else if (op.? == '*') {
                    result *= num;
                }
            }
            total_part1 += result;
        }

        col = problem_end;
    }

    // Part 2:
    //
    // Challenge example:
    //   123 328  51 64
    //    45 64  387 23
    //     6 98  215 314
    //   *   +   *   +
    //
    // Reading right-to-left, column by column:
    //   Rightmost column: 4, 3, 1 (top to bottom) = number 431
    //   Next column: 6, 2, 2 (top to bottom) = number 622
    //   ... etc
    //
    // The rightmost problem: 4 + 431 + 623 = 1058
    // (We read digits top-to-bottom in each column, then combine columns right-to-left)
    var total_part2: u64 = 0;
    col = 0;

    while (col < max_width) {
        var all_spaces = true;
        for (lines) |line| {
            if (col < line.len and line[col] != ' ') {
                all_spaces = false;
                break;
            }
        }

        if (all_spaces) {
            col += 1;
            continue;
        }

        // find the end of this problem (next blank column)
        var problem_end = col;
        while (problem_end < max_width) {
            var is_blank = true;
            for (lines) |line| {
                if (problem_end < line.len and line[problem_end] != ' ') {
                    is_blank = false;
                    break;
                }
            }
            if (is_blank) break;
            problem_end += 1;
        }

        // Find the operator (at the bottom row)
        var op_part2: ?u8 = null;
        const last_line_idx = lines.len - 1;
        if (last_line_idx >= 0) {
            const last_line = lines[last_line_idx];
            var op_col: usize = col;
            while (op_col < problem_end and op_col < last_line.len) {
                const ch = last_line[op_col];
                if (ch == '+' or ch == '*') {
                    op_part2 = ch;
                    break;
                }
                op_col += 1;
            }
        }

        if (op_part2 == null) {
            col = problem_end;
            continue;
        }

        // Read numbers from columns, going right-to-left
        var numbers_part2 = std.ArrayListUnmanaged(u64){};
        defer numbers_part2.deinit(allocator);

        var problem_col = problem_end;
        while (problem_col > col) {
            problem_col -= 1;

            // Check if this column has any digits (skip the operator row at the bottom)
            var has_digits = false;
            var i: usize = 0;
            while (i < lines.len - 1) : (i += 1) {
                const line = lines[i];
                if (problem_col < line.len) {
                    const ch = line[problem_col];
                    if (ch >= '0' and ch <= '9') {
                        has_digits = true;
                        break;
                    }
                }
            }

            if (!has_digits) continue;

            // Read digits top-to-bottom from this column
            var digit_buf: [32]u8 = undefined;
            var digit_count: usize = 0;

            i = 0;
            while (i < lines.len - 1) : (i += 1) {
                const line = lines[i];
                if (problem_col < line.len) {
                    const ch = line[problem_col];
                    if (ch >= '0' and ch <= '9') {
                        if (digit_count < digit_buf.len) {
                            digit_buf[digit_count] = ch;
                            digit_count += 1;
                        }
                    }
                }
            }

            // Parse digits directly from the buffer instead of converting to string first
            // This avoids allocating a string and is faster
            // e.g: digit_buf = ['4', '3', '1'], digit_count = 3
            //   num = 0
            //   num = 0*10 + 4 = 4
            //   num = 4*10 + 3 = 43
            //   num = 43*10 + 1 = 431 ✓
            if (digit_count > 0) {
                var num: u64 = 0;
                var j: usize = 0;
                while (j < digit_count) : (j += 1) {
                    num = num * 10 + (digit_buf[j] - '0');
                }
                try numbers_part2.append(allocator, num);
            }
        }

        // We collected numbers right-to-left, but need to process left-to-right
        std.mem.reverse(u64, numbers_part2.items);
        if (numbers_part2.items.len > 0 and op_part2 != null) {
            var result: u64 = numbers_part2.items[0];
            for (numbers_part2.items[1..]) |num| {
                if (op_part2.? == '+') {
                    result += num;
                } else if (op_part2.? == '*') {
                    result *= num;
                }
            }
            total_part2 += result;
        }

        col = problem_end;
    }

    return Solution{
        .part1 = total_part1,
        .part2 = total_part2,
    };
}

test "day6 part1 example" {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    // Example from challenge:
    //   123 328  51 64
    //    45 64  387 23
    //     6 98  215 314
    //   *   +   *   +
    //
    // Problems:
    //   123 * 45 * 6 = 33210
    //   328 + 64 + 98 = 490
    //   51 * 387 * 215 = 4243455
    //   64 + 23 + 314 = 401
    // Grand total: 33210 + 490 + 4243455 + 401 = 4277556
    const input = [_][]const u8{
        "123 328  51 64 ",
        " 45 64  387 23 ",
        "  6 98  215 314",
        "*   +   *   +  ",
    };

    const result = try solve(&input, alloc);
    try testing.expectEqual(@as(u64, 4277556), result.part1);
}

test "day6 part2 example" {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    // Example from challenge (reading right-to-left):
    // The rightmost problem: 4 + 431 + 623 = 1058
    // The second problem: 175 * 581 * 32 = 3253600
    // The third problem: 8 + 248 + 369 = 625
    // The leftmost problem: 356 * 24 * 1 = 8544
    // Grand total: 1058 + 3253600 + 625 + 8544 = 3263827
    const input = [_][]const u8{
        "123 328  51 64 ",
        " 45 64  387 23 ",
        "  6 98  215 314",
        "*   +   *   +  ",
    };

    const result = try solve(&input, alloc);
    try testing.expectEqual(@as(u64, 3263827), result.part2);
}
