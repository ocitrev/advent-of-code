package day1

import utils "../utils/odin/aoc"
import "core:strings"

INPUT :: #load("../../inputs/2015/day1.txt", string)

main :: proc() {
    // https://adventofcode.com/2015/day/1
    utils.print_title(2015, 1, "Not Quite Lisp")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    input := strings.trim_right(INPUT, "\n")

    part1 := get_depth(input)
    utils.print_ans(.Part1, part1)
    assert(232 == part1)

    part2 := get_pos_at_depth(input, -1)
    utils.print_ans(.Part2, part2)
    assert(1783 == part2)
}

get_depth :: proc(text: string) -> int {
    depth := 0
    for c in text {
        if c == '(' {
            depth += 1
        } else if c == ')' {
            depth -= 1
        }
    }
    return depth
}

get_pos_at_depth :: proc(text: string, depth: int) -> int {
    pos := 0
    current_depth := 0

    for c in text {
        pos += 1

        if c == '(' {
            current_depth += 1
        } else if c == ')' {
            current_depth -= 1
        }

        if depth == current_depth {
            return pos
        }
    }

    return 0
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    testing.expect_value(t, get_depth("(())"), 0)
    testing.expect_value(t, get_depth("()()"), 0)
    testing.expect_value(t, get_depth("((("), 3)
    testing.expect_value(t, get_depth("(()(()("), 3)
    testing.expect_value(t, get_depth("())"), -1)
    testing.expect_value(t, get_depth("))("), -1)
    testing.expect_value(t, get_depth(")))"), -3)
    testing.expect_value(t, get_depth(")())())"), -3)
    testing.expect_value(t, get_pos_at_depth(")", -1), 1)
    testing.expect_value(t, get_pos_at_depth("()())", -1), 5)
}
