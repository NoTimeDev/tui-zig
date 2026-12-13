const std = @import("std");
const root = @import("../root.zig");

const Buffer = root.Buffer;
const termy = root.termy;

/// A widget that renders borders, and fills an area with a colour
pub const Block = struct {
    pub const BorderStyle = struct {
        // Horizontal + Vertical
        tab: u21,
        lar: u21,

        // Top-left, Top-right, Bottom-left, Bottom-right
        tlc: u21,
        trc: u21,
        blc: u21,
        brc: u21,

        /// A plain border style
        pub const Plain: BorderStyle = .{
            .tab = '─',
            .lar = '│',

            .tlc = '┌',
            .trc = '┐',
            .blc = '└',
            .brc = '┘',
        };

        /// A border with rounded corners
        pub const Rounded: BorderStyle = .{
            .tab = '─',
            .lar = '│',

            .tlc = '╭',
            .trc = '╮',
            .blc = '╰',
            .brc = '╯',
        };

        /// Ascii border style
        pub const Ascii: BorderStyle = .{
            .tab = '-',
            .lar = '|',

            .tlc = '+',
            .trc = '+',
            .blc = '+',
            .brc = '+',
        };
    };

    /// Decides what parts of the border should be rendered
    pub const BorderPositions = packed struct(u8) {
        Top: bool = false,
        Bottom: bool = false,
        Left: bool = false,
        Right: bool = false,
        _: u4 = 0,

        pub const ALL: BorderPositions = .{
            .Top = true,
            .Bottom = true,
            .Left = true,
            .Right = true,
        };
    };

    style: BorderStyle,
    positions: BorderPositions,
    fg: termy.Style.Color,
    bg: termy.Style.Color,

    /// Creates a new `Block` structure
    pub inline fn init(style: BorderStyle, positions: BorderPositions, fg: termy.Style.Color, bg: termy.Style.Color) Block {
        return .{
            .style = style,
            .positions = positions,
            .fg = fg,
            .bg = bg,
        };
    }

    /// Returns the inner rect of a block
    pub fn inner(self: *const Block, area: root.Rect) root.Rect {
        var inarea = area;
        if (self.positions.Left) {
            inarea.x += 1;
            inarea.width -|= 1;
        }

        if (self.positions.Right) {
            inarea.width -|= 1;
        }

        if (self.positions.Top) {
            inarea.y += 1;
            inarea.height -|= 1;
        }

        if (self.positions.Bottom) {
            inarea.height -|= 1;
        }

        return inarea;
    }

    pub fn render(self: *const Block, allocator: std.mem.Allocator, buffer: *Buffer, area: root.Rect) !void {
        for (area.x..area.x + area.width) |x| {
            if (self.positions.Top)
                _ = buffer.get(@intCast(x), area.y).setFg(self.fg).setBg(self.bg).setSymbolFromChar(self.style.tab, allocator);
            if (self.positions.Bottom)
                _ = buffer.get(@intCast(x), area.y + area.height -| 1).setFg(self.fg).setBg(self.bg).setSymbolFromChar(self.style.tab, allocator);
        }

        for (area.y..area.y + area.height) |y| {
            if (self.positions.Left)
                _ = buffer.get(area.x, @intCast(y)).setFg(self.fg).setBg(self.bg).setSymbolFromChar(self.style.lar, allocator);
            if (self.positions.Right)
                _ = buffer.get(area.x + area.width -| 1, @intCast(y)).setFg(self.fg).setBg(self.bg).setSymbolFromChar(self.style.lar, allocator);
        }

        if (self.positions.Top and self.positions.Left)
            _ = buffer.get(area.x, area.y).setFg(self.fg).setBg(self.bg).setSymbolFromChar(self.style.tlc, allocator);

        if (self.positions.Top and self.positions.Right)
            _ = buffer.get(area.x + area.width -| 1, area.y).setFg(self.fg).setBg(self.bg).setSymbolFromChar(self.style.trc, allocator);

        if (self.positions.Bottom and self.positions.Left)
            _ = buffer.get(area.x, area.y + area.height -| 1).setFg(self.fg).setBg(self.bg).setSymbolFromChar(self.style.blc, allocator);

        if (self.positions.Bottom and self.positions.Right)
            _ = buffer.get(area.x + area.width -| 1, area.y + area.height -| 1).setFg(self.fg).setBg(self.bg).setSymbolFromChar(self.style.brc, allocator);

        const inarea = self.inner(area);
        for (inarea.y..inarea.height + inarea.y) |y| {
            for (inarea.x..inarea.width + inarea.x) |x| {
                _ = buffer.get(@intCast(x), @intCast(y)).setBg(self.bg);
            }
        }
    }
};
