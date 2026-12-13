const std = @import("std");
const tui_zig = @import("tui-zig");

pub fn main(init: std.process.Init) !void {
    var buffer: [1024]u8 = undefined;
    var tui: tui_zig.Tui = try .init(init.io, try tui_zig.termy.sysOut(), try tui_zig.termy.sysIn(), &buffer, init.gpa);
    defer tui.deinit();

    try tui.terminal.enterAlternateScreen();
    defer tui.terminal.leaveAlternateScreen() catch {};

    try tui.terminal.enableRawMode();
    defer tui.terminal.disableRawMode() catch {};

    const block: tui_zig.widget.Block = .init(.Rounded, .ALL, .Reset, .Reset);

    var center = block.inner(tui.size);
    const text = "Welcome to tui-zig!";

    center.x = center.x + @divFloor(center.width, 2) - @divFloor(@as(u16, text.len), 2);
    center.y = center.y + @divFloor(center.height, 2);

    try tui.render(block, tui.size);
    try tui.render(tui_zig.widget.Text.init(
        text,
        &.{
            .{ .start = 0, .end = 7, .fg = .Red },
            .{ .start = 8, .end = 10, .fg = .Blue },
            .{ .start = 11, .end = 19, .fg = .Green, .uc = .White, .mods = .{ .Bold = true, .UnderCurled = true } },
        },
    ), center);

    try tui.draw();

    while (!try tui.input.poll(.fromMilliseconds(100))) {}
}
