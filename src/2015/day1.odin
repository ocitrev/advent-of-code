package day1

import "core:fmt"

INPUT :: #load("../../inputs/2015/day1.txt", string)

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
    pos := 0;
    current_depth := 0;

    for c in text {
        pos += 1

        if c == '(' {
            current_depth += 1
        } else if c == ')' {
            current_depth -= 1
        }

        if depth == current_depth {
            return pos;
        }
    }

    return 0
}

main :: proc() {
    // https://adventofcode.com/2015/day/1
    fmt.println("Day 1, 2015: Not Quite Lisp")

    assert(0 == get_depth("(())"));
    assert(0 == get_depth("()()"));
    assert(3 == get_depth("((("));
    assert(3 == get_depth("(()(()("));
    assert(-1 == get_depth("())"));
    assert(-1 == get_depth("))("));
    assert(-3 == get_depth(")))"));
    assert(-3 == get_depth(")())())"));
    assert(1 == get_pos_at_depth(")", -1));
    assert(5 == get_pos_at_depth("()())", -1));

    part1 := get_depth(INPUT)
    fmt.printfln("  Part 1: %v", part1)
    assert(232 == part1)

    part2 := get_pos_at_depth(INPUT, -1)
    fmt.printfln("  Part 1: %v", part2)
    assert(1783 == part2)
}
