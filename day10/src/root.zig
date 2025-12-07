const std = @import("std");
const testing = std.testing;

pub fn noop() void {}

test "placeholder" {
    noop();
    try testing.expect(true);
}
