const std = @import("std");
const Backend = enum {
    fallback,
    vt,
    native,
};

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const backend = b.option(Backend, "out", "Choose the backend") orelse .fallback;
    const termy = b.dependency("termy", .{
        .target = target,
        .optimize = optimize,
        .out = backend,
    });

    const unicode_mod = b.addModule("unicode", .{ .root_source_file = b.path("unicode/root.zig"), .target = target, .optimize = optimize });

    const tui_mod = b.addModule(
        "tui-zig",
        .{
            .root_source_file = b.path("src/root.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "termy", .module = termy.module("termy") },
                .{ .name = "unicode", .module = unicode_mod },
            },
        },
    );

    const lib = b.addLibrary(.{
        .name = "tui-zig",
        .root_module = tui_mod,
    });

    b.installArtifact(lib);

    const docs = b.addInstallDirectory(.{
        .source_dir = lib.getEmittedDocs(),
        .install_dir = .prefix,
        .install_subdir = "docs",
    });

    const selected_example = b.option(
        []const u8,
        "example",
        "Example to run (e.g. test or error); omit to run all",
    );

    const example_step = b.step("example", "Build and run all example programs");
    const example_build_step = b.step("build_example", "Build all example programs");
    for ([_][]const u8{ "examples/hello.zig", "examples/list.zig", "examples/gauge.zig", "examples/custom.zig" }) |path| {
        const name = std.fs.path.stem(path);

        if (selected_example) |selected| {
            if (!std.mem.eql(u8, selected, name)) continue;
        }

        const exe = b.addExecutable(.{ .name = name, .root_module = b.createModule(.{ .root_source_file = b.path(path), .target = target, .optimize = optimize, .imports = &.{.{ .name = "tui-zig", .module = tui_mod }} }) });
        const run = b.addRunArtifact(exe);
        const runi = b.addInstallArtifact(exe, .{});
        example_step.dependOn(&run.step);
        run.stdio = .inherit;
        run.setStdIn(run.stdin);
        example_build_step.dependOn(&runi.step);
    }

    const docs_step = b.step("docs", "Generate HTML documentation");
    docs_step.dependOn(&docs.step);

    const test_unicode = b.step("test-unicode", "Run uniocde tests");
    const test_tui = b.step("test-tui", "Run TUI tests");
    const test_step = b.step("test", "Run all tests");

    const unicode_tests = b.addTest(.{
        .root_module = unicode_mod,
    });

    const tui_tests = b.addTest(.{
        .root_module = tui_mod,
    });

    const unicode_run = b.addRunArtifact(unicode_tests);
    unicode_run.has_side_effects = true;

    const tui_run = b.addRunArtifact(tui_tests);
    tui_run.has_side_effects = true;

    test_unicode.dependOn(&unicode_run.step);
    test_tui.dependOn(&tui_run.step);

    test_step.dependOn(&unicode_run.step);
    test_step.dependOn(&tui_run.step);
}
