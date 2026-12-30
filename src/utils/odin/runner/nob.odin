package runner

import "core:fmt"
import "core:os"
import "core:time"

get_file_timestamp :: proc(file_path: string) -> (result: i64, err: Error) {
    file_time := os.last_write_time_by_name(file_path) or_return
    result = time.time_to_unix_nano(file_time)
    return
}

@(require_results)
needs_rebuild :: proc(target_path: string) -> (result: bool, err: Error) {
    w := os.walker_create(#directory)
    defer os.walker_destroy(&w)

    ts_target := get_file_timestamp(target_path) or_return
    for info in os.walker_walk(&w) {
        _ = os.walker_error(&w) or_return
        ts := get_file_timestamp(info.fullpath) or_return

        if ts > ts_target {
            result = true
            break
        }
    }

    return
}

// fortement inspiré de https://github.com/tsoding/nob.h
@(require_results)
rebuild_self_if_needed :: proc() -> (err: Error) {
    this_exe := os.get_executable_path(context.temp_allocator) or_return
    old_exe := fmt.tprintf("%v.old", this_exe)

    // try to delete, do not warn if it fails
    os.remove(old_exe)

    rebuild := needs_rebuild(this_exe) or_return
    if !rebuild do return

    os.rename(this_exe, old_exe) or_return
    exit_code := build_this_package(this_exe)

    if exit_code == 0 {
        relaunch_self(this_exe) or_return
    } else {
        os.rename(old_exe, this_exe) or_return
        os.exit(exit_code)
    }

    return
}

@(require_results)
build_this_package :: proc(target_path: string) -> int {
    this_file := #file

    command := []string{
        "odin",
        "build",
        os.dir(this_file),
        fmt.tprintf("-out:%v", target_path),
    }

    desc := os.Process_Desc {
        command = command,
        stdin = nil,
        stdout = os.stdout,
        stderr = os.stderr,
    }

    process, start_err := os.process_start(desc)
    if start_err != nil {
        fmt.eprintfln("Failed to execute %v, error: %#v", desc.command[0], start_err)
        return 1
    }

    state, wait_err := os.process_wait(process)
    if wait_err != nil {
        fmt.eprintfln("Failed to wait for process: %v", wait_err)
        return 1
    }

    return state.exit_code
}

@(require_results)
relaunch_self :: proc(exe_path: string) -> (err: Error) {
    command := make([dynamic]string, context.temp_allocator)
    append(&command, exe_path)
    append(&command, ..os.args[1:])

    desc := os.Process_Desc {
        command = command[:],
        stdin = nil,
        stdout = os.stdout,
        stderr = os.stderr,
    }

    process := os.process_start(desc) or_return
    state := os.process_wait(process) or_return
    os.exit(state.exit_code)
}
