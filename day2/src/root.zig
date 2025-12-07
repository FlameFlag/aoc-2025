const std = @import("std");
const testing = std.testing;

fn countDigits(num: i64) usize {
    var digits: usize = 1;
    var n = num;
    while (n >= 10) {
        n = @divTrunc(n, 10);
        digits += 1;
    }
    return digits;
}

// Part 1: Check if a number is made of exactly 2 repetitions
// e.g: from challenge:
//   - 11: "1" repeated twice ✓
//   - 22: "2" repeated twice ✓
//   - 6464: "64" repeated twice ✓
//   - 123123: "123" repeated twice ✓
//   - 111: "1" repeated three times ✗ (not exactly 2)
//   - 121212: "12" repeated three times ✗ (not exactly 2)
//
// Strategy: Split the number in half and check if both halves are identical
// e.g: 123123 has 6 digits, so we split into "123" and "123" and compare
fn isInvalidPatternNumericPart1(num: i64) bool {
    if (num < 11) return false; // Can't have 2 repetitions with less than 2 digits

    // Count how many digits the number has
    var digits: usize = 0;
    var temp = num;
    while (temp > 0) : (digits += 1) {
        temp = @divTrunc(temp, 10);
    }

    // Must have even number of digits for exactly 2 repetitions
    // e.g: 11 has 2 digits (even), 111 has 3 digits (odd)
    if (digits & 1 != 0) return false;

    const half_digits = digits >> 1; // Divide by 2 using bit shift
    // Calculate 10^half_digits to split the number
    // e.g: if half_digits=2, divisor=100, so 123123 / 100 = 1231, 123123 % 100 = 23
    // Actually wait, we want: 123123 / 100 = 1231, but we want first 3 digits...
    // Let me recalculate: for 6 digits, half=3, so divisor=10^3=1000
    // 123123 / 1000 = 123, 123123 % 1000 = 123 ✓
    const divisor = if (half_digits <= 9)
        comptime_power_10[@min(half_digits, 9)] // Use precomputed value for speed
    else
        std.math.pow(i64, 10, @as(i64, @intCast(half_digits)));

    const first_half = @divTrunc(num, divisor);
    const second_half = @mod(num, divisor);

    return first_half == second_half;
}

// Precompute powers of 10 at compile time: [1, 10, 100, 1000, 10000, ...]
// We use these constantly when splitting numbers to check patterns
// Computing them at compile time means zero runtime cost - they're just constants
// e.g: comptime_power_10[3] = 1000, which we use to split 6-digit numbers in half
const comptime_power_10 = blk: {
    var powers: [10]i64 = undefined;
    var i: usize = 0;
    while (i < 10) : (i += 1) {
        powers[i] = std.math.pow(i64, 10, @as(i64, @intCast(i)));
    }
    break :blk powers;
};

// Part 2: Check if a number has at least 2 repetitions (could be 2, 3, 4, etc.)
// e.g: from challenge:
//   - 11: "1" repeated twice ✓
//   - 111: "1" repeated three times ✓
//   - 1212: "12" repeated twice ✓
//   - 123123: "123" repeated twice ✓
//   - 123123123: "123" repeated three times ✓
//   - 1212121212: "12" repeated five times ✓
//   - 1111111: "1" repeated seven times ✓
//
// Strategy: Try different chunk sizes (1 digit, 2 digits, 3 digits, etc.)
// and see if the entire number is made by repeating that chunk
// e.g: For 121212 (6 digits):
//   - Try chunk_len=1: 6/1=6 chunks, check if all are "1" ✗ (they're "1","2","1","2","1","2")
//   - Try chunk_len=2: 6/2=3 chunks, check if all are "12" ✓ (they are!)
//   - Return true
fn isInvalidPatternNumeric(num: i64) bool {
    if (num < 11) return false;

    var digits: usize = 0;
    var temp = num;
    while (temp > 0) : (digits += 1) {
        temp = @divTrunc(temp, 10);
    }

    // Try chunk sizes from 1 digit up to half the total digits
    // e.g: for 123123123 (9 digits), try chunks of 1, 2, 3, 4 digits
    var chunk_len: usize = 1;
    while (chunk_len <= digits / 2) : (chunk_len += 1) {
        // Skip if the number of digits doesn't divide evenly by chunk size
        // e.g: 12345 (5 digits) can't be made of 2-digit chunks (5 % 2 != 0)
        if (digits % chunk_len != 0) continue;

        const chunks = digits / chunk_len; // How many chunks we'll have
        if (chunks < 2) continue; // Need at least 2 repetitions

        // Calculate divisor to extract chunks
        // e.g: chunk_len=3 means divisor=1000, so we can extract 3-digit chunks
        const divisor = if (chunk_len <= 9)
            comptime_power_10[@min(chunk_len, 9)]
        else
            std.math.pow(i64, 10, @as(i64, @intCast(chunk_len)));

        // Extract the first chunk (rightmost chunk)
        const first_chunk = @mod(num, divisor);

        // Check if all remaining chunks match the first one
        // e.g: for 123123, first_chunk=123, then check if remaining is also 123
        var remaining = @divTrunc(num, divisor);
        var chunks_checked: usize = 1;

        while (chunks_checked < chunks) : (chunks_checked += 1) {
            const current_chunk = @mod(remaining, divisor);
            if (current_chunk != first_chunk) {
                break; // Mismatch found, this chunk size doesn't work
            }
            remaining = @divTrunc(remaining, divisor);
        }

        if (chunks_checked == chunks) return true; // All chunks matched!
    }

    return false;
}

// Instead of checking every number in the range (which is O(n) and slow for big ranges),
// we generate the repeating patterns directly. This is way faster!
//
// e.g: For range 11-22, instead of checking 11, 12, 13, ..., 22,
// we directly generate: 11 (chunk=1, repeated twice), 22 (chunk=2, repeated twice)
//
// A number with exactly 2 repetitions can be written as:
//   chunk * (10^chunk_digits + 1)
// e.g: chunk=12, chunk_digits=2
//   12 * (10^2 + 1) = 12 * (100 + 1) = 12 * 101 = 1212 ✓
// e.g: chunk=123, chunk_digits=3
//   123 * (10^3 + 1) = 123 * (1000 + 1) = 123 * 1001 = 123123 ✓
//
// For part 1: Generate numbers with exactly 2 repetitions
// We try chunk sizes from 1 digit up to 10 digits
fn generateRepeatingPart1(start: i64, end: i64, allocator: std.mem.Allocator) !std.ArrayList(i64) {
    var result: std.ArrayList(i64) = .{};
    try result.ensureTotalCapacityPrecise(allocator, 1000);

    const max_digits = countDigits(end);
    const max_chunk_digits = max_digits / 2; // number is two chunks side by side

    // For each possible chunk size (1 digit, 2 digits, 3 digits, etc.)
    // e.g: chunk_digits=1 means we'll generate 11, 22, 33, ..., 99
    //          chunk_digits=2 means we'll generate 1010, 1111, 1212, ..., 9999
    var chunk_digits: usize = 1;
    while (chunk_digits <= max_chunk_digits) : (chunk_digits += 1) {
        // Calculate the range of valid chunks for this chunk size
        // e.g: chunk_digits=2 means chunks from 10 to 99
        const chunk_max = std.math.pow(i64, 10, @as(i64, @intCast(chunk_digits))) - 1;
        const chunk_min = if (chunk_digits == 1) 1 else std.math.pow(i64, 10, @as(i64, @intCast(chunk_digits - 1)));

        var chunk = chunk_min;
        while (chunk <= chunk_max) : (chunk += 1) {
            // Formula to repeat chunk twice: chunk * (10^chunk_digits + 1)
            // This works because:
            //   chunk * 10^chunk_digits shifts chunk left by chunk_digits places
            //   chunk * 1 adds chunk in the rightmost position
            //   Together: chunk || chunk (concatenation)
            // e.g: chunk=64, chunk_digits=2
            //   64 * (10^2 + 1) = 64 * 101 = 6464 ✓
            const multiplier = std.math.pow(i64, 10, @as(i64, @intCast(chunk_digits))) + 1;
            const mul_result = @mulWithOverflow(chunk, multiplier);
            if (mul_result[1] != 0) break; // larger chunks will also overflow
            const num = mul_result[0];

            // Only include numbers that fall within our target range
            if (num < start) continue;
            if (num > end) break; // Since chunks are in order, we can break early

            try result.append(allocator, num);
        }
    }

    return result;
}

// Generate repeating patterns for part 2 (at least 2 repetitions)
//
// The challenge: A number like 1111 could be generated multiple ways:
//   - chunk=1 with 4 repetitions: 1 * (1000 + 100 + 10 + 1) = 1111
//   - chunk=11 with 2 repetitions: 11 * (100 + 1) = 1111
// So we need a hashmap to deduplicate numbers that can be generated multiple ways
//
// Formula for repeating a chunk N times:
//   chunk * (10^(chunk_digits*(N-1)) + 10^(chunk_digits*(N-2)) + ... + 10^0)
// e.g: chunk=12, chunk_digits=2, reps=3
//   multiplier = 10^(2*2) + 10^(2*1) + 10^(2*0) = 10000 + 100 + 1 = 10101
//   result = 12 * 10101 = 121212 ✓
// e.g: chunk=1, chunk_digits=1, reps=7
//   multiplier = 10^6 + 10^5 + 10^4 + 10^3 + 10^2 + 10^1 + 10^0 = 1111111
//   result = 1 * 1111111 = 1111111 ✓
fn generateRepeatingPart2(start: i64, end: i64, allocator: std.mem.Allocator) !std.ArrayList(i64) {
    var result: std.ArrayList(i64) = .{};
    var seen = std.AutoHashMap(i64, void).init(allocator);
    defer seen.deinit();
    try result.ensureTotalCapacityPrecise(allocator, 10000);

    const max_digits = countDigits(end);

    // Try different chunk sizes (1 digit, 2 digits, etc.)
    var chunk_digits: usize = 1;
    while (chunk_digits <= max_digits) : (chunk_digits += 1) {
        const chunk_max = std.math.pow(i64, 10, @as(i64, @intCast(chunk_digits))) - 1;
        const chunk_min = if (chunk_digits == 1) 1 else std.math.pow(i64, 10, @as(i64, @intCast(chunk_digits - 1)));

        // Try different repetition counts (2, 3, 4, etc.)
        // Limit total digits to 20 to avoid generating huge numbers
        var reps: usize = 2;
        while (reps * chunk_digits <= max_digits) : (reps += 1) {
            // Build the multiplier that will repeat the chunk N times
            // For chunk=12 with 3 reps: we need 12 * (10000 + 100 + 1) = 121212
            // The multiplier is: 10^(2*2) + 10^(2*1) + 10^(2*0) = 10000 + 100 + 1 = 10101
            var multiplier: i64 = 0;
            var i: usize = 0;
            while (i < reps) : (i += 1) {
                // Each term shifts the chunk left by chunk_digits * i positions
                multiplier += std.math.pow(i64, 10, @as(i64, @intCast(chunk_digits * i)));
            }

            var chunk = chunk_min;
            while (chunk <= chunk_max) : (chunk += 1) {
                const mul_result = @mulWithOverflow(chunk, multiplier);
                if (mul_result[1] != 0) break; // larger chunks will also overflow
                const num = mul_result[0];

                if (num < start) continue;
                if (num > end) break;

                // Deduplicate: same number might be generated by different (chunk, reps) combinations
                // e.g: 1111 can be chunk=1 with 4 reps OR chunk=11 with 2 reps
                if (!seen.contains(num)) {
                    try seen.put(num, {});
                    try result.append(allocator, num);
                }
            }
        }
    }

    return result;
}

pub fn isInvalidPatternPart1(s: []const u8) bool {
    if (s.len % 2 != 0) return false;
    const chunk_len = s.len / 2;
    const first_half = s[0..chunk_len];
    const second_half = s[chunk_len..];
    return std.mem.eql(u8, first_half, second_half);
}

pub fn isInvalidPattern(s: []const u8) bool {
    var chunk_len: usize = 1;
    while (chunk_len <= s.len / 2) : (chunk_len += 1) {
        if (s.len % chunk_len != 0) continue;
        const pattern = s[0..chunk_len];
        var match = true;
        var i: usize = chunk_len;
        while (i < s.len) : (i += chunk_len) {
            const current_chunk = s[i .. i + chunk_len];
            if (!std.mem.eql(u8, pattern, current_chunk)) {
                match = false;
                break;
            }
        }
        if (match) return true;
    }
    return false;
}

pub fn validate(file: []const u8, seperator: u8, allocator: std.mem.Allocator, comptime use_part2: bool) !i64 {
    var split = std.mem.splitScalar(u8, file, ',');
    var seen_invalid_numbers = std.AutoHashMap(i64, void).init(allocator);
    defer seen_invalid_numbers.deinit();

    while (split.next()) |item| {
        const clean_item = std.mem.trim(u8, item, " \n\r");
        if (clean_item.len == 0) continue;

        var split_seperator = std.mem.splitScalar(u8, clean_item, seperator);
        const left_side = split_seperator.next() orelse continue;
        const right_side = split_seperator.next() orelse continue;

        const start = std.fmt.parseInt(i64, left_side, 10) catch continue;
        const end = std.fmt.parseInt(i64, right_side, 10) catch continue;

        if (use_part2) {
            var repeating_nums = try generateRepeatingPart2(start, end, allocator);
            defer repeating_nums.deinit(allocator);
            for (repeating_nums.items) |num| {
                try seen_invalid_numbers.put(num, {});
            }
        } else {
            var repeating_nums = try generateRepeatingPart1(start, end, allocator);
            defer repeating_nums.deinit(allocator);
            for (repeating_nums.items) |num| {
                try seen_invalid_numbers.put(num, {});
            }
        }
    }

    var total_sum: i64 = 0;
    var iterator = seen_invalid_numbers.keyIterator();
    while (iterator.next()) |key_ptr| {
        total_sum += key_ptr.*;
    }

    return total_sum;
}

test "part1 detects exactly two repetitions" {
    try testing.expect(isInvalidPatternPart1("11"));
    try testing.expect(isInvalidPatternPart1("6464"));
    try testing.expect(isInvalidPatternPart1("123123"));
    try testing.expect(!isInvalidPatternPart1("111"));
    try testing.expect(!isInvalidPatternPart1("121212"));
}

test "part2 detects at least two repetitions" {
    try testing.expect(isInvalidPattern("11"));
    try testing.expect(isInvalidPattern("111"));
    try testing.expect(isInvalidPattern("1212"));
    try testing.expect(isInvalidPattern("123123"));
    try testing.expect(isInvalidPattern("121212"));
    try testing.expect(isInvalidPattern("12341234"));
}

test "rejects non repeating patterns" {
    try testing.expect(!isInvalidPattern("1"));
    try testing.expect(!isInvalidPattern("12"));
    try testing.expect(!isInvalidPattern("123"));
    try testing.expect(!isInvalidPattern("1234"));
    try testing.expect(!isInvalidPattern("12345"));
}

test "handles single digit repeats" {
    try testing.expect(isInvalidPattern("222"));
    try testing.expect(isInvalidPattern("3333"));
    try testing.expect(isInvalidPattern("999999"));
}

test "validate sums invalid numbers" {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();
    const input = "11-13";
    const result = try validate(input, '-', alloc, false);
    try testing.expectEqual(@as(i64, 11), result);
}

test "validate handles multiple ranges" {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();
    const input = "11-12,22-23";
    const result = try validate(input, '-', alloc, false);
    try testing.expectEqual(@as(i64, 33), result);
}

test "validate deduplicates across ranges" {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();
    const input = "11-11,11-11";
    const result = try validate(input, '-', alloc, false);
    try testing.expectEqual(@as(i64, 11), result);
}

test "validate handles empty input" {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();
    const input = "";
    const result = try validate(input, '-', alloc, false);
    try testing.expectEqual(@as(i64, 0), result);
}
