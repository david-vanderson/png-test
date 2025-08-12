const std = @import("std");
const builtin = @import("builtin");
const dvui = @import("dvui");

// To be a dvui App:
// * declare "dvui_app"
// * expose the backend's main function
// * use the backend's log function
pub const dvui_app: dvui.App = .{
    .config = .{
        .options = .{
            .size = .{ .w = 800.0, .h = 600.0 },
            .min_size = .{ .w = 250.0, .h = 350.0 },
            .title = "DVUI Png Test",
            .window_init_options = .{
                // Could set a default theme here
                // .theme = dvui.Theme.builtin.dracula,
            },
        },
    },
    .frameFn = AppFrame,
    .initFn = AppInit,
    .deinitFn = AppDeinit,
};
pub const main = dvui.App.main;
pub const panic = dvui.App.panic;
pub const std_options: std.Options = .{
    .logFn = dvui.App.logFn,
};

var gpa_instance = std.heap.GeneralPurposeAllocator(.{}){};
const gpa = gpa_instance.allocator();

var orig_content_scale: f32 = 1.0;

const filelist: [10][]const u8 = .{
    "Back.png",
    "BottomF01.png",
    "FeetF01.png",
    "Head.png",
    "Mainhand_Bow.png",
    "Offhand_Shield.png",
    "TopF02.png",
    "Body.png",
    "BottomF02.png",
    "HairF01.png",
    //"heightmap.png",
    //"Mainhand_Sword.png",
    //"TopF01.png",

    //"Back.png",
    //"Back.png",
    //"Back.png",
    //"Back.png",
    //"Back.png",
    //"Back.png",
    //"Back.png",
    //"Back.png",
    //"Back.png",
};

var pmas: [10]dvui.Color.PMAImage = undefined;
var pixels: [10][]u8 = undefined;

// Runs before the first frame, after backend and dvui.Window.init()
// - runs between win.begin()/win.end()
pub fn AppInit(win: *dvui.Window) !void {
    orig_content_scale = win.content_scale;

    const arena = win.arena();
    for (filelist, 0..) |filename, i| {
        const filepath = try std.fs.path.join(arena, &.{ "orig", filename });
        var file = try std.fs.cwd().createFile(filepath, .{ .read = true, .truncate = false });
        defer file.close();
        const contents = try file.reader().readAllAlloc(arena, 100 * 1024 * 1024);
        pmas[i] = dvui.Color.PMAImage.fromImageFile(filename, gpa, contents) catch unreachable;
        pixels[i] = dvui.Color.PMA.sliceToRGBA(pmas[i].pma);
    }
}

// Run as app is shutting down before dvui.Window.deinit()
pub fn AppDeinit() void {}

// Run each frame to do normal UI
pub fn AppFrame() !dvui.App.Result {
    return frame();
}

pub fn frame() !dvui.App.Result {
    var scroll = dvui.scrollArea(@src(), .{}, .{ .expand = .both, .style = .window });
    defer scroll.deinit();

    const label = if (dvui.Examples.show_demo_window) "Hide Demo Window" else "Show Demo Window";
    if (dvui.button(@src(), label, .{}, .{ .tag = "show-demo-btn" })) {
        dvui.Examples.show_demo_window = !dvui.Examples.show_demo_window;
    }

    if (dvui.button(@src(), "Debug Window", .{}, .{})) {
        dvui.toggleDebugWindow();
    }

    // look at demo() for examples of dvui widgets, shows in a floating window
    dvui.Examples.demo();

    var timer = try std.time.Timer.start();

    for (filelist, 0..) |filename, i| {
        std.debug.print("[{d}]encoding {s}\n", .{ i, filename });
        _ = try dvui.pngEncode(dvui.currentWindow().arena(), pixels[i], pmas[i].width, pmas[i].height, .{});
        //var len: c_int = undefined;
        //const png_bytes = dvui.c.stbi_write_png_to_mem(pixels[i].ptr, @intCast(pmas[i].width * 4), @intCast(pmas[i].width), @intCast(pmas[i].height), 4, &len);
        //dvui.c.free(png_bytes);
    }

    const time = timer.read();
    std.debug.print("Encoding took on average {d}ms\n", .{@divTrunc(time, std.time.ns_per_ms * 10)});

    return .close;
}
