package utils

import "core:fmt"
import "core:strings"
import "core:strconv"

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

Part :: enum {
    Part1 = 1,
    Part2 = 2,
}

Value :: union {
    int,
    string,
}

print_title :: proc(year, day: int, title: string) {
    fmt.printfln("Day %v, %v: %v", day, year, title)
}

print_ans :: proc(part: Part, value: Value) {
    fmt.printfln("  Part %v: %v", int(part), value)

    switch v in value {
    case int:
        if v == 0 do return
        set_clipboard(fmt.tprintf("%v", v))
    case string:
        if len(v) == 0 do return
        set_clipboard(v)
    }
}

set_clipboard :: proc(text: string) -> bool {
    return set_clipboard_platform(text)
}

main :: proc() {
}
