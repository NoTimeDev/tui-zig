const std = @import("std");
const root = @import("../root.zig");

const Buffer = root.Buffer;
const Modifier = root.Modifier;
const Rect = root.Rect;
const termy = root.termy;

/// Creates a list of selectable items
pub const List = struct {
    state: struct {
        current_item: u16 = 0,
    } = .{},
    selector: []const u8,
    fg: termy.Style.Color,
    bg: termy.Style.Color,
    items: []const []const u8,

    /// Creates a new `List` structure
    pub inline fn init(items: []const []const u8, fg: termy.Style.Color, bg: termy.Style.Color, selector: []const u8) List {
        return .{
            .items = items,
            .fg = fg,
            .bg = bg,
            .selector = selector,
        };
    }

    /// Selects the next item in the list
    pub inline fn selectNext(self: *List) void {
        self.state.current_item = @min(self.state.current_item + 1, self.items.len - 1);
    }

    /// Selects the previous item in the list
    pub inline fn selectPrev(self: *List) void {
        self.state.current_item = self.state.current_item -| 1;
    }

    /// Gets the maximum size the list needs
    pub fn getSizeMax(self: *List) Rect {
        const selectorlen: u16 = root.unicode.width.graphemeWidth(self.selector, false) catch 0;
        var max_width: u16 = 0;
        for (self.items[0..self.items.len]) |item| {
            max_width = @max(
                @as(u16, @intCast(root.unicode.width.graphemeStrWidth(item, false) catch 0)) + selectorlen + 1,
                max_width,
            );
        }
        return .{ .width = max_width, .height = @as(u16, @intCast(self.items.len)) };
    }

    pub fn render(self: *const List, allocator: std.mem.Allocator, buffer: *Buffer, area: Rect) !void {
        var c = area;
        const height: usize = area.height;
        if (height == 0 or self.items.len == 0) return;
        const start = if (self.items.len <= height)
            0
        else
            @min(
                self.state.current_item,
                self.items.len - height,
            );
        const end = @min(start + height, self.items.len);
        for (start..end) |i| {
            if (i == self.state.current_item) {
                const str = try std.mem.concat(allocator, u8, &.{ self.selector, " ", self.items[i] });
                defer allocator.free(str);
                const text: root.widget.Text = .init(str, &.{
                    .{
                        .start = 0,
                        .end = area.width,
                        .bg = self.bg,
                        .fg = self.fg,
                    },
                });
                try text.render(allocator, buffer, c);
            } else {
                const text: root.widget.Text = .init(self.items[i], &.{
                    .{
                        .start = 0,
                        .end = area.width,
                    },
                });
                try text.render(allocator, buffer, c);
            }
            c.y += 1;
        }
    }
};
