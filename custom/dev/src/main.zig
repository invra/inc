const std = @import("std");
const dev = @import("utils");

const EXTRA_ARGS = 4;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    var buf: [128]u8 = undefined;
    var file_writer = std.Io.File.stdout().writer(io, &buf);
    const stdout: *std.Io.Writer = &file_writer.interface;

    const allocator = init.arena.allocator();

    const iargs = try init.minimal.args.toSlice(allocator);
    const argv = iargs[1..];

    var has_command = false;
    for (argv) |arg| {
        if (std.mem.eql(u8, arg, "--command")) {
            has_command = true;
            break;
        }
    }

    var shell_buf: [1024]u8 = undefined;

    const args = try allocator.alloc([]const u8, argv.len + EXTRA_ARGS);
    var j: usize = 0;

    args[j] = "nix";
    j += 1;
    args[j] = "develop";
    j += 1;

    for (argv) |arg| {
        args[j] = arg;
        j += 1;
    }

    if (!has_command) {
        args[j] = "--command";
        j += 1;
        args[j] = dev.userShell(&shell_buf);
        j += 1;
    }

    const err = std.process.replace(io, .{ .argv = args[0..j] });
    try stdout.print("exec failed: {}\n", .{err});
    try stdout.flush();
    return err;
}
