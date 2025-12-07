const std = @import("std");
const testing = std.testing;

const PART1_DIGITS: comptime_int = 2;
const PART2_DIGITS: comptime_int = 12;

// Part 1:
//
// Challenge example: "987654321111111" -> select first two batteries (9 and 8) -> joltage 98
// Challenge example: "811111111111119" -> select batteries 8 and 9 -> joltage 89
// Challenge example: "234234234234278" -> select last two batteries (7 and 8) -> joltage 78
//
// So we'll scan right-to-left, tracking the maximum digit seen so far (suffix_max).
// For each digit, form a candidate 2-digit number: digit * 10 + suffix_max
// Keep the best candidate.
//
// e.g: walkthrough for "234234234234278":
//   Start from right: suffix_max = 0
//   i=14: digit=8, suffix_max=0, candidate=80, best=80, suffix_max=8
//   i=13: digit=7, suffix_max=8, candidate=78, best=80 (78 < 80), suffix_max=8
//   i=12: digit=2, suffix_max=8, candidate=28, best=80, suffix_max=8
//   ... continue ...
//   Final: best=78 (from digits 7 and 8)
pub fn bestJoltagePart1(line: []const u8) u32 {
    const trimmed = std.mem.trim(u8, line, " \r\n\t");
    if (trimmed.len < 2) return 0;

    var best: u32 = 0;
    var suffix_max: u8 = 0; // Maximum digit seen to the right of current position

    // Scan right-to-left so we know the best digit available for the second position
    var i: usize = trimmed.len;
    while (i > 0) {
        i -= 1;
        const ch = trimmed[i];
        if (ch < '0' or ch > '9') continue;

        const digit: u8 = ch - '0';

        // If there's at least one digit to the right, we can form a 2-digit number
        if (i < trimmed.len - 1) {
            // Candidate: use current digit as tens place, best right digit as ones place
            const candidate: u32 = @as(u32, digit) * 10 + suffix_max;
            if (candidate > best) best = candidate;
        }

        // Update the maximum digit seen so far (for positions to our left)
        if (digit > suffix_max) suffix_max = digit;
    }

    return best;
}

// Part 2:
//
// e.g: "234234234234278" -> need to select 12 digits to maximize
// The answer is 434234234278 (we skip some 2s and 3s near the start to get higher digits later)
//
// So we'll use a greedy approach - for each of the 12 output positions, pick the highest
// digit available, but we must leave enough digits for the remaining positions.
// Reference: https://en.wikipedia.org/wiki/Greedy_algorithm
//
// e.g: walkthrough for "234234234234278" (15 digits, need 12):
//   Position 0: Can look at indices 0-2 (need 11 more, so can use up to index 15-11-1=3)
//               Max in [0-2] is 4 at index 2, so result[0]=4, next_start=3
//   Position 1: Can look at indices 3-4 (need 10 more)
//               Max in [3-4] is 3 at index 3, so result[1]=3, next_start=4
//   ... and so on
pub fn bestJoltagePart2(line: []const u8, target_count: usize) u128 {
    const trimmed = std.mem.trim(u8, line, " \r\n\t");
    if (trimmed.len < target_count) return 0;

    var result: u128 = 0;
    var start_pos: usize = 0;
    const digits_needed = target_count;

    var output_pos: usize = 0;
    while (output_pos < digits_needed) : (output_pos += 1) {
        // How many digits we still need after selecting this one
        const remaining_needed = digits_needed - output_pos - 1;

        // We can only consider digits from start_pos up to (len - remaining_needed)
        // because we need to leave at least 'remaining_needed' digits for the remaining positions
        // e.g: if we need 12 total and we're at position 5, we need 7 more
        //          If the line has 15 digits, we can only look at indices 0-7 (15-7-1=7)
        const search_end = trimmed.len - remaining_needed;

        var max_digit: u8 = 0;
        var max_pos: usize = start_pos;

        var i: usize = start_pos;
        while (i < search_end) : (i += 1) {
            const ch = trimmed[i];
            if (ch < '0' or ch > '9') continue;

            const digit: u8 = ch - '0';
            if (digit > max_digit) {
                max_digit = digit;
                max_pos = i;
                // Early exit: if we found 9, we can't do better, so stop searching
                if (max_digit == 9) break;
            }
        }

        // Append this digit to our result
        result = result * 10 + max_digit;
        // Next search starts right after the digit we just selected
        start_pos = max_pos + 1;
    }

    return result;
}

test "part1 max two digit examples" {
    try testing.expectEqual(@as(u32, 98), bestJoltagePart1("987654321111111"));
    try testing.expectEqual(@as(u32, 89), bestJoltagePart1("811111111111119"));
    try testing.expectEqual(@as(u32, 78), bestJoltagePart1("234234234234278"));
    try testing.expectEqual(@as(u32, 92), bestJoltagePart1("818181911112111"));
}

test "part1 totals from examples" {
    const total = bestJoltagePart1("987654321111111") +
        bestJoltagePart1("811111111111119") +
        bestJoltagePart1("234234234234278") +
        bestJoltagePart1("818181911112111");
    try testing.expectEqual(@as(u32, 357), total);
}

test "part1 edge cases" {
    try testing.expectEqual(@as(u32, 0), bestJoltagePart1(""));
    try testing.expectEqual(@as(u32, 0), bestJoltagePart1("1"));
    try testing.expectEqual(@as(u32, 12), bestJoltagePart1("12"));
    try testing.expectEqual(@as(u32, 99), bestJoltagePart1("99"));
    try testing.expectEqual(@as(u32, 99), bestJoltagePart1("999"));
}

test "part2 max twelve digit examples" {
    try testing.expectEqual(@as(u128, 987654321111), bestJoltagePart2("987654321111111", 12));
    try testing.expectEqual(@as(u128, 811111111119), bestJoltagePart2("811111111111119", 12));
    try testing.expectEqual(@as(u128, 434234234278), bestJoltagePart2("234234234234278", 12));
    try testing.expectEqual(@as(u128, 888911112111), bestJoltagePart2("818181911112111", 12));
}

test "part2 totals from examples" {
    const total = bestJoltagePart2("987654321111111", 12) +
        bestJoltagePart2("811111111111119", 12) +
        bestJoltagePart2("234234234234278", 12) +
        bestJoltagePart2("818181911112111", 12);
    try testing.expectEqual(@as(u128, 3121910778619), total);
}

test "part2 edge cases" {
    try testing.expectEqual(@as(u128, 0), bestJoltagePart2("", 12));
    try testing.expectEqual(@as(u128, 0), bestJoltagePart2("12345678901", 12)); // too short
    try testing.expectEqual(@as(u128, 123456789012), bestJoltagePart2("123456789012", 12));
    try testing.expectEqual(@as(u128, 999999999999), bestJoltagePart2("999999999999", 12));
}

test "part2 greedy selection" {
    // Input has 15 digits, we need 12, so we remove first 3 smallest digits
    const result = bestJoltagePart2("123456789012345", 12);
    try testing.expectEqual(@as(u128, 456789012345), result);
}
