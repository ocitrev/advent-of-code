package day4

import utils "../utils/odin/aoc"
import "core:strings"

INPUT :: #load("../../inputs/2026/day4.txt", string)

main :: proc() {
    // https://adventofcode.com/2026/day/4
    utils.print_title(2026, 4, "Perilous Pier")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    part1 := part1(INPUT)
    utils.print_ans(.Part1, part1)
    assert(7862 == part1)

    part2 := part2(INPUT)
    utils.print_ans(.Part2, part2)
    assert(1749 == part2)
}

part1 :: proc(input: string) -> int {

    lines := strings.split(input, "\n")
    defer delete(lines)

    total := 0
    for line in lines {
        if len(line) == 0 do continue
        total += count_minimum(line)
    }

    return total
}

part2 :: proc(input: string) -> int {
    input_nonl, ok := strings.remove(input, "\n", -1)
    if !ok do return 0
    defer delete(input_nonl)
    return part1(input_nonl)
}

count_minimum :: proc(barcode: string) -> int {
    n := len(barcode)
    if n == 0 do return 0

    slots := make([]u8, n, context.temp_allocator)

    for d in 1..=n {
        // reset
        for i in 0..<d do slots[i] = 0
        ok := true

        for i in 0..<n {
            c := barcode[i]
            if c == '?' do continue

            slot := &slots[i % d]

            if slot^ == 0 {
                slot^ = c
            } else if slot^ != c {
                ok = false
                break
            }
        }

        if ok {
            return d
        }
    }

    return 0
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {

    data := """
    rgbrgbrgbr
    ?rv
    o??v???y
    ??bg?v??
    ??b?????
    ???
    """

    testing.expect_value(t, count_minimum("rgbrgbrgbr"), 3)
    testing.expect_value(t, count_minimum("?rv"), 2)
    testing.expect_value(t, count_minimum("o??v???y"), 5)
    testing.expect_value(t, count_minimum("??bg?v??"), 4)
    testing.expect_value(t, count_minimum("??b?????"), 1)
    testing.expect_value(t, count_minimum("???"), 1)
    testing.expect_value(t, part1(data), 16)

    data2 := """
        rro??
        ?g
        ?g???
        ??r?????
        ??g?
        ??
        yy?v?o
        ???v
        b?g??
        ?y??v?or
        ????r?o
        ??
        ?????
        ?r??v?r
        """

    testing.expect_value(t, part2(data2), 16)
}
