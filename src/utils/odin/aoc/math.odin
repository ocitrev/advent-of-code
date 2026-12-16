package utils

import "base:runtime"
import "core:fmt"
import "core:io"
import "core:math"

Coord :: struct {
    x: int,
    y: int,
}

Direction :: enum{
    North,
    East,
    South,
    West,
}

Direction_Vector :: [Direction]Coord{
    .North = Coord{  0, -1 },
    .East  = Coord{  1,  0 },
    .South = Coord{  0,  1 },
    .West  = Coord{ -1,  0 },
}

get_dir_vector :: proc(dir: Direction) -> Coord {
    switch dir {
    case .North: return Direction_Vector[.North]
    case .East: return Direction_Vector[.East]
    case .South: return Direction_Vector[.South]
    case .West: return Direction_Vector[.West]
    }

    panic("Invalid")
}

rotate_90_left_vec :: proc(vec: Coord) -> Coord {
    return Coord{x = vec.y, y = -vec.x}
}

rotate_90_right_vec :: proc(vec: Coord) -> Coord {
    return Coord{x = -vec.y, y = vec.x}
}

rotate_90_left_dir :: proc(dir: Direction) -> Direction {
    switch dir {
    case .North: return .West
    case .East: return .North
    case .South: return .East
    case .West: return .South
    }

    panic("Invalid")
}

rotate_90_right_dir :: proc(dir: Direction) -> Direction {
    switch dir {
    case .North: return .East
    case .East: return .South
    case .South: return .West
    case .West: return .North
    }

    panic("Invalid")
}

rotate_90_left :: proc{
    rotate_90_left_vec,
    rotate_90_left_dir,
}

rotate_90_right :: proc{
    rotate_90_right_vec,
    rotate_90_right_dir,
}

vec_add_dir :: proc(a: Coord, dir: Direction, size: int = 1) -> Coord {
    v := get_dir_vector(dir)
    return Coord{
        x = a.x + v.x * size,
        y = a.y + v.y * size,
    }
}

vec_add_coord :: proc(a, b: Coord) -> Coord {
    return Coord{a.x + b.x, a.y + b.y}
}

vec_add :: proc{
    vec_add_dir,
    vec_add_coord,
}

vec_sub_coord :: proc(a, b: Coord) -> Coord {
    return Coord{a.x - b.x, a.y - b.y}
}

vec_sub :: proc{
    vec_sub_coord,
}

isqrt :: proc(n: int) -> int {
    return int(math.sqrt(f64(n)))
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

custom_formatters: map[typeid]fmt.User_Formatter

@(init)
init_custom_formatters :: proc "contextless" () {
    context = runtime.default_context()
    custom_formatters = make(map[typeid]fmt.User_Formatter)
    fmt.set_user_formatters(&custom_formatters)
    fmt.register_user_formatter(
        type_info_of(Coord).id,
        coord_formatter,
    )
}

@(fini)
delete_custom_formatters :: proc "contextless" () {
    context = runtime.default_context()
    delete(custom_formatters)
}

coord_formatter :: proc(fi: ^fmt.Info, arg: any, verb: rune) -> bool {
    p := cast(^Coord)arg.data

    switch verb {
    case 'v', 's':
        fmt.fmt_int(fi, cast(u64)p.x, true, 8 * size_of(int), 'd')
        io.write_rune(fi.writer, ',', &fi.n)
        fmt.fmt_int(fi, cast(u64)p.y, true, 8 * size_of(int), 'd')
        return true
    }

    return false
}
