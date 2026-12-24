#requires -version 7

[cmdletbinding()]
param()

$debug = $true

$sources = Join-Path $PSScriptRoot src
$build_output = Join-Path $PSScriptRoot build odin

if ($IsWindows) {
    $exe_ext = '.exe'
} else {
    $exe_ext = ''
}

$aoc_utils = Join-Path $sources utils odin aoc
$runner = Join-Path $sources utils odin runner
$odin_build_flag = if ($debug) { '-debug' } else { '-o:speed' }

$ninja_file = @"
odin_flag = -file
test_name = test$exe_ext
aoc_utils = $([IO.Path]::GetRelativePath($build_output, $aoc_utils))
runner = $([IO.Path]::GetRelativePath($build_output, $runner))

rule odin
    command = odin build `$in `$odin_flag -out:`$out $odin_build_flag

rule run
    command = ./`$in

rule test
    command = odin test `$in `$odin_flag -out:`$test_name -define:ODIN_TEST_LOG_LEVEL=warning

rule check
    command = odin check `$in `$odin_flag -vet -strict-style

build check-utils: check `$aoc_utils
    odin_flag =

build check-runner: check `$runner
    odin_flag =

build test-utils: test `$aoc_utils
    test_name = test-aoc$exe_ext
    odin_flag =

"@

$ninja_file += "`nbuild aoc_dep: phony"
get-childitem $aoc_utils -pv file | %{
    $p = [IO.Path]::GetRelativePath($aoc_utils, $file.fullname)
    $ninja_file += " $(join-path '$aoc_utils' $p)"
}

$all = @()

get-childitem $sources -rec -filter day*.odin -pv file | %{

    if ($file.name -match 'day(\d+)') {
        $day = $matches[1]
    }

    $year = split-path -leaf (split-path -parent $file)
    $p = [IO.Path]::GetRelativePath($build_output, $file.fullname)

    $target = "$year-$day$exe_ext"
    $other = if ($debug) { " | $year-$day.pdb" } else { '' }

    $proj = @"
build $target${other}: odin $p | aoc_dep
"@

    $p = [pscustomobject]@{
        Source=$p
        Target=$target
        Year=[int]$year
        Day=[int]$day
    }
    $all += $p

    $ninja_file += "`n$proj"
}


$ninja_file += @"
`nbuild all: phony $($all.Target)
default all

"@

$run_all = "build run: phony"
$check_all = "build check: phony check-utils"
$test_all = "build test: phony test-utils"

$all | sort-object year -unique | %{
    $year = $_.year

    $run_year = "build run-${year}: phony"
    $check_year = "build check-${year}: phony"
    $test_year = "build test-${year}: phony"

    $all | ?{ $_.year -eq $year } | sort-object day | %{
        $y = $_.year
        $d = $_.day
        $ninja_file += "`nbuild run-$y-${d}: run $y-$d$exe_ext"
        $ninja_file += "`nbuild check-$y-${d}: check $($_.source)"
        $ninja_file += "`nbuild test-$y-${d}: test $($_.source)`n    test_name = test-$y-$d.exe"

        $run_year += " run-$y-$d"
        $check_year += " check-$y-$d"
        $test_year += " test-$y-$d"
    }

    $ninja_file += "`n$run_year"
    $ninja_file += "`n$check_year"
    $ninja_file += "`n$test_year"

    $run_all += " run-${year}"
    $check_all += " check-${year}"
    $test_all += " test-${year}"
}

$ninja_file += @"
`n$run_all
$check_all
$test_all
"@

$ninja_filepath = Join-Path $build_output build.ninja
$ninja_file | set-content $ninja_filepath
