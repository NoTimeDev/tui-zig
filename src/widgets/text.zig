const std = @import("std");
const root = @import("../root.zig");

const Buffer = root.Buffer;
const Modifier = root.Modifier;
const termy = root.termy;
const Color = termy.Style.Color;

const unicode = root.unicode;

/// A simple widget used to render stylized text
///
/// This should be used for a single line
pub const Text = struct {
    /// Defines the style of a range in the text
    pub const Span = struct {
        start: u16,
        end: u16,
        fg: ?Color = null,
        bg: ?Color = null,
        uc: ?Color = null,
        mods: ?Modifier = null,
    };

    spans: ?[]const Span = null,
    text: []const u8,

    /// Creates a new `Text` structure
    pub inline fn init(text: []const u8, spans: ?[]const Span) Text {
        return .{
            .spans = spans,
            .text = text,
        };
    }
    pub fn render(self: *const Text, allocator: std.mem.Allocator, buffer: *Buffer, area: root.Rect) !void {
        var iter: unicode.segmentation.GraphemeIterator = .init(self.text);
        var size: usize = 0;
        while (try iter.next()) |grapheme| {
            const w = try unicode.width.graphemeWidth(grapheme, false);
            if (size + w > area.width) break;
            _ = buffer.get(@intCast(area.x + size), area.y).setSymbol(grapheme, allocator);
            size += w;
        }
        if (self.spans) |spans| {
            for (spans) |span| {
                for (span.start..span.end) |x| {
                    var cell = buffer.get(@intCast(area.x + x), area.y);
                    if (span.fg) |fg|
                        _ = cell.setFg(fg);
                    if (span.uc) |uc|
                        _ = cell.setUc(uc);
                    if (span.bg) |bg|
                        _ = cell.setBg(bg);
                    if (span.mods) |mods|
                        _ = cell.setMod(mods);
                }
            }
        }
    }
};
