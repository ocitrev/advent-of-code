package runner

import "core:fmt"
import "core:mem"
import "core:odin/ast"
import "core:odin/parser"
import "core:os"
import "core:strings"

get_build_output :: proc() -> (build_output, build_output_absolute: string, err: Error) {
    build_output = os.join_path({"build", "odin"}, context.temp_allocator) or_return
    os.make_directory_all(build_output) or_return
    build_output_absolute = os.get_absolute_path(build_output, context.temp_allocator) or_return
    return
}

find_tag :: proc(file_path: string) -> (tag: string, found: bool) {
    arena: mem.Dynamic_Arena
    mem.dynamic_arena_init(&arena)
    defer mem.dynamic_arena_destroy(&arena)
    context.allocator = mem.dynamic_arena_allocator(&arena)

    file_data, read_err := os.read_entire_file(file_path, context.allocator)
    if read_err != nil do return

    file := new(ast.File)
    file.src = cast(string)file_data
    p := parser.default_parser()
    parser.parse_file(&p, file) or_return

    for decl in file.decls {
        vd := decl.derived.(^ast.Value_Decl) or_continue
        for attr in vd.attributes {
            if attr.tok != .At do continue

            source_text := file.src[attr.pos.offset:attr.end.offset]
            if strings.has_prefix(source_text, "@(tag=\"") {
                tag = strings.trim_right(source_text[7:], "\")")
                found = true
                return
            }
        }
    }

    return
}

generate_ninja_file_many_targets :: proc(targets: []Odin_Target) -> (err: Error) {
    build_output, build_output_absolute := get_build_output() or_return
    sb := strings.builder_make(context.temp_allocator)
    ext := get_executable_extension()

    ninja_content := """
        opt = %v
        rule odin-build
            command = odin build $in -file -out:$out -export-dependencies:make -export-dependencies-file:$out.d $opt
            depfile = $out.d
            deps = gcc
        """

    fmt.sbprintfln(&sb, ninja_content, get_build_option())
    fmt.sbprintln(&sb)

    when ODIN_OS == .Windows do add_pdb := global_build_option == .Debug
    else do add_pdb := false

    for target in targets {
        assert(os.is_absolute_path(target.file_path))
        rel_path := os.get_relative_path(build_output_absolute, target.file_path, context.temp_allocator) or_return
        fmt.sbprintf(&sb, "build %v-%v%v", target.year, target.day, ext)

        force_release := false
        if tag, tag_found := find_tag(target.file_path); tag_found {
            force_release = tag == "release"
        }

        if add_pdb && !force_release {
            fmt.sbprintf(&sb, " | %v-%v%v", target.year, target.day, ".pdb")
        }

        fmt.sbprintfln(&sb, ": odin-build %v", rel_path)

        if force_release {
            fmt.sbprintln(&sb, "    opt = -o:speed")
        }
    }

    ninja_file_path := os.join_path({build_output, "build.ninja"}, context.temp_allocator) or_return
    os.write_entire_file(ninja_file_path, strings.to_string(sb)) or_return
    return
}

generate_ninja_file_single_target :: proc(target: Odin_Target) -> (err: Error) {
    if target.day != 0 && target.year != 0 {
        generate_ninja_file_many_targets({target}) or_return
        return
    }

    ext := get_executable_extension()
    build_output, build_output_absolute := get_build_output() or_return
    sb := strings.builder_make(context.temp_allocator)

    assert(os.is_absolute_path(target.file_path))
    rel_path := os.get_relative_path(build_output_absolute, target.file_path, context.temp_allocator) or_return

    ninja_content := """
        rule odin-build
            command = odin build $in -out:$out -export-dependencies:make -export-dependencies-file:$out.d
            depfile = $out.d
            deps = gcc

        build dummy-%v%v: odin-build %v
        """
    fmt.sbprintfln(&sb, ninja_content, os.base(rel_path), ext, rel_path)

    ninja_file_path := os.join_path({build_output, "build.ninja"}, context.temp_allocator) or_return
    os.write_entire_file(ninja_file_path, strings.to_string(sb)) or_return
    return
}

generate_ninja_file :: proc {
    generate_ninja_file_single_target,
    generate_ninja_file_many_targets,
}

build_ninja :: proc() -> (err: Error) {
    build_output := os.join_path({"build", "odin"}, context.temp_allocator) or_return
    desc := os.Process_Desc {
        command = {
            "ninja",
            "-C",
            build_output,
            "--quiet",
        },
        stdout = os.stdout,
        stderr = os.stderr,
    }

    process := os.process_start(desc) or_return
    state := os.process_wait(process) or_return
    if state.exit_code != 0 do os.exit(state.exit_code)
    return
}

needs_ninja :: proc(command: Command) -> bool {
    return command == .Run
}
