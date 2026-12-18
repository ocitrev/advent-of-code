package day2

import utils "../utils/odin/aoc"
import "core:strings"
import "core:strconv"

INPUT :: #load("../../inputs/2017/day2.txt", string)

main :: proc() {
    // https://adventofcode.com/2017/day/2
    utils.print_title(2017, 2, "Corruption Checksum")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    input := strings.trim_right(INPUT, "\n")

    part1 := part1(input)
    utils.print_ans(.Part1, part1)
    assert(45972 == part1)

    part2 := part2(input)
    utils.print_ans(.Part2, part2)
    assert(326 == part2)
}

part1 :: proc(input: string) -> int {
    total := 0

    for line in strings.split_lines(input, context.temp_allocator) {
        total += checksum(line)
    }

    return total
}

checksum :: proc(line: string) -> int {
    min_value := max(int)
    max_value := min(int)

    for cell in strings.split_multi(line, {" ", "\t"}, context.temp_allocator) {
        num := strconv.parse_int(cell) or_else 0
        min_value = min(min_value, num)
        max_value = max(max_value, num)
    }

    return max_value - min_value
}

part2 :: proc(input: string) -> int {
    total := 0

    for line in strings.split_lines(input, context.temp_allocator) {
        total += checksum2(line)
    }

    return total
}

checksum2 :: proc(line: string) -> int {
    numbers := make([dynamic]int, context.temp_allocator)

    for cell in strings.split_multi(line, {" ", "\t"}, context.temp_allocator) {
        num := strconv.parse_int(cell) or_else 0
        append(&numbers, num)
    }

    for a,i in numbers {
        for b in numbers[i+1:] {
            if a == b do continue
            if a % b == 0 do return a / b
            if b % a == 0 do return b / a
        }
    }

    return 0
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    example1 := """
        5 1 9 5
        7 5 3
        2 4 6 8
        """

    testing.expect_value(t, part1(example1), 18)

    example2 := """
        5 9 2 8
        9 4 7 3
        3 8 6 5
        """

    testing.expect_value(t, part2(example2), 9)
}
