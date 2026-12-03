#+build !linux
package aoc

import "core:sys/posix"

// open_input maps a regular file read-only. Release the original slice with
// close_input after all views are done. An empty file returns ({}, true).
open_input :: proc(path: cstring) -> (data: []u8, ok: bool) {
    fd := posix.open(path, {.NONBLOCK}) // O_RDONLY is zero
    if fd < 0 do return nil, false
    defer posix.close(fd)

    st: posix.stat_t
    if posix.fstat(fd, &st) != .OK || !posix.S_ISREG(st.st_mode) do return nil, false
    if st.st_size < 0 || u64(st.st_size) > u64(max(int)) do return nil, false
    size := uint(st.st_size)
    if size == 0 do return {}, true

    ptr := posix.mmap(nil, size, {.READ}, {.PRIVATE}, fd, 0)
    if ptr == posix.MAP_FAILED do return nil, false
    posix.posix_madvise(ptr, size, .SEQUENTIAL)
    return ([^]u8)(ptr)[:size], true
}

// close_input releases a mapping returned by open_input.
close_input :: proc(data: []u8) {
    if len(data) == 0 do return
    posix.munmap(raw_data(data), len(data))
}
