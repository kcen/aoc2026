package aoc

// Grid is a zero-copy view over a rectangular block of rows. `stride` includes
// the line terminator, so grid_at can index directly into the mapped input.
// Terminated rows use a consistent newline sequence; the final row may end at EOF.
Grid :: struct {
    ptr:    [^]u8,
    width:  int,
    height: int,
    stride: int,
}

// grid_init reads a rectangular grid starting at the scanner and advances past
// it. A blank row, a different width, or a different newline sequence ends the
// grid and is left for the caller. An empty grid leaves the cursor unchanged.
grid_init :: proc(s: ^Scanner) -> Grid {
    start := s.pos
    width := len(next_line(s))
    if width == 0 {
        s.pos = start
        return {}
    }

    stride := s.pos - start
    // No terminator is included in stride for a single row ending at EOF.
    if s.ptr[s.pos - 1] != '\n' do stride = width
    height := 1
    for !is_eof(s) {
        row_start := s.pos
        row_width := len(next_line(s))
        terminated := s.ptr[s.pos - 1] == '\n'
        if row_width != width || (terminated && s.pos - row_start != stride) {
            s.pos = row_start
            break
        }
        height += 1
    }

    return {ptr = &s.ptr[start], width = width, height = height, stride = stride}
}

// grid_at returns the byte at (x, y). Bounds are the caller's responsibility.
grid_at :: proc(g: Grid, x, y: int) -> u8 {
    return g.ptr[y * g.stride + x]
}

// grid_row returns row `y` without copying.
grid_row :: proc(g: Grid, y: int) -> []u8 {
    start := y * g.stride
    return g.ptr[start:start + g.width]
}

grid_in_bounds :: proc(g: Grid, x, y: int) -> bool {
    return x >= 0 && x < g.width && y >= 0 && y < g.height
}
