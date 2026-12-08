const std = @import("std");
const c = std.c;

pub fn userShell(buf: []u8) [:0]const u8 {
    const fallback = "/bin/sh";

    var pw: c.passwd = undefined;
    var result: ?*c.passwd = null;

    if (c.getpwuid_r(c.getuid(), &pw, buf.ptr, buf.len, &result) != 0)
        return fallback;
    const entry = result orelse return fallback;
    const shell = entry.shell orelse return fallback;
    if (shell[0] == 0) return fallback;

    return std.mem.span(shell);
}
