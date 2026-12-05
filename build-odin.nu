def main [] {
    help main
}

def "main run" [
    file_or_day
    year: int = 2026
    -r
] {
    # TODO(eb): convertir en Odin
    mut file = $file_or_day
    mut y = $year | into string
    mut d = '0'

    if ($file_or_day | describe) == 'int' {
        $file = $'src/($year)/day($file_or_day).odin'
        $d = $file_or_day | into string
    } else {
        const PATTERN = '(?i)src[/\\](\d+)[/\\]day(\d+)\.odin$'
        let parsed = $file_or_day | parse --regex $PATTERN
        $y = ($parsed.capture0 | first)
        $d = ($parsed.capture1 | first)
    }

    let is_windows = (sys host).name == 'Windows'

    let opt = if $r { '-o:speed' } else { '-debug' }
    let hash = open $file | hash sha256
    let expected_hash = $opt ++ '-' ++ $hash
    let ext = if $is_windows { '.exe' } else { '' }
    let exe = [build odin $'($y)-($d)($ext)'] | path join
    let sep = if $is_windows { ':' } else { '.' }
    let hash_file = $exe ++ $sep ++ 'last-build'
    let hash_on_disk = try { open $hash_file } catch { '' }
    let need_build = $expected_hash != $hash_on_disk

    if $need_build {
        mkdir build/odin
        ^odin build $file -file $opt $'-out:($exe)'
        $expected_hash | save $hash_file -f
    }

    run-external $exe
}

def odin --wrapped [
    command: string
    file_or_day
    year: int = 2026
    ...rest
] {
    mut file = $file_or_day

    if ($file_or_day | describe) == 'int' {
        $file = $"src/($year)/day($file_or_day).odin"
    }

    ^odin $command $file -file ...$rest
}

def "main build" [
    file_or_day
    year: int = 2026
] {
    odin build $file_or_day $year
}

def "main test" [
    file_or_day
    year: int = 2026
] {
    odin test $file_or_day $year -define:ODIN_TEST_LOG_LEVEL=warning
}

def "main check" [
    file_or_day
    year: int = 2026
] {
    odin check $file_or_day $year -vet -strict-style
}
