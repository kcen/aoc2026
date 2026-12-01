# Default recipe: build max-speed release binary
default: build

bin := "aoc-kcen"
year := "2026"
release_flags := "-o:speed -no-bounds-check -no-type-assert -disable-assert"
strip_flags := if os() == "macos" { "" } else { '-extra-linker-flags:"-s"' }
exe := absolute_path(bin)

# Create and register a solver stub for a day from 1 to 25.
new-day day:
    #!/bin/sh
    set -eu
    day={{ quote(day) }}
    case "$day" in
        [1-9]|0[1-9]|1[0-9]|2[0-5]) day=${day#0} ;;
        *) echo 'Usage: just new-day DAY (1..25)' >&2; exit 1 ;;
    esac
    name=$(printf 'day_%02d' "$day")
    file="days/$name.odin"

    # Serialize scaffolding and prepare both changes before publishing either.
    mkdir .new-day
    trap 'rm -f .new-day/main.odin .new-day/day.odin; rmdir .new-day' EXIT
    if [ -e "$file" ] || [ -L "$file" ]; then
        echo "$file already exists" >&2
        exit 1
    fi
    if ! awk -v day="$day" -v name="$name" '
        /^SOLVERS := / { in_table = 1 }
        in_table && $1 == day && $2 == "=" { duplicate = 1 }
        in_table && /^}/ {
            printf "\t%d = days.%s,\n", day, name
            in_table = 0
            inserted++
        }
        { print }
        END { if (duplicate || inserted != 1) exit 1 }
    ' main.odin > .new-day/main.odin; then
        echo "Could not add day $day to the SOLVERS table in main.odin" >&2
        exit 1
    fi
    printf 'package days\n\n%s :: proc(input: []u8) -> (part1, part2: int) {\n\treturn\n}\n' \
        "$name" > .new-day/day.odin
    ln .new-day/day.odin "$file"
    if ! mv .new-day/main.odin main.odin; then
        rm -f "$file"
        exit 1
    fi
    printf 'Created %s and registered day %s in main.odin\n' "$file" "$day"

# Open the puzzle page for the statement, examples, and answer submission.
puzzle day: (_open-day day "")

# Create the local input files and open the personal input in your browser.
input day: (_open-day day "/input")

_open-day day suffix:
    #!/bin/sh
    set -eu
    day={{ quote(day) }}
    suffix={{ quote(suffix) }}
    case "$day" in
        [1-9]|0[1-9]|1[0-9]|2[0-5]) day=${day#0} ;;
        *) echo 'Expected a puzzle day from 1 to 25' >&2; exit 1 ;;
    esac
    mkdir -p inputs
    name=$(printf 'day_%02d' "$day")
    input="$PWD/inputs/$name.txt"
    example="$PWD/inputs/$name.example.txt"
    url="https://adventofcode.com/{{ year }}/day/$day$suffix"
    if [ "$suffix" = /input ]; then
        touch "$input" "$example"
        printf 'Save the raw input to: %s\nSave the example to: %s\n' "$input" "$example"
    else
        printf 'Suggested example path: %s\n' "$example"
    fi
    printf '%s\n' "$url"
    case {{ os() }} in
        macos) open "$url" ;;
        linux) if command -v xdg-open >/dev/null 2>&1; then xdg-open "$url"; fi ;;
    esac

# Fast edit–run loop: compile without optimization and keep runtime checks on.
try day file:
    #!/bin/sh
    set -eu
    dir=$(mktemp -d)
    trap 'rm -f "$dir/solver"; rmdir "$dir"' EXIT
    odin run . -o:none -define:AOC_YELL=true -out:"$dir/solver" -- {{ quote(day) }} {{ quote(join(invocation_directory(), file)) }}

# Run a day with the given input path (relative to where you invoke just).
run d file: build
    {{ quote(exe) }} {{ quote(d) }} {{ quote(join(invocation_directory(), file)) }}

# Build with debug symbols and open LLDB. Set breakpoints, then type `run`.
run-debug d file: debug
    exec lldb -- {{ quote(exe + "_debug") }} {{ quote(d) }} {{ quote(join(invocation_directory(), file)) }}

# Run built-in examples, or check recorded answers with `just test DAY FILE`.
test day="" file="": (_test day file "answers" "" "")

# Compare a sample with its published answer(s). Use `-` to skip part 1.
example day file part1 part2="": (_test day file "example" part1 part2)

# Finish a day by requiring and verifying both recorded personal answers.
finish day file: (_test day file "finish" "" "")

_test day file mode part1 part2:
    #!/bin/sh
    set -eu
    day={{ quote(day) }}
    file={{ quote(if file == "" { "" } else { join(invocation_directory(), file) }) }}
    mode={{ quote(mode) }}
    if [ "$mode" = answers ] && [ -z "$day" ] && [ -z "$file" ]; then
        AOC_TEST_INPUT= exec odin test .
    fi
    case "$day" in
        [0-9]|0[0-9]|1[0-9]|2[0-5]) day=${day#0}; day=${day:-0} ;;
        *) echo 'Expected a solver day from 0 to 25' >&2; exit 1 ;;
    esac
    if [ -z "$file" ]; then
        echo 'Supply an input path after the day number' >&2
        exit 1
    fi
    set -- -o:none "-define:AOC_TEST_DAY=$day" -define:ODIN_TEST_NAMES=solution_answers
    if [ "$mode" = example ]; then
        set -- "$@" -define:AOC_YELL=true
    fi
    AOC_TEST_INPUT="$file" AOC_TEST_MODE="$mode" \
        AOC_EXAMPLE_PART1={{ quote(part1) }} AOC_EXAMPLE_PART2={{ quote(part2) }} \
        exec odin test . "$@"

# Benchmark a release solver with Hyperfine (warmed page cache, no shell startup).
bench d file: build
    hyperfine --time-unit microsecond --shell=none --warmup 50 --min-runs 500 {{ quote(quote(exe) + " " + quote(d) + " " + quote(join(invocation_directory(), file))) }}

# Check a day's recorded answers, then benchmark its local input.
verify d file: (test d file) (bench d file)

# Run the shared helper tests separately from the solution tests.
test-lib:
    odin test aoc

# Release build tuned for the current CPU
build:
    odin build . -out:{{ quote(bin) }} {{ release_flags }} -microarch:native {{ strip_flags }}

# Portable x86-64/ARM64 release build (for Docker / sharing binaries across CPUs)
build-portable:
    odin build . -out:{{ quote(bin) }} {{ release_flags }} {{ strip_flags }}

# Safe debug build (enables bounds checks, assertions, and DWARF symbols)
debug:
    odin build . \
        -out:{{ quote(bin + "_debug") }} \
        -o:none \
        -debug

# Type-check for the host and the competition target
check:
    odin check .
    odin check . -target=linux_amd64

# Disassemble a named procedure: `just asm day_01 linux_amd64`.
asm proc target="host" profile="release" cpu="":
    #!/bin/sh
    set -eu
    symbol={{ quote(proc) }}
    target={{ quote(target) }}
    profile={{ quote(profile) }}
    cpu={{ quote(cpu) }}
    objdump=${OBJDUMP:-objdump}

    case "$symbol" in *::*) ;; *) symbol="days::$symbol" ;; esac
    case "$profile" in
        release) set -- {{ release_flags }} ;;
        debug) set -- -o:none -debug ;;
        *) echo "Unknown assembly profile: $profile (expected release or debug)" >&2; exit 1 ;;
    esac
    if [ "$target" = host ]; then
        cpu=${cpu:-native}
        if [ "$(uname -s)" = Darwin ]; then symbol="_$symbol"; fi
    else
        if [ "$cpu" = native ]; then
            echo 'Use target host for native CPU tuning, or name a CPU for the explicit target.' >&2
            exit 1
        fi
        set -- "$@" "-target:$target"
        case "$target" in darwin_*) symbol="_$symbol" ;; esac
    fi
    if [ -n "$cpu" ]; then set -- "$@" "-microarch:$cpu"; fi

    dir=$(mktemp -d)
    trap 'rm -f "$dir/solver.o" "$dir/listing"; rmdir "$dir"' EXIT
    odin build . -build-mode:object -use-single-module -out:"$dir/solver.o" "$@"

    version=$("$objdump" --version)
    case "$version" in
        *LLVM*) filter="--disassemble-symbols=$symbol" ;;
        *) filter="--disassemble=$symbol" ;;
    esac
    set -- -dr "$filter"
    if [ "$profile" = debug ]; then set -- "$@" -l; fi
    "$objdump" "$@" "$dir/solver.o" > "$dir/listing"
    if ! grep -Fq "<$symbol>:" "$dir/listing"; then
        echo "No emitted symbol $symbol (it may be inlined or unused). Try the debug profile for helpers." >&2
        exit 1
    fi
    cat "$dir/listing"

# Build minimal scratch Docker image
docker-build tag="aoc-odin:latest":
    docker build -t {{ tag }} .

# Bind-mount only the specified input file, read-only, into the scratch container.
docker-run d file tag="aoc-odin:latest":
    #!/bin/sh
    set -eu
    file={{ quote(join(invocation_directory(), file)) }}
    # Docker's --mount fields are CSV. Quote the source so commas in paths work.
    source=$(printf '%s' "$file" | sed 's/"/""/g')
    docker run --rm --mount "type=bind,\"source=$source\",target=/aoc-input,readonly" {{ quote(tag) }} {{ quote(d) }} /aoc-input

# Remove compiled binaries
clean:
    rm -f -- {{ quote(bin) }} {{ quote(bin + "_debug") }}
    rm -rf -- {{ quote(bin + "_debug.dSYM") }}
