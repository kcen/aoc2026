#+build linux
package aoc

import "core:sys/linux"

// open_input maps a regular file read-only. Release the original slice with
// close_input after all views are done. An empty file returns ({}, true).
open_input :: proc(path: cstring) -> (data: []u8, ok: bool) {
    fd, err := linux.open(path, {.NONBLOCK}) // O_RDONLY is zero
    if err != .NONE do return nil, false
    defer linux.close(fd)

    st: linux.Stat
    if linux.fstat(fd, &st) != .NONE || !linux.S_ISREG(st.mode) do return nil, false
    if st.size < 0 || u64(st.size) > u64(max(int)) do return nil, false
    size := uint(st.size)
    if size == 0 do return {}, true

    // .POPULATE prefaults the page tables so the first scan does not stall on
    // page faults.
    ptr, merr := linux.mmap(0, size, {.READ}, {.PRIVATE, .POPULATE}, fd, 0)
    if merr != .NONE do return nil, false
    return ([^]u8)(ptr)[:size], true
}

// close_input releases a mapping returned by open_input.
close_input :: proc(data: []u8) {
    if len(data) == 0 do return
    linux.munmap(raw_data(data), len(data))
}
