#requires -version 7

[cmdletbinding()]
param(
    [string]$File
)

set-strictmode -v latest
$ErrorActionPreference = 'stop'


function BuildAndRun
{
    param(
        [string]$File
    )

    $hash = get-filehash $File | select -exp hash

    $year = Split-Path -Leaf (Split-Path -Parent $File)
    $day = if ([io.path]::GetFileNameWithoutExtension($File) -match '\d+$') {
        $matches[0]
    }

    $buildDir = join-path $PSScriptRoot build odin
    $exe = join-path $buildDir "$year-$day.exe"
    $null = New-Item -Type Directory $buildDir -ErrorAction Ignore

    if (test-path $exe) {
        $prev = try { get-content "${exe}:last-build" } catch { $null }
        $needBuild = $hash -ne $prev
    } else {
        $needBuild = $true
    }

    if ($needBuild)
    {
        odin build $File -file -out:$exe -debug

        if ($lastexitcode -ne 0) {
            return
        }

        $hash > "${exe}:last-build"
    }

    & $exe
}


if ($File)
{
    BuildAndRun $File
    return
}

get-childitem day*.odin -rec -pv file | % {
    BuildAndRun $file
}
