const std = @import("std");

pub const sample_rate: u32 = @import("apu.zig").sample_rate;

// Mono PCM ring for SDL2 playback. One writer thread and one reader thread.
pub const Stream = struct {
    pub const capacity: usize = 16_384;

    buffer: [capacity]i16 = undefined,
    write_index: std.atomic.Value(usize) = std.atomic.Value(usize).init(0),
    read_index: std.atomic.Value(usize) = std.atomic.Value(usize).init(0),
    underruns: std.atomic.Value(u32) = std.atomic.Value(u32).init(0),

    pub fn init() Stream {
        return .{};
    }

    pub fn clear(self: *Stream) void {
        self.write_index.store(0, .monotonic);
        self.read_index.store(0, .monotonic);
    }

    pub fn available(self: *const Stream) usize {
        const w = self.write_index.load(.acquire);
        const r = self.read_index.load(.acquire);
        return w - r;
    }

    pub fn push(self: *Stream, sample: i16) void {
        const w = self.write_index.load(.monotonic);
        const r = self.read_index.load(.acquire);
        if (w - r >= capacity) return;
        self.buffer[w % capacity] = sample;
        self.write_index.store(w + 1, .release);
    }

    pub fn fill(self: *Stream, output: []i16) usize {
        var index: usize = 0;
        while (index < output.len) : (index += 1) {
            const r = self.read_index.load(.monotonic);
            const w = self.write_index.load(.acquire);
            if (r >= w) {
                @memset(output[index..], 0);
                _ = self.underruns.fetchAdd(@intCast(output.len - index), .monotonic);
                return index;
            }
            output[index] = self.buffer[r % capacity];
            self.read_index.store(r + 1, .release);
        }
        return output.len;
    }
};

test "stream pushes and fills samples in order" {
    var stream = Stream.init();
    try std.testing.expectEqual(@as(usize, 0), stream.available());
    stream.push(100);
    stream.push(-50);
    try std.testing.expectEqual(@as(usize, 2), stream.available());

    var out = [_]i16{0} ** 4;
    const filled = stream.fill(&out);
    try std.testing.expectEqual(@as(usize, 2), filled);
    try std.testing.expectEqual(@as(i16, 100), out[0]);
    try std.testing.expectEqual(@as(i16, -50), out[1]);
    try std.testing.expectEqual(@as(i16, 0), out[2]);
    try std.testing.expectEqual(@as(i16, 0), out[3]);
    try std.testing.expectEqual(@as(usize, 0), stream.available());
}

test "stream pads underruns with silence" {
    var stream = Stream.init();
    var out = [_]i16{ 1, 1, 1 };
    const filled = stream.fill(&out);
    try std.testing.expectEqual(@as(usize, 0), filled);
    try std.testing.expectEqual(@as(i16, 0), out[0]);
    try std.testing.expectEqual(@as(u32, 3), stream.underruns.load(.monotonic));
}
