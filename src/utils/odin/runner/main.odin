package runner

import "core:fmt"
import "core:os"
import "core:slice"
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
    rebuild_self_if_needed()

    if len(os.args) < 2 {
        print_usage()
        return
    }

    command := os.args[1]

    switch command {
    case "run":
        run_command(os.args[2:], .Run)
    case "test":
        run_command(os.args[2:], .Test)
    case "check":
        run_command(os.args[2:], .Check)
    case "help": fallthrough
    case:
        print_usage()
        os.exit(1)
    }
}

global_build_option := Build_Mode.Debug

Odin_Target :: struct {
    year: int,
    day: int,
    file_path: string,
}

@(require_results)
get_year :: proc() -> int {
    now := time.now()
    year, _, _ := time.date(now)
    return year
}

@(require_results)
parse_puzzle_file_path :: proc(file_path: string, allocator := context.temp_allocator) -> (result: Odin_Target, ok: bool) {
    if os.is_absolute_path(file_path) {
        result.file_path = strings.clone(file_path, allocator)
    } else {
        result.file_path, _ = os.get_absolute_path(file_path, allocator)
    }

    pattern := match.pattern_case_insensitive("[/\\](%d+)[/\\]day(%d+)%.odin", allocator=allocator)
    matcher := match.matcher_init(file_path, pattern)
    _ = match.matcher_match(&matcher) or_return
    result.year = strconv.parse_int(match.matcher_capture(&matcher, 0)) or_else 0
    result.day = strconv.parse_int(match.matcher_capture(&matcher, 1)) or_else 0
    return result, true
}

@(require_results)
parse_utils_file_path :: proc(file_path: string) -> (result: Odin_Target, ok: bool) {
    switch d := os.dir(file_path); os.base(d) {
    case "runner", "aoc":
        ok = true
        result.file_path, _ = os.get_absolute_path(d, context.temp_allocator)
    }

    return
}

fatal_errorf :: proc(format: string, args: ..any) {
    fatal_error(fmt.tprintf(format, ..args))
}

fatal_error :: proc(message: string) {
    fmt.eprintfln("ERROR: %v", message)
    os.exit(1)
}

@(require_results)
parse_arguments :: proc(args: []string) -> Odin_Target {
    target := Odin_Target{}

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
                if target.year == 0 {
                    target.year = v
                } else {
                    fatal_errorf("Invalid argument: %v", v)
                }
            } else if target.day == 0 {
                target.day = v
            } else {
                fatal_errorf("Invalid argument: %v", v)
            }
        } else if target, ok = parse_puzzle_file_path(arg); !ok {
            target, ok = parse_utils_file_path(arg)

            if !ok {
                fatal_errorf("Invalid file-path \"%v\"", arg)
            }
        }
    }

    if target.day != 0 && len(target.file_path) == 0 {
        if target.year == 0 do target.year = get_year()
        parts := []string{"src", fmt.tprint(target.year), fmt.tprintf("day%v.odin", target.day)}
        target.file_path, _ = os.join_path(parts[:], context.temp_allocator)
        target.file_path, _ = os.get_absolute_path(target.file_path, context.temp_allocator)
    }

    return target
}

run_command :: proc(args: []string, command: Command) {
    target := parse_arguments(args)

    if len(target.file_path) == 0 {
        if target.year == 0 && target.day == 0 {
            run_command_all(command)
            return
        }

        if target.day == 0 {
            run_command_year(command, target.year)
            return
        }
    }

    if needs_ninja(command) {
        generate_ninja_file(target)
        build_ninja()
    }

    run_command_target(command, target)
}

Run_Option :: enum {
    None,
    Batch,
}

run_command_target :: proc(command: Command, target: Odin_Target, run_option := Run_Option.None) {
    switch command {
    case .Run:
        execute_day(target, run_option)
    case .Check:
        check_day(target)
    case .Test:
        test_day(target)
    }
}

sort_targets :: proc(targets: []Odin_Target) {
    slice.sort_by(targets, proc(a, b: Odin_Target) -> bool {
        if a.year < b.year do return true
        if a.year > b.year do return false
        return a.day < b.day
    })
}

run_command_all :: proc(command: Command) {
    w := os.walker_create("src")
    defer os.walker_destroy(&w)

    targets := make([dynamic]Odin_Target, context.temp_allocator)

    for info in os.walker_walk(&w) {
        if path, err := os.walker_error(&w); err != nil {
            fmt.eprintfln("failed walking %s: %s", path, err)
            continue
        }

        if !strings.has_suffix(info.fullpath, ".odin") do continue
        target := parse_puzzle_file_path(info.fullpath) or_continue
        append(&targets, target)
    }

    sort_targets(targets[:])

    if needs_ninja(command) {
        generate_ninja_file(targets[:])
        build_ninja()
    }

    for target in targets {
        run_command_target(command, target, .Batch)
    }
}

run_command_year :: proc(command: Command, year: int) {
    start_dir, _ := os.join_path({"src", fmt.tprint(year)}, context.temp_allocator)
    w := os.walker_create(start_dir)
    defer os.walker_destroy(&w)

    targets := make([dynamic]Odin_Target, context.temp_allocator)

    for info in os.walker_walk(&w) {
        if path, err := os.walker_error(&w); err != nil {
            fmt.eprintfln("failed walking %s: %s", path, err)
            continue
        }

        if !strings.has_suffix(info.fullpath, ".odin") do continue
        target := parse_puzzle_file_path(info.fullpath) or_continue
        append(&targets, target)
    }

    sort_targets(targets[:])

    if needs_ninja(command) {
        generate_ninja_file(targets[:])
        build_ninja()
    }

    for target in targets {
        run_command_target(command, target, .Batch)
    }
}

@(require_results)
get_executable_extension :: proc() -> string {
    when ODIN_OS == .Windows {
        return ".exe"
    } else {
        return ""
    }
}

execute_day :: proc(target: Odin_Target, run_option: Run_Option) {
    if target.year == 0 && target.day == 0 {
        fmt.println("WARNING: Nothing to run")
        return
    }

    parts := []string{
        "build",
        "odin",
        fmt.tprintf("%v-%v%v", target.year, target.day, get_executable_extension()),
    }

    exe_path, _ := os.join_path(parts[:], context.temp_allocator)
    run_exe(exe_path, run_option)
}

test_day :: proc(target: Odin_Target) {
    command := []string{
        "odin",
        "test",
        target.file_path,
        "-define:ODIN_TEST_LOG_LEVEL=warning",
        "-file",
    }

    if target.year == 0 && target.day == 0 {
        command, _ = slice.split_last(command)
    }

    desc := os.Process_Desc {
        command = command,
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

check_day :: proc(target: Odin_Target) {
    command := []string{
        "odin",
        "check",
        target.file_path,
        "-vet",
        "-strict-style",
        "-file",
    }

    if target.year == 0 && target.day == 0 {
        command, _ = slice.split_last(command)
    }

    desc := os.Process_Desc {
        command = command,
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

Build_Mode :: enum {
    Debug,
    Release,
}

@(require_results)
get_build_option :: proc() -> string {
    switch global_build_option {
    case .Debug:
        return "-debug"
    case .Release:
        return "-o:speed"
    }

    return {}
}

run_exe :: proc(exe_path: string, option: Run_Option) {
    desc := os.Process_Desc {
        command = {exe_path},
        stdout = os.stdout,
        stderr = os.stderr,
    }

    if option == .Batch do os.set_env("AOC_BATCH", "1")
    defer if option == .Batch do os.unset_env("AOC_BATCH")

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
