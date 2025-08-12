const std = @import("std");

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const test_step = b.step("test", "Test the examples");

    // SDL Examples
    {
        const dvui_dep = b.dependency("dvui", .{ .target = target, .optimize = optimize, .backend = .sdl3 });

        const names = [_][]const u8{
            "png-test",
        };

        const files = [_]std.Build.LazyPath{
            b.path("app.zig"),
        };

        inline for (names, 0..) |name, i| {
            const mod = b.createModule(.{
                .root_source_file = files[i],
                .target = target,
                .optimize = optimize,
            });

            const exe = b.addExecutable(.{
                .name = name,
                .root_module = mod,
            });

            // Can either link the backend ourselves:
            // const dvui_mod = dvui_dep.module("dvui");
            // const sdl3_mod = dvui_dep.module("sdl3");
            // @import("dvui").linkBackend(dvui_mod, sdl3_mod);
            // mod.addImport("dvui", dvui_mod);

            // Or use a prelinked one:
            mod.addImport("dvui", dvui_dep.module("dvui_sdl3"));
            mod.addImport("sdl-backend", dvui_dep.module("sdl3"));

            const compile_step = b.step("compile-" ++ name, "Compile " ++ name);
            compile_step.dependOn(&b.addInstallArtifact(exe, .{}).step);
            b.getInstallStep().dependOn(compile_step);

            const run_cmd = b.addRunArtifact(exe);
            run_cmd.step.dependOn(compile_step);

            const run_step = b.step(name, "Run " ++ name);
            run_step.dependOn(&run_cmd.step);

            // This runs the tests in the examples with the sdl3 backend
            const test_cmd = b.addRunArtifact(b.addTest(.{ .root_module = mod, .name = name }));
            test_step.dependOn(&test_cmd.step);
        }
    }
}
