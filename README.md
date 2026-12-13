# tui-zig
A cross platform TUI library written in Zig, built on top of [termy-zig](https://github.com/NoTimeDev/termy-zig), supporting both Windows and Linux.

Originally developed as part of [Leek](https://github.com/NoTimeDev/Leek), this library was inspired by [tui-rs](https://github.com/fdehau/tui-rs) and has since been extracted into its own independent module.

## Installation
Requires Zig 0.17.

```sh
zig fetch --save git+https://github.com/NoTimeDev/tui-zig
```

Then add the module in `build.zig`:

```zig
const tui_zig = b.dependency("tui_zig", .{
    .target = target,
    .optimize = optimize,
});
exe.root_module.addImport("tui-zig", tui_zig.module("tui-zig"));
```

## Quick start

```zig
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

    const block: tui_zig.widget.Block = .{ .positions = .ALL, .style = .Rounded };

    var center = block.inner(tui.size);
    const text = "Welcome to tui-zig!";

    center.x = center.x + @divFloor(center.width, 2) - @divFloor(@as(u16, text.len), 2);
    center.y = center.y + @divFloor(center.height, 2);

    try tui.render(block, tui.size);
    try tui.render(tui_zig.widget.Text{
        .text = text,
        .spans = &.{
            .{ .start = 0, .end = 7, .fg = .Red },
            .{ .start = 8, .end = 10, .fg = .Blue },
            .{ .start = 11, .end = 19, .fg = .Green, .uc = .White, .mods = .{ .Bold = true, .UnderCurled = true } },
        },
    }, center);

    try tui.draw();

    while (!try tui.input.poll(.fromMilliseconds(100))) {}
}
```

## Custom widgets
A widget is any value with a `render` method that satisfies the expects arguments.

```zig
const CustomWidget = struct {
    pub fn render(self: *const CustomWidget, allocator: std.mem.Allocator, buffer: *tui_zig.Buffer, area: tui_zig.Rect) !void {
        //Write cells inside area 
    }
};

```
