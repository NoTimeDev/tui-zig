pub const termy = @import("termy");
pub const unicode = @import("unicode");

// I am aware that files are structs but it looks ugly, lol so i create a struct in each file
pub const Tui = @import("tui.zig").Tui;

const b = @import("buffer.zig");
pub const Buffer = b.Buffer;
pub const Cell = b.Cell;
pub const Modifier = b.Modifier;

/// Built-in widgets provided by tui-zig
pub const widget = struct {
    pub const Block = @import("widgets/block.zig").Block;
    pub const Text = @import("widgets/text.zig").Text;
    pub const List = @import("widgets/list.zig").List;
    pub const Gauge = @import("widgets/gauge.zig").Gauge;
};

/// A rectangled used as the base in rendering all widgets
pub const Rect = struct {
    x: u16 = 0,
    y: u16 = 0,
    height: u16 = 0,
    width: u16 = 0,

    pub fn contains(self: *const Rect, x: u16, y: u16) bool {
        return x >= self.x and
            y >= self.y and
            x < self.x + self.width and
            y < self.y + self.height;
    }
};
