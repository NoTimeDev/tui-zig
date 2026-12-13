const std = @import("std");
const tui_zig = @import("tui-zig");

const Buffer = tui_zig.Buffer;
const Modifier = tui_zig.Modifier;
const Rect = tui_zig.Rect;
const termy = tui_zig.termy;

const Button = struct {
    text: []const u8,
    bg: termy.Style.Color,

    pub fn init(text: []const u8, bg: termy.Style.Color) Button {
        return .{
            .text = text,
            .bg = bg,
        };
    }

    pub fn render(self: *const Button, allocator: std.mem.Allocator, buffer: *Buffer, area: Rect) !void {
        const block: tui_zig.widget.Block = .init(.Plain, .ALL, .Reset, self.bg);
        const text: tui_zig.widget.Text = .init(self.text, null);
        try block.render(allocator, buffer, area);
        var inner = block.inner(area);
        inner.x = (inner.width / 2) - @as(u16, @intCast(try tui_zig.unicode.width.graphemeStrWidth(self.text, false) / 2));
        inner.y = inner.height / 2 - 1;
        inner.width = inner.width - inner.x;
        inner.height = inner.height - inner.y;

        try text.render(allocator, buffer, inner);
    }
};
pub fn main(init: std.process.Init) !void {
    var buffer: [1024]u8 = undefined;
    var tui: tui_zig.Tui = try .init(init.io, try tui_zig.termy.sysOut(), try tui_zig.termy.sysIn(), &buffer, init.gpa);
    defer tui.deinit();

    try tui.terminal.enterAlternateScreen();
    defer tui.terminal.leaveAlternateScreen() catch {};

    try tui.terminal.enableRawMode();
    defer tui.terminal.disableRawMode() catch {};

    try tui.terminal.enableMouseCapture();
    defer tui.terminal.disablesMouseCapture() catch {};

    const cols: []const tui_zig.termy.Style.Color = &.{ .Red, .Blue };
    var cur: u1 = 0;
    while (true) {
        if (try tui.input.poll(.fromMilliseconds(10))) {
            const ev = try tui.input.read();
            switch (ev) {
                .Key => |k| {
                    switch (k.code) {
                        .Esc => break,
                        else => {},
                    }
                    if (k.code == .Esc) break;
                },
                .Resize => |size| {
                    try tui.resize(.{
                        .height = size.rows,
                        .width = size.columns,
                        .x = 0,
                        .y = 0,
                    });
                },
                .Mouse => |m| {
                    if (m.kind == .Down and m.kind.Down == .Left) {
                        if (tui.size.contains(m.column, m.row)) {
                            cur = ~cur;
                        }
                    }
                },
                else => {},
            }
        }
        const button: Button = .init("Click me!", cols[cur]);
        try tui.render(button, tui.size);
        try tui.draw();
    }
}
