package aoc

import "base:runtime"
import "core:container/small_array"
import "core:mem"
import "core:mem/virtual"

// Use as `context.allocator = aoc.use_temp()` for a one-shot solver.
// This does not rewind the arena.
use_temp :: proc() -> mem.Allocator {
    return context.temp_allocator
}

Temp_Scope :: struct {
    allocator: mem.Allocator,
    mark:      runtime.Arena_Temp,
}

// Use as `context.allocator = aoc.scoped_temp().allocator`, or pass the
// returned allocator explicitly. Rewinds Odin's default temp arena on scope
// exit. An overridden temp allocator is still owned by its caller.
@(deferred_out = end_temp_scope)
scoped_temp :: proc() -> Temp_Scope {
    return {context.temp_allocator, runtime.default_temp_allocator_temp_begin()}
}

@(private)
end_temp_scope :: proc(scope: Temp_Scope) {
    runtime.default_temp_allocator_temp_end(scope.mark)
}

// Invalidate all allocations in the current temp arena. Use only when the
// caller owns every allocation in it and no scoped marks are active.
reset_temp :: proc() -> mem.Allocator_Error {
    return mem.free_all(context.temp_allocator)
}

// The buffer and arena must outlive all allocations made through the result.
use_stack_arena :: proc(buf: []u8, arena: ^mem.Arena) -> mem.Allocator {
    mem.arena_init(arena, buf)
    return mem.arena_allocator(arena)
}

Strict_Allocator :: struct {
    backing: mem.Allocator,
}

// Panic on OOM; preserve other errors, including unsupported allocator modes.
// Keep state alive and at a stable address while using the result.
strict_allocator :: proc(state: ^Strict_Allocator, backing: mem.Allocator) -> mem.Allocator {
    state.backing = backing
    return {procedure = strict_allocator_proc, data = state}
}

@(private)
strict_allocator_proc :: proc(
    data: rawptr,
    mode: mem.Allocator_Mode,
    size, alignment: int,
    old_memory: rawptr,
    old_size: int,
    loc: runtime.Source_Code_Location,
) -> (
    []u8,
    mem.Allocator_Error,
) {
    backing := (^Strict_Allocator)(data).backing
    result, err := backing.procedure(
        backing.data,
        mode,
        size,
        alignment,
        old_memory,
        old_size,
        loc,
    )
    if err == .Out_Of_Memory do panic("AoC allocator ran out of memory", loc)
    return result, err
}

Strict_Stack_Arena :: struct {
    arena:  mem.Arena,
    strict: Strict_Allocator,
}

use_strict_stack_arena :: proc(buf: []u8, state: ^Strict_Stack_Arena) -> mem.Allocator {
    return strict_allocator(&state.strict, use_stack_arena(buf, &state.arena))
}

Growing_Arena :: virtual.Arena

// Use as `context.allocator = aoc.use_growing_arena(&arena)`. Start with an
// empty Growing_Arena. It reserves address space, commits pages as needed, and
// adds blocks when it runs out of space. Scope exit releases every block.
@(deferred_in = destroy_growing_arena)
use_growing_arena :: proc(
    arena: ^Growing_Arena,
    block_size: uint = virtual.DEFAULT_ARENA_GROWING_MINIMUM_BLOCK_SIZE,
) -> mem.Allocator {
    if arena.curr_block != nil do panic("Growing arena is already in use")
    if err := virtual.arena_init_growing(arena, block_size); err != nil {
        panic("Could not initialize growing arena")
    }
    arena.minimum_block_size = block_size
    return virtual.arena_allocator(arena)
}

@(private)
destroy_growing_arena :: proc(arena: ^Growing_Arena, _: uint) {
    virtual.arena_destroy(arena)
}

// Fixed-capacity sequence. Use core:container/small_array for its operations.
Stack_Array :: small_array.Small_Array

// Linear lookup for small, bounded key sets. Storage is inline.
Stack_Map :: struct($N: int, $K, $V: typeid) {
    keys:   [N]K,
    values: [N]V,
    count:  int,
}

stack_map_set :: proc(m: ^Stack_Map($N, $K, $V), key: K, value: V, loc := #caller_location) {
    for i in 0 ..< m.count {
        if m.keys[i] == key {
            m.values[i] = value
            return
        }
    }
    if m.count == N do panic("Stack_Map capacity exceeded", loc)
    m.keys[m.count] = key
    m.values[m.count] = value
    m.count += 1
}

stack_map_get :: proc(m: ^Stack_Map($N, $K, $V), key: K) -> (value: V, ok: bool) {
    for i in 0 ..< m.count {
        if m.keys[i] == key do return m.values[i], true
    }
    return
}

stack_map_has :: proc(m: ^Stack_Map($N, $K, $V), key: K) -> bool {
    _, ok := stack_map_get(m, key)
    return ok
}

stack_map_clear :: proc(m: ^Stack_Map($N, $K, $V)) {
    m.count = 0
}
