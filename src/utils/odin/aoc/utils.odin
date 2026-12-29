package utils

import "base:intrinsics"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:terminal"
import "core:terminal/ansi"
import "core:time"

split_integers :: proc(data: string, sep: string, allocator := context.allocator) -> [dynamic]int {
    result := make([dynamic]int, allocator)
    data := data
    for line in strings.split_lines_iterator(&data) {
        line := line
        for num in strings.split_iterator(&line, sep) {
            value, ok := strconv.parse_int(num, 10)
            if ok do append(&result, value)
        }
    }

    return result
}

exchange :: proc(value: ^$T, new_value: T) -> T {
    old := value^
    value^ = new_value
    return old
}

@(deferred_out=monitor_end)
print_title :: proc(year, day: int, title: string) -> Monitor {
    fmt.printfln("Day %v, %v: %v", day, year, title)
    return monitor_start()
}

Part :: enum {
    Part1 = 1,
    Part2 = 2,
}

print_ans_int :: proc(part: Part, #any_int value: int) {
    fmt.printfln("  Part %v: %v", int(part), value)
    if value == 0 do return
    set_clipboard(fmt.tprintf("%v", value))
}

print_ans_string :: proc(part: Part, value: string) {
    fmt.printfln("  Part %v: %v", int(part), value)
    if len(value) == 0 do return
    set_clipboard(fmt.tprintf("%v", value))
}

print_ans_coord :: proc(part: Part, coord: $T)
    where intrinsics.type_is_struct(T),
          intrinsics.type_struct_field_count(T) == 2
{
    x, y := expand_values(coord)
    fmt.printfln("  Part %v: %v,%v", int(part), x, y)
    if x == 0 && y == 0 do return
    set_clipboard(fmt.tprintf("%v,%v", x, y))
}

print_ans :: proc{
    print_ans_int,
    print_ans_string,
    print_ans_coord,
}

@private
is_batch_mode :: proc() -> bool {
    buffer := [256]u8{}
    value := os.get_env(buffer[:], "AOC_BATCH")
    switch value {
    case "1", "on":
        return true
    }

    return false
}

@private
set_clipboard :: proc(text: string) -> bool {
    if is_batch_mode() do return false
    return set_clipboard_platform(text)
}

Monitor :: struct {
    sw: time.Stopwatch,
}

@private
monitor_start :: proc() -> Monitor {
    sw: time.Stopwatch
    time.stopwatch_start(&sw)
    return {sw}
}

@private
monitor_end :: proc(m: Monitor) {
    elapsed := time.stopwatch_duration(m.sw)
    color: string

    switch time.duration_milliseconds(elapsed) {
    case 0..<100:
        color = ansi.FG_GREEN
    case 100..=500:
        color = ansi.FG_YELLOW
    case:
        color = ansi.FG_RED
    }

    sb := strings.builder_make()
    strings.write_string(&sb, "  Elapsed: ")
    elapsed_text := fmt.tprint(elapsed)

    if terminal.is_terminal(os.stdout) {
        elapsed_text = ansi.color(elapsed_text, color)
    }

    strings.write_string(&sb, elapsed_text)
    fmt.println(strings.to_string(sb))
}

main :: proc() {
}
