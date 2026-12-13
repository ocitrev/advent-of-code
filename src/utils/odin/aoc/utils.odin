package utils

import "base:intrinsics"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:terminal"
import "core:terminal/ansi"
import "core:time"

split_integers :: proc(data: string, sep: string) -> [dynamic]int {
    result: [dynamic]int
    it := string(data)
    for line in strings.split_lines_iterator(&it) {
        line := line
        for num in strings.split_iterator(&line, sep) {
            value, ok := strconv.parse_int(num, 10)
            if ok do append(&result, value)
        }
    }

    return result
}

print_title :: proc(year, day: int, title: string) {
    fmt.printfln("Day %v, %v: %v", day, year, title)
}

Part :: enum {
    Part1 = 1,
    Part2 = 2,
}

print_ans_int :: proc(part: Part, value: int) {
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

set_clipboard :: proc(text: string) -> bool {
    return set_clipboard_platform(text)
}

get_digit :: proc(c: union{u8,rune}) -> int {
    switch v in c {
    case u8:
        digit := v - '0'
        return int(digit)
    case rune:
        digit := v - '0'
        return int(digit)
    }

    panic("Invalid")
}

replace_digit :: proc(value, from, to: int) -> int {
    result := 0
    multiplier := 1

    n := value
    for {
        digit := n % 10
        if digit == from do digit = to

        result += digit * multiplier
        multiplier *= 10

        n /= 10
        if n == 0 do break
    }

    return result
}

Monitor :: struct {
    sw: time.Stopwatch,
}

monitor_start :: proc() -> Monitor {
    sw: time.Stopwatch
    time.stopwatch_start(&sw)
    return {sw}
}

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
