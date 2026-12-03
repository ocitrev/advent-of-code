#!/usr/bin/env pwsh
#requires -version 7

[cmdletbinding()]
param(
    [string]$File,
    [switch]$Test,
    [switch]$Release
)

set-strictmode -v latest
$ErrorActionPreference = 'stop'

function BuildAndRun
{
    param(
        [string]$File
    )

    $mode = if ($Release) { '-o:speed' } else { '-debug' }
    $hash = get-filehash $File | select -exp hash
    $hash = "$mode-$hash"

    $year = Split-Path -Leaf (Split-Path -Parent $File)
    $day = if ([io.path]::GetFileNameWithoutExtension($File) -match '\d+$') {
        $matches[0]
    }

    $buildDir = join-path $PSScriptRoot build odin

    if ($IsWindows) {
        $exe = join-path $buildDir "$year-$day.exe"
        $lastBuild = "${exe}:last-build"
    } else {
        $exe = join-path $buildDir "$year-$day"
        $lastBuild = "${exe}.last-build"
    }

    $null = New-Item -Type Directory $buildDir -ErrorAction Ignore

    if (test-path $exe) {
        $prev = try { get-content $lastBuild } catch { $null }
        $needBuild = $hash -ne $prev
    } else {
        $needBuild = $true
    }

    if ($needBuild)
    {
        $odinArgs = @(
            'build'
            $File
            '-file'
            "-out:$exe"
            $mode
        )

        write-verbose "odin $($odinArgs -join ' ')"
        odin @odinArgs

        if ($lastexitcode -ne 0) {
            return
        }

        Set-Content -Path $lastBuild -Value $hash -NoNewLine
    }

    & $exe
}

if ($Test)
{
    $odinArgs = @(
        'test'
        $File
        '-file'
        '-define:ODIN_TEST_LOG_LEVEL=warning'
        '-debug'
    )
    write-verbose "odin $($odinArgs -join ' ')"
    odin @odinArgs
    exit 1
}

if ($File)
{
    BuildAndRun $File
    return
}

get-childitem day*.odin -rec -pv file | % {
    BuildAndRun $file
}
