package utils

import "core:sys/windows"

foreign import user32 "system:User32.lib"
foreign import kernel32 "system:Kernel32.lib"

@(default_calling_convention = "system")
foreign user32 {
    OpenClipboard :: proc(hwnd: rawptr) -> i32 ---
    CloseClipboard :: proc() -> i32 ---
    EmptyClipboard :: proc() -> i32 ---
    RegisterClipboardFormatW :: proc(name: cstring16) -> u32 ---
    SetClipboardData :: proc(format: u32, handle: rawptr) -> rawptr ---
}

@(default_calling_convention = "system")
foreign kernel32 {
    GetLastError :: proc() -> u32 ---
    GlobalAlloc :: proc(flags: u32, size: uint) -> rawptr ---
    GlobalLock :: proc(handle: rawptr) -> rawptr ---
    GlobalUnlock :: proc(handle: rawptr) -> i32 ---
    GlobalFree :: proc(handle: rawptr) -> rawptr ---
    SwitchToThread :: proc() -> i32 ---
    GetStdHandle :: proc(handle: u32) -> rawptr ---
    GetConsoleMode :: proc(handle: rawptr, mode: ^u32) -> i32 ---
    SetConsoleMode :: proc(handle: rawptr, mode: u32) -> i32 ---
}

GMEM_MOVEABLE :: u32(0x0002)
CF_UNICODETEXT :: u32(13)

open_clipboard :: proc() -> bool {
    if OpenClipboard(nil) != 0 {
        return true
    }

    // Retry if another application currently owns the clipboard.
    if GetLastError() == 5 {
        for _ in 0..<3 {
            SwitchToThread()

            if OpenClipboard(nil) != 0 {
                return true
            }
        }
    }

    return false
}

register_clipboard_format :: proc(name: string) -> u32 {
    wide := windows.utf8_to_wstring(name, context.temp_allocator)
    return RegisterClipboardFormatW(wide)
}

set_clipboard_memory :: proc(format: u32, size: uint, src: rawptr) -> bool {
    mem := GlobalAlloc(GMEM_MOVEABLE, size)
    if mem == nil do return false

    locked := GlobalLock(mem)
    if locked == nil {
        GlobalFree(mem)
        return false
    }

    dst := ([^]u8)(locked)
    source := ([^]u8)(src)
    copy(dst[:size], source[:size])
    GlobalUnlock(mem)

    if SetClipboardData(format, mem) == nil {
        GlobalFree(mem)
        return false
    }

    // Windows owns the memory now.
    return true
}

set_clipboard_dword :: proc(format: u32, value: u32) -> bool {
    value := value
    return set_clipboard_memory(format, size_of(u32), rawptr(&value))
}

set_clipboard_platform :: proc(text: string) -> bool {
    if len(text) == 0 do return true

    if !open_clipboard() do return false
    defer CloseClipboard()

    if EmptyClipboard() == 0 do return false

    formats := [?]string {
        "ExcludeClipboardContentFromMonitorProcessing",
        "CanIncludeInClipboardHistory",
        "CanUploadToCloudClipboard",
    }

    for format in formats {
        id := register_clipboard_format(format)
        if id == 0 do return false
        if !set_clipboard_dword(id, 0) do return false
    }

    wide := windows.utf8_to_wstring(text, context.temp_allocator)
    wide16 := string16(wide)
    wide_slice := transmute([]u16)wide16

    // Include the terminating UTF-16 zero.
    size := uint((len(wide_slice) + 1) * size_of(u16))
    mem := GlobalAlloc(GMEM_MOVEABLE, size)
    if mem == nil do return false

    locked := GlobalLock(mem)
    if locked == nil {
        GlobalFree(mem)
        return false
    }

    dst := ([^]u16)(locked)
    copy(dst[:len(wide_slice)], wide_slice)
    dst[len(wide_slice)] = 0
    GlobalUnlock(mem)

    if SetClipboardData(CF_UNICODETEXT, mem) == nil {
        GlobalFree(mem)
        return false
    }

    return true
}
