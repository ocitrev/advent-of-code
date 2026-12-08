package day5

import utils "../utils/odin/aoc"
import "core:strings"
import "core:container/queue"

INPUT :: #load("../../inputs/2026/day5.txt", string)

main :: proc() {
    // https://adventofcode.com/2026/day/5
    utils.print_title(2026, 5, "Rhythmic Factory")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    input := strings.trim_right(INPUT, "\n")

    part1 := part1(input)
    utils.print_ans(.Part1, part1)
    assert(19096 == part1)

    part2 := part2(input)
    utils.print_ans(.Part2, part2)
    assert(40829482 == part2)
}

part1 :: proc(buttons: string) -> int {
    return run(buttons, 3)
}

part2 :: proc(buttons: string) -> int {
    return run(buttons, -1)
}

run :: proc(buttons: string, limit: int) -> int {
    context.allocator = context.temp_allocator
    buttons := strings.split(buttons, " ")
    results := make(map[int]struct{})

    q: queue.Queue(struct{int, int})
    queue.init(&q)
    queue.push_back(&q, {0, 0})

    for queue.len(q) != 0 {
        nb_press, value := expand_values(queue.pop_front(&q))

        if value in results do continue
        results[value] = {}

        if limit < 0 || nb_press < limit {
            for b in buttons {
                v := press_button(value, b)
                queue.push_back(&q, {nb_press + 1, v})
            }
        }
    }

    total := 0
    for k in results {
        total += k
    }

    return total
}

press_button :: proc(value: int, button: string) -> int {
    c := rune(button[1])

    new_value: int

    switch {
    case c >= '1' && c <= '9' && button[2] == ']':
        new_value = value * 10 + utils.get_digit(c)
    case c == '*':
        new_value = value * utils.get_digit(button[2])
    case c == '/':
        new_value = value / utils.get_digit(button[2])
    case c == 'o':
        new_value = decimal_to_octal(value)
    case c == 'b':
        new_value = value / 10
    case:
        new_value = utils.replace_digit(value, utils.get_digit(button[1]), utils.get_digit(button[4]))
    }

    if new_value > 9999 do return value
    return new_value
}

decimal_to_octal :: proc(value: int) -> int {
    result := 0
    multiplier := 1

    for n := value; n > 0; n /= 8 {
        result += (n % 8) * multiplier
        multiplier *= 10
    }

    return result
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    buttons := "[9] [*9] [/2] [1->9] [oct] [bksp]"
    testing.expect_value(t, part1(buttons), 4268)
    testing.expect_value(t, part2(buttons), 35332647)
}

@(test)
decimal_to_octal_tests :: proc(t: ^testing.T) {
    testing.expect_value(t, decimal_to_octal(0), 0)
    testing.expect_value(t, decimal_to_octal(8), 10)
    testing.expect_value(t, decimal_to_octal(123), 173)
}
