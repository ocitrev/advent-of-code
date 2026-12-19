package day6

import utils "../utils/odin/aoc"
import "core:strconv"
import "core:strings"

INPUT :: #load("../../inputs/2026/day6.txt", string)

main :: proc() {
    // https://adventofcode.com/2026/day/6
    utils.print_title(2026, 6, "Obscured Airfield")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    grid := grid_parse(INPUT)
    defer grid_delete(grid)

    part1 := part1(grid)
    utils.print_ans(.Part1, part1)
    assert(397 == part1)

    part2 := part2(grid, 2026, {47, 30}, {29, 59}, {56, 35})
    utils.print_ans(.Part2, part2)
    assert({27,49} == part2)
}

Coord :: utils.Coord
Direction :: utils.Direction
IntSet :: map[int]struct{}
Lights :: map[int]IntSet
Distances :: map[int]int

Grid :: struct {
    size: int,
    by_id: map[int]Coord,
    by_pos: map[Coord]int,
}

grid_delete :: proc(grid: Grid) {
    delete(grid.by_id)
    delete(grid.by_pos)
}

grid_parse :: proc(input: string) -> Grid {
    alloc := context.allocator
    context.allocator = context.temp_allocator

    lights := make(Lights)
    input := input
    for line in strings.split_lines_iterator(&input) {
        parts := strings.split(line, "-")
        from := strconv.parse_int(parts[0]) or_else 0

        for to in strings.split_iterator(&parts[1], ",") {
            to := strconv.parse_int(to) or_else 0
            add_light(&lights, from, to)
        }
    }

    corners := [4]int{}
    last := 0

    for k,v in lights {
        if len(v) == 2 {
            corners[last] = k
            last += 1
        }
    }

    grid := Grid{size = utils.isqrt(len(lights)) - 1}
    next := corners[0]
    p := Coord{0, 0}

    remain := make(map[int]struct{}, context.temp_allocator)
    grid.by_pos = make(map[Coord]int, alloc)
    grid.by_id = make(map[int]Coord, alloc)

    for l in lights {
        remain[l] = {}
    }

    dir := Direction.East
    limit := 0

    for len(remain) != 0 {
        assert(next != -1)

        grid.by_id[next] = p
        grid.by_pos[p] = next
        delete_key(&remain, next)

        #partial switch dir {
        case .East:
            if p.x == grid.size - limit {
                dir = utils.rotate_90_right(dir)
            }
        case .South:
            if p.y == grid.size - limit {
                dir = utils.rotate_90_right(dir)
            }
        case .West:
            if p.x == limit {
                dir = utils.rotate_90_right(dir)
            }
        case .North:
            if p.y == limit + 1 {
                limit += 1
                dir = utils.rotate_90_right(dir)
            }
        }

        p = utils.vec_add(p, dir)

        for n in lights[utils.exchange(&next, -1)] {
            if n not_in remain do continue
            if limit == 0 {
                if need_corner(dir, p, grid.size) {
                    if len(lights[n]) != 2 do continue
                } else if len(lights[n]) > 3 {
                    continue
                }
            } else {
                adj := utils.vec_add(p, utils.rotate_90_left(dir))
                if n not_in lights[grid.by_pos[adj]] do continue
            }

            next = n
            break
        }
    }

    return grid
}

add_light :: proc(lights: ^Lights, from, to: int) {
    set, found := lights[from]
    if !found do set = make(IntSet)
    set[to] = {}
    lights[from] = set

    set, found = lights[to]
    if !found do set = make(IntSet)
    set[from] = {}
    lights[to] = set
}

need_corner :: proc(dir: Direction, p: Coord, size: int) -> bool {
    #partial switch dir {
    case .East:
        return p.x == size
    case .South:
        return p.y == size
    case .West:
        return p.x == 0
    case .North:
        break
    }

    return false
}

flip_grid :: proc(grid: ^map[int]Coord, size: int) {
    for id,pos in grid {
        grid[id] = Coord{
            x = size - pos.x,
            y = pos.y,
        }
    }
}

rotate_grid :: proc(grid: ^map[int]Coord, size: int) {
    for id,pos in grid {
        grid[id] = Coord{
            x = pos.y,
            y = size - pos.x,
        }
    }
}

part1 :: proc(grid: Grid) -> int {
    center := Coord{grid.size / 2, grid.size / 2}
    return grid.by_pos[center]
}

part2 :: proc(grid: Grid, target: int, id_1, id_2, id_3: Coord) -> Coord {
    grid := grid

    for _ in 0..<2 {
        for _ in 0..<4 {
            delta_1 := utils.vec_sub(id_1, grid.by_id[1])
            delta_2 := utils.vec_sub(id_2, grid.by_id[2])
            delta_3 := utils.vec_sub(id_3, grid.by_id[3])

            if delta_1 == delta_2 && delta_2 == delta_3 {
                return utils.vec_add(grid.by_id[target], delta_1)
            }

            rotate_grid(&grid.by_id, grid.size)
        }

        flip_grid(&grid.by_id, grid.size)
    }

    return {}
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    example := """
        7-8
        6-9,8
        1-4,6
        5-7,6,2
        9-2,4
        3-1
        8-3
        """

    grid := grid_parse(example)
    defer grid_delete(grid)

    testing.expect_value(t, part1(grid), 6)
    testing.expect_value(t, part2(grid, 7, {11, 20}, {10, 22}, {12, 20}), {12, 22})
}
