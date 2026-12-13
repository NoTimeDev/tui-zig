const r = @import("root.zig");
const std = @import("std");
const termy = r.termy;
const unicode = r.unicode;
const Rect = r.Rect;
const Buffer = r.Buffer;
const Cell = r.Cell;
const Modifier = r.Modifier;

/// Represents a terminal user interface instance.
pub const Tui = struct {
    tty: *termy.Tty,

    input: termy.Input,
    cursor: termy.Cursor,
    style: termy.Style,
    terminal: termy.Terminal,

    allocator: std.mem.Allocator,
    size: Rect,
    buffers: [2]Buffer,
    curbuffer: u1 = 0,

    /// Creates a new `Tui` structure.
    pub fn init(io: std.Io, out: std.Io.File, in: std.Io.File, buffer: []u8, allocator: std.mem.Allocator) !Tui {
        const tty = try allocator.create(termy.Tty);
        tty.* = .init(io, out, buffer, in);

        var terminal: termy.Terminal = .init(tty);
        const ws = try terminal.windowSize();

        const size: Rect = .{
            .x = 0,
            .y = 0,
            .width = ws.columns,
            .height = ws.rows,
        };
        return .{
            .tty = tty,
            .input = .init(tty),
            .cursor = .init(tty),
            .style = .init(tty),
            .terminal = terminal,
            .allocator = allocator,
            .size = size,
            .buffers = .{
                try Buffer.init(allocator, size),
                try Buffer.init(allocator, size),
            },
        };
    }

    /// Deinits a `Tui` structure
    pub fn deinit(self: *Tui) void {
        self.buffers[0].deinit();
        self.buffers[1].deinit();
        self.tty.writer().flush() catch {};
        self.allocator.destroy(self.tty);
    }

    /// Resizes the `Tui`
    pub fn resize(self: *Tui, size: Rect) !void {
        self.size = size;
        try self.buffers[0].resize(size);
        try self.buffers[1].resize(size);
        try self.terminal.clear(.All);
    }

    fn diff_mod(self: *Tui, cur: Modifier, prev: Modifier) !void {
        const m: Modifier = @bitCast(@as(u16, @bitCast(cur)) ^ @as(u16, @bitCast(prev)));
        if (m.Bold) {
            if (cur.Bold) {
                try self.style.setAttribute(.Bold);
            } else {
                try self.style.setAttribute(.NormalIntensity);
            }
        }
        if (m.Dim) {
            if (cur.Dim) {
                try self.style.setAttribute(.Dim);
            } else {
                try self.style.setAttribute(.NormalIntensity);
            }
        }
        if (m.Italic) {
            if (cur.Italic) {
                try self.style.setAttribute(.Italic);
            } else {
                try self.style.setAttribute(.NoItalic);
            }
        }
        if (m.CrossedOut) {
            if (cur.CrossedOut) {
                try self.style.setAttribute(.CrossedOut);
            } else {
                try self.style.setAttribute(.NotCrossedOut);
            }
        }
        if (m.Underline) {
            if (cur.Underline) {
                try self.style.setAttribute(.Underlined);
            } else {
                try self.style.setAttribute(.NoUnderline);
            }
        }
        if (m.DoubleUnderline) {
            if (cur.DoubleUnderline) {
                try self.style.setAttribute(.DoubleUnderlined);
            } else {
                try self.style.setAttribute(.NoUnderline);
            }
        }
        if (m.UnderCurled) {
            if (cur.UnderCurled) {
                try self.style.setAttribute(.Undercurled);
            } else {
                try self.style.setAttribute(.NoUnderline);
            }
        }
        if (m.UnderDotted) {
            if (cur.UnderDotted) {
                try self.style.setAttribute(.Underdotted);
            } else {
                try self.style.setAttribute(.NoUnderline);
            }
        }
        if (m.UnderDashed) {
            if (cur.UnderDashed) {
                try self.style.setAttribute(.Underdashed);
            } else {
                try self.style.setAttribute(.NoUnderline);
            }
        }
    }

    /// Draws all changes to the screen
    pub fn draw(self: *Tui) !void {
        const cur = &self.buffers[self.curbuffer];
        var diffs = try cur.diffs(self.allocator, &self.buffers[~self.curbuffer]);
        const writer = self.tty.writer();

        var fg: termy.Style.Color = .Reset;
        var bg: termy.Style.Color = .Reset;
        var uc: termy.Style.Color = .Reset;
        var lastpos: ?struct { x: u16, y: u16 } = null;
        var mod: Modifier = .{};

        for (diffs.items) |d| {
            if (lastpos == null or lastpos.?.y != d.y or lastpos.?.x != d.x - 1) {
                try self.cursor.moveTo(d.x, d.y);
            }
            lastpos = .{ .x = d.x, .y = d.y };

            if (!std.meta.eql(fg, d.cell.fg)) {
                try self.style.setForegroundColor(d.cell.fg);
                fg = d.cell.fg;
            }
            if (!std.meta.eql(bg, d.cell.bg)) {
                try self.style.setBackgroundColor(d.cell.bg);
                bg = d.cell.bg;
            }
            if (!std.meta.eql(uc, d.cell.uc)) {
                try self.style.setUnderlineColor(d.cell.uc);
                uc = d.cell.uc;
            }
            if (mod != d.cell.mod) {
                try self.diff_mod(d.cell.mod, mod);
                mod = d.cell.mod;
            }
            if (d.continuation) continue;
            try writer.writeAll(d.cell.symbol.slice());
        }
        try self.style.setUnderlineColor(.Reset);
        try self.style.setForegroundColor(.Reset);
        try self.style.setBackgroundColor(.Reset);
        try self.diff_mod(.{}, mod);

        try writer.flush();

        diffs.deinit(self.allocator);
        self.curbuffer = ~self.curbuffer;
        self.buffers[self.curbuffer].clear();
    }

    /// Renders a wiget to a buffer.
    ///
    /// Widget will not appear in terminal until `Tui.draw` is called.
    pub fn render(self: *Tui, widget: anytype, area: Rect) !void {
        try widget.render(self.allocator, &self.buffers[self.curbuffer], area);
    }
};
