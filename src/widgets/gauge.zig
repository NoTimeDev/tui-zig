const std = @import("std");
const root = @import("../root.zig");

const Buffer = root.Buffer;
const Modifier = root.Modifier;
const Rect = root.Rect;
const termy = root.termy;

/// Used to create progress bars.
pub const Gauge = struct {
    percentage: f16,
    filled_bar: []const u8,
    filled_fg: termy.Style.Color,
    filled_bg: termy.Style.Color,

    unfilled_bar: []const u8,
    unfilled_fg: termy.Style.Color,
    unfilled_bg: termy.Style.Color,

    /// Creates a 'Gauge' structure
    pub fn init(percentage: f16, filled_bar: []const u8, unfilled_bar: []const u8, filled_fg: termy.Style.Color, filled_bg: termy.Style.Color, unfilled_fg: termy.Style.Color, unfilled_bg: termy.Style.Color) Gauge {
        return .{
            .percentage = percentage,
            .filled_bar = filled_bar,
            .filled_fg = filled_fg,
            .filled_bg = filled_bg,

            .unfilled_bar = unfilled_bar,
            .unfilled_fg = unfilled_fg,
            .unfilled_bg = unfilled_bg,
        };
    }

    /// Sets the percentage of the gauge, 0.0-1.0
    pub fn setPercentage(self: *Gauge, percentage: f16) void {
        self.percentage = @min(@max(percentage, 0.0), 1.0);
    }

    pub fn render(self: *const Gauge, allocator: std.mem.Allocator, buffer: *Buffer, area: Rect) !void {
        const width: u16 = @intFromFloat(@min(self.percentage, 1.0) * @as(f16, @floatFromInt(area.width)));
        var size: usize = 0;
        const w = try root.unicode.width.graphemeWidth(self.filled_bar, false);
        const uw = try root.unicode.width.graphemeWidth(self.unfilled_bar, false);
        while (true) {
            if (size + w > width) break;
            _ = buffer.get(@intCast(area.x + size), area.y).setSymbol(self.filled_bar, allocator).setBg(self.filled_bg).setFg(self.filled_fg);
            size += w;
        }
        while (true) {
            if (size + uw > area.width) break;
            _ = buffer.get(@intCast(area.x + size), area.y).setSymbol(self.unfilled_bar, allocator).setBg(self.unfilled_bg).setFg(self.unfilled_fg);
            size += uw;
        }
    }
};
