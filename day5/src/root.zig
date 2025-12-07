const std = @import("std");
const testing = std.testing;

// Ranges that are adjacent should be merged
// e.g: range 3-5 and range 6-10 are adjacent (5+1=6), so they should merge to 3-10
// This makes it easier to count unique IDs later
const RANGE_OVERLAP_THRESHOLD: comptime_int = 1;

pub const Range = struct {
    start: i64,
    end: i64,
};

pub fn parseRange(line: []const u8) !?Range {
    const trimmed = std.mem.trim(u8, line, " \r\n\t");
    if (trimmed.len == 0) return null;

    const dash = std.mem.indexOfScalar(u8, trimmed, '-') orelse return null;
    const left = trimmed[0..dash];
    const right = trimmed[dash + 1 ..];

    const start = try std.fmt.parseInt(i64, left, 10);
    const end = try std.fmt.parseInt(i64, right, 10);
    return Range{ .start = start, .end = end };
}

// Merge overlapping and adjacent ranges into non-overlapping sorted ranges
//
// Challenge example: ranges [3-5, 10-14, 16-20, 12-18]
//   - 12-18 overlaps with both 10-14 and 16-20
//   - After merging: [3-5, 10-20] (10-14 and 16-20 and 12-18 all merge together)
//
// Why merge? So we can use binary search to quickly check if an ID is in any range.
// Without merging, we'd have to check every range for each ID (O(n*m)).
// With merging, we can binary search the merged ranges (O(m*log(n))).
// Reference: https://www.geeksforgeeks.org/dsa/merging-intervals/
pub fn mergeRanges(ranges: []const Range, allocator: std.mem.Allocator) !std.ArrayList(Range) {
    var sorted_ranges = try std.ArrayList(Range).initCapacity(allocator, ranges.len);
    for (ranges) |r| {
        try sorted_ranges.append(allocator, r);
    }

    const RangeSorter = struct {
        pub fn lessThan(ctx: void, a: Range, b: Range) bool {
            _ = ctx;
            return a.start < b.start;
        }
    };
    std.mem.sort(Range, sorted_ranges.items, {}, RangeSorter.lessThan);

    var merged = try std.ArrayList(Range).initCapacity(allocator, sorted_ranges.items.len);
    if (sorted_ranges.items.len == 0) {
        sorted_ranges.deinit(allocator);
        return merged;
    }

    var current = sorted_ranges.items[0];
    for (sorted_ranges.items[1..]) |r| {
        if (r.start <= current.end + RANGE_OVERLAP_THRESHOLD) {
            // They overlap or touch, so merge them
            if (r.end > current.end) {
                current.end = r.end;
            }
        } else {
            // No overlap, save current and start a new one
            try merged.append(allocator, current);
            current = r;
        }
    }
    try merged.append(allocator, current);

    sorted_ranges.deinit(allocator);
    return merged;
}

// Binary search to check if an ID falls within any of the merged ranges
// Since merged ranges are sorted and non-overlapping, we can use binary search
//
// e.g: merged_ranges = [3-5, 10-20, 25-30], id = 15
//   mid = 1, range[1] = 10-20
//   15 >= 10 and 15 <= 20, so return true ✓
//
// e.g: merged_ranges = [3-5, 10-20, 25-30], id = 22
//   mid = 1, range[1] = 10-20
//   22 > 20, so search right half
//   mid = 2, range[2] = 25-30
//   22 < 25, so search left half
//   left >= right, so return false ✗
//
// This is O(log n) instead of O(n) linear search - much faster for many IDs!
// Reference: https://cp-algorithms.com/num_methods/binary_search.html
pub fn isFreshInMergedRanges(id: i64, merged_ranges: []const Range) bool {
    if (merged_ranges.len == 0) return false;

    var left: usize = 0;
    var right: usize = merged_ranges.len;

    while (left < right) {
        const mid = left + ((right - left) >> 1); // Bit shift for division by 2 (faster)
        const r = merged_ranges[mid];

        if (id < r.start) {
            // ID is before this range, search left half
            right = mid;
        } else if (id > r.end) {
            // ID is after this range, search right half
            left = mid + 1;
        } else {
            // ID is within this range!
            return true;
        }
    }

    return false;
}

// Part 2:
//
// e.g: ranges [3-5, 10-14, 16-20, 12-18]
//   Fresh IDs: 3,4,5,10,11,12,13,14,15,16,17,18,19,20 = 14 unique IDs
//   Note: 12-18 overlaps with 10-14 and 16-20, but we only count each ID once
//
// Naive approach: Iterate through every possible ID and check if it's in a range
//   Problem: If ranges are like 1-1000000000, we'd check a billion IDs! Way too slow.
//
// Smart approach: Merge overlapping ranges, then sum their sizes
//   After merging: [3-5, 10-20] (size 3 + size 11 = 14) ✓
//   This is O(n log n) for sorting + O(n) for merging = much faster!
pub fn countAllFreshIds(ranges: []const Range, allocator: std.mem.Allocator) !u64 {
    var sorted_ranges = try std.ArrayList(Range).initCapacity(allocator, ranges.len);
    defer sorted_ranges.deinit(allocator);
    for (ranges) |r| {
        try sorted_ranges.append(allocator, r);
    }

    const RangeSorter = struct {
        pub fn lessThan(ctx: void, a: Range, b: Range) bool {
            _ = ctx;
            return a.start < b.start;
        }
    };
    std.mem.sort(Range, sorted_ranges.items, {}, RangeSorter.lessThan);

    if (sorted_ranges.items.len == 0) return 0;

    var total: u64 = 0;
    var current_start = sorted_ranges.items[0].start;
    var current_end = sorted_ranges.items[0].end;

    for (sorted_ranges.items[1..]) |r| {
        if (r.start <= current_end + RANGE_OVERLAP_THRESHOLD) {
            if (r.end > current_end) {
                current_end = r.end;
            }
        } else {
            total += @as(u64, @intCast(current_end - current_start + 1));
            current_start = r.start;
            current_end = r.end;
        }
    }

    total += @as(u64, @intCast(current_end - current_start + 1));

    return total;
}

pub const Solution = struct {
    part1: u64,
    part2: u64,
};

pub fn solve(contents: []const u8, allocator: std.mem.Allocator) !Solution {
    var parts = std.mem.splitSequence(u8, contents, "\n\n");
    const ranges_raw = parts.next() orelse "";
    const ids_raw = parts.next() orelse "";

    var ranges = std.ArrayListUnmanaged(Range){};
    defer ranges.deinit(allocator);

    var range_lines = std.mem.splitAny(u8, ranges_raw, "\n\r");
    while (range_lines.next()) |line| {
        if (try parseRange(line)) |r| {
            try ranges.append(allocator, r);
        }
    }

    // Merge ranges first so we can binary search instead of checking every range
    var merged_ranges = try mergeRanges(ranges.items, allocator);
    defer merged_ranges.deinit(allocator);

    var fresh_count: u64 = 0;
    var id_lines = std.mem.splitAny(u8, ids_raw, "\n\r");
    while (id_lines.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len == 0) continue;
        const id = std.fmt.parseInt(i64, trimmed, 10) catch continue;
        if (isFreshInMergedRanges(id, merged_ranges.items)) {
            fresh_count += 1;
        }
    }

    const total_fresh_ids = try countAllFreshIds(ranges.items, allocator);

    return Solution{
        .part1 = fresh_count,
        .part2 = total_fresh_ids,
    };
}

test "day5 part1 example" {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    // Example from challenge:
    // Ranges: 3-5, 10-14, 16-20, 12-18
    // IDs: 1, 5, 8, 11, 17, 32
    // Expected: 3 fresh IDs (5, 11, 17)
    const input =
        \\3-5
        \\10-14
        \\16-20
        \\12-18
        \\
        \\1
        \\5
        \\8
        \\11
        \\17
        \\32
    ;

    const result = try solve(input, alloc);
    try testing.expectEqual(@as(u64, 3), result.part1);
}

test "day5 part2 example" {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    // Example from challenge:
    // Ranges: 3-5, 10-14, 16-20, 12-18
    // Expected: 14 total fresh IDs (3,4,5,10,11,12,13,14,15,16,17,18,19,20)
    const input =
        \\3-5
        \\10-14
        \\16-20
        \\12-18
        \\
        \\1
        \\5
        \\8
        \\11
        \\17
        \\32
    ;

    const result = try solve(input, alloc);
    try testing.expectEqual(@as(u64, 14), result.part2);
}
