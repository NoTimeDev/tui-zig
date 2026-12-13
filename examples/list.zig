const std = @import("std");
const tui_zig = @import("tui-zig");

pub fn main(init: std.process.Init) !void {
    var buffer: [1024]u8 = undefined;
    var tui: tui_zig.Tui = try .init(init.io, try tui_zig.termy.sysOut(), try tui_zig.termy.sysIn(), &buffer, init.gpa);
    defer tui.deinit();

    try tui.terminal.enableRawMode();
    defer tui.terminal.disableRawMode() catch {};

    try tui.terminal.enterAlternateScreen();
    defer tui.terminal.leaveAlternateScreen() catch {};

    try tui.terminal.disableLineWrap();
    defer tui.terminal.enableLineWrap() catch {};

    try tui.cursor.hide();
    defer tui.cursor.show() catch {};

    //Flush all options 
    try tui.tty.writer().flush();

    var list: tui_zig.widget.List = .init(&.{
        "Item 1", 
        "Item 2", 
        "Item 3", 
        "Item 4", 
        "Item 5", 
        "Item 6", 
        "Item 7", 
        "Item 8", 
        "Item 9", 
        "Item 10", 
    }, .Black, .White, ">");

    while (true) {
        if(try tui.input.poll(.fromMilliseconds(10))){
            const ev = try tui.input.read();
            switch (ev) {
                .Key => |k|{
                    switch (k.code) {
                        .Up => list.selectPrev(),
                        .Down => list.selectNext(),
                        .Esc => break,
                        else => {}
                    }
                    if(k.code == .Esc) break;
                },
                .Resize => |size|{
                    try tui.resize(.{
                        .height = size.rows,
                        .width = size.columns,
                        .x = 0,
                        .y = 0,
                    });
                },
                else => {}
            }
        }
        var size = tui.size;

        size.x = size.width / 4;
        size.y = size.height / 4;

        size.width = size.width / 2;
        size.height = size.height / 2;
        const block = tui_zig.widget.Block.init(.Plain, .ALL, .Reset, .Reset);
        const title = "An Example of the List Widget";

        var n = size;
        n.x += @divFloor(size.width -| @as(u16, @intCast(title.len)), 2);
        n.width = @intCast(title.len);
        n.y -|= 1;

        if (size.y > 0) {
            try tui.render(tui_zig.widget.Text.init(title, null), n);
        }
        try tui.render(block, size);
        try tui.render(list, block.inner(size));
        try tui.draw();
    }
}
