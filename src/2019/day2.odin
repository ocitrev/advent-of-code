package day2

import utils "../utils/odin/aoc"

INPUT :: #load("../../inputs/2019/day2.txt", string)

main :: proc() {
    // https://adventofcode.com/2019/day/2
    utils.print_title(2019, 2, "1202 Program Alarm")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    input := utils.split_integers(INPUT, ",")
    defer delete(input)

    p1 := part1(input[:])
    utils.print_ans(.Part1, p1)
    assert(3_706_713 == p1)

    p2 := part2(input[:])
    utils.print_ans(.Part2, p2)
    assert(8_609 == p2)
}

run_and_get_value :: proc(memory: []int, result: int) -> int {
    cpu := utils.cpu_init(memory)
    defer utils.cpu_delete(&cpu)
    utils.cpu_run(&cpu)
    return cpu.memory[result]
}

run_input :: proc(input: []int, noun: int, verb: int) -> int {
    cpu := utils.cpu_init(input)
    defer utils.cpu_delete(&cpu)
    cpu.memory[1] = noun
    cpu.memory[2] = verb
    utils.cpu_run(&cpu)
    return cpu.memory[0]
}

part1 :: proc(input: []int) -> int {
    return run_input(input, 12, 2)
}

part2 :: proc(input: []int) -> int {
    for noun in 0..<100 {
        for verb in 0..<100 {
            if 19_690_720 == run_input(input, noun, verb) {
                return noun * 100 + verb
            }
        }
    }

    return 0
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    testing.expect_value(t, run_and_get_value([]int{1, 0, 0, 0, 99}, 0), 2)
    testing.expect_value(t, run_and_get_value([]int{2, 3, 0, 3, 99}, 3), 6)
    testing.expect_value(t, run_and_get_value([]int{2, 4, 4, 5, 99, 0}, 5), 9801)
    testing.expect_value(t, run_and_get_value([]int{1, 1, 1, 4, 99, 5, 6, 0, 99}, 0), 30)
}
