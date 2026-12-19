package runner

import "core:crypto/sha2"
import "core:encoding/hex"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:text/match"
import "core:time"

Command :: enum {
    Run,
    Test,
    Check,
}

main :: proc() {
    if len(os.args) < 2 {
        print_usage()
        return
    }

    command := os.args[1]

    switch command {
    case "run":
        run_command(os.args[2:], execute_day)
    case "test":
        run_command(os.args[2:], test_day)
    case "check":
        run_command(os.args[2:], check_day)
    case "help": fallthrough
    case:
        print_usage()
        os.exit(1)
    }
}

global_build_option := BuildMode.Debug

get_build_checksum :: proc(file_path: string) -> string {
    ctx: sha2.Context_256
    sha2.init_256(&ctx)

    aoc_path, _ := os.join_path({"src", "utils", "odin", "aoc"}, context.temp_allocator)
    w := os.walker_create(aoc_path)
    defer os.walker_destroy(&w)

    for info in os.walker_walk(&w) {
        if path, err := os.walker_error(&w); err != nil {
            fmt.eprintfln("failed walking %s: %s", path, err)
            continue
        }

        if !strings.has_suffix(info.fullpath, ".odin") do continue
        if data, read_err := os.read_entire_file_from_path(info.fullpath, context.temp_allocator); read_err == nil {
            sha2.update(&ctx, data)
        }
    }

    if data, read_err := os.read_entire_file_from_path(file_path, context.temp_allocator); read_err == nil {
        sha2.update(&ctx, data)
    }

    file_hash := [32]u8{}
    sha2.final(&ctx, file_hash[:])

    return fmt.tprintf("%v-%s",
        get_build_option(global_build_option),
        hex.encode(file_hash[:], context.temp_allocator),
    )
}

Puzzle :: struct {
    year: int,
    day: int,
    file_path: string,
}

get_year :: proc() -> int {
    now := time.now()
    year, _, _ := time.date(now)
    return year
}

parse_puzzle_file_path :: proc(file_path: string) -> (result: Puzzle, ok: bool) {
    result = Puzzle{file_path = file_path}
    pattern := match.pattern_case_insensitive("[/\\](%d+)[/\\]day(%d+)%.odin")
    matcher := match.matcher_init(file_path, pattern)
    _ = match.matcher_match(&matcher) or_return
    result.year = strconv.parse_int(match.matcher_capture(&matcher, 0)) or_else 0
    result.day = strconv.parse_int(match.matcher_capture(&matcher, 1)) or_else 0
    return result, true
}

fatal_errorf :: proc(format: string, args: ..any) {
    fatal_error(fmt.tprintf(format, ..args))
}

fatal_error :: proc(message: string) {
    fmt.eprintfln("ERROR: %v", message)
    os.exit(1)
}

parse_arguments :: proc(args: []string) -> Puzzle {
    puzzle := Puzzle{}

    for arg in args {
        switch arg {
        case "-h":
            print_run_usage()
            os.exit(1)
        case "--help":
            print_run_usage()
            os.exit(1)
        case "-r", "--release":
            global_build_option = .Release
            continue
        }

        if v, ok := strconv.parse_int(arg); ok {
            if v > 1900 {
                if puzzle.year == 0 {
                    puzzle.year = v
                } else {
                    fatal_errorf("Invalid argument: %v", v)
                }
            } else if puzzle.day == 0 {
                puzzle.day = v
            } else {
                fatal_errorf("Invalid argument: %v", v)
            }
        } else if puzzle, ok = parse_puzzle_file_path(arg); !ok {
            fatal_errorf("Invalid file-path \"%v\"", arg)
        }
    }

    if puzzle.day != 0 && len(puzzle.file_path) == 0 {
        if puzzle.year == 0 do puzzle.year = get_year()
        parts := [?]string{"src", fmt.tprint(puzzle.year), fmt.tprintf("day%v.odin", puzzle.day)}
        puzzle.file_path, _ = os.join_path(parts[:], context.temp_allocator)
    }

    return puzzle
}

CommandProc :: proc(Puzzle)

run_command :: proc(args: []string, command: CommandProc) {
    puzzle := parse_arguments(args)

    if puzzle.year == 0 && puzzle.day == 0 {
        run_command_all(command)
    } else if puzzle.day == 0 {
        run_command_year(command, puzzle.year)
    } else {
        command(puzzle)
    }
}

run_command_all :: proc(command: CommandProc) {
    w := os.walker_create("src")
    defer os.walker_destroy(&w)

    for info in os.walker_walk(&w) {

        if path, err := os.walker_error(&w); err != nil {
            fmt.eprintfln("failed walking %s: %s", path, err)
            continue
        }

        if !strings.has_suffix(info.fullpath, ".odin") do continue
        p := parse_puzzle_file_path(info.fullpath) or_continue
        command(p)
    }
}

run_command_year :: proc(command: CommandProc, year: int) {
    start_dir, _ := os.join_path({"src", fmt.tprint(year)}, context.temp_allocator)
    w := os.walker_create(start_dir)
    defer os.walker_destroy(&w)

    for info in os.walker_walk(&w) {
        if path, err := os.walker_error(&w); err != nil {
            fmt.eprintfln("failed walking %s: %s", path, err)
            continue
        }

        if !strings.has_suffix(info.fullpath, ".odin") do continue
        p := parse_puzzle_file_path(info.fullpath) or_continue
        command(p)
    }
}

execute_day :: proc(puzzle: Puzzle) {
    checksum := get_build_checksum(puzzle.file_path)

    when ODIN_OS == .Windows {
        ext := ".exe"
    } else {
        ext := ""
    }

    parts := [?]string{"build", "odin", fmt.tprintf("%v-%v%v", puzzle.year, puzzle.day, ext)}
    exe_path, _ := os.join_path(parts[:], context.temp_allocator)

    when ODIN_OS == .Windows {
        last_build_path := fmt.tprintf("%v:last-build", exe_path)
    } else {
        last_build_path := fmt.tprintf("%v.last-build", exe_path)
    }

    data, read_err := os.read_entire_file_from_path(last_build_path, context.temp_allocator)

    if read_err != nil || string(data) != checksum {
        odin_build(puzzle.file_path, exe_path)
        _ = os.write_entire_file_from_string(last_build_path, checksum)
    }

    run_exe(exe_path)
}

test_day :: proc(puzzle: Puzzle) {
    desc := os.Process_Desc {
        command = {
            "odin",
            "test",
            puzzle.file_path,
            "-file",
            "-define:ODIN_TEST_LOG_LEVEL=warning",
        },
        stdout = os.stdout,
        stderr = os.stderr,
    }

    process, start_err := os.process_start(desc)
    if start_err != nil {
        fatal_errorf("Failed to execute %v, error: %#v", desc.command[0], start_err)
    }

    _, wait_err := os.process_wait(process)
    if wait_err != nil do fmt.panicf("Failed to execute: %v", wait_err)
}

check_day :: proc(puzzle: Puzzle) {
    desc := os.Process_Desc {
        command = {
            "odin",
            "check",
            puzzle.file_path,
            "-file",
            "-vet",
            "-strict-style",
        },
        stdin = nil,
        stdout = os.stdout,
        stderr = os.stderr,
    }

    process, start_err := os.process_start(desc)

    if start_err != nil {
        fatal_errorf("Failed to execute %v, error: %#v", desc.command[0], start_err)
    }

    _, wait_err := os.process_wait(process)
    if wait_err != nil do fmt.panicf("Failed to execute: %v", wait_err)
}

BuildMode :: enum {
    Debug,
    Release,
}

get_build_option :: proc(mode: BuildMode) -> string {
    switch mode {
    case .Debug:
        return "-debug"
    case .Release:
        return "-o:speed"
    }

    return {}
}

odin_build :: proc(source_file_path, exe_path: string) {
    desc := os.Process_Desc {
        command = {
            "odin",
            "build",
            source_file_path,
            "-file",
            strings.concatenate({"-out:", exe_path}),
            get_build_option(global_build_option),
        },
        stdout = os.stdout,
        stderr = os.stderr,
    }

    os.make_directory_all(os.dir(exe_path))

    process, start_err := os.process_start(desc)
    if start_err != nil {
        fatal_errorf("Failed to execute %v, error: %#v", desc.command[0], start_err)
    }

    state, wait_err := os.process_wait(process)
    if wait_err != nil do fmt.panicf("Failed to execute: %v", wait_err)
    if state.exit_code != 0 do os.exit(state.exit_code)
}

run_exe :: proc(exe_path: string) {
    desc := os.Process_Desc {
        command = {exe_path},
        stdout = os.stdout,
        stderr = os.stderr,
    }

    process, start_err := os.process_start(desc)

    if start_err != nil {
        fatal_errorf("Failed to execute %v, error: %#v", desc.command[0], start_err)
    }

    _, wait_err := os.process_wait(process)
    if wait_err != nil do fmt.panicf("Failed to execute: %v", wait_err)
}

print_usage :: proc() {
    usage := """
    Usage: %v command

    command:
       run          Build and run Odin solutions
       test         Execute tests for Odin solutions
       check        Run Odin's checks
       help         Print help
    """

    fmt.printfln(usage, os.stem(os.args[0]))
}

print_run_usage :: proc() {
    usage := """
    Usage: %v run (<file-path> | <day> [year]) [flags]

    flags:
       -h,--help    Print help
    """

    fmt.printfln(usage, os.stem(os.args[0]))
}
