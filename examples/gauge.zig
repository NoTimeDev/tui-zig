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
    var gauge: tui_zig.widget.Gauge = .init(0.0, "█", "-", .Red, .Reset, .Blue, .Reset);
    while (true) {
        if (try tui.input.poll(.fromMilliseconds(10))) {
            const ev = try tui.input.read();
            switch (ev) {
                .Key => |k| {
                    switch (k.code) {
                        .Left => gauge.setPercentage(gauge.percentage - 0.05),
                        .Right => gauge.setPercentage(gauge.percentage + 0.05),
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
                else => {},
            }
        }
        var area = tui.size;

        area.y = area.height / 2;

        area.height = area.height / 2;
        const text = "Downloading tui-zig...[";
        const closing = "]";

        const text_width: u16 = @intCast(text.len);
        const closing_width: u16 = 1;

        const prefix_width = @min(text_width, area.width);
        try tui.render(tui_zig.widget.Text.init(text, null), area);

        area.x += prefix_width;
        area.width -= prefix_width;

        if (area.width > closing_width) {
            const gauge_width = area.width - closing_width;

            try tui.render(gauge, .{
                .x = area.x,
                .y = area.y,
                .width = gauge_width,
                .height = area.height,
            });

            area.x += gauge_width;
            area.width -= gauge_width;
        }

        if (area.width > 0) {
            try tui.render(tui_zig.widget.Text.init(closing, null), area);
        }
        try tui.draw();
    }
}
