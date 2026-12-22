#Requires AutoHotkey v2.0
#SingleInstance Force

; ----------------------------------------------------------------- state
; Set ScratchDebug := true to see a tooltip describing what each Win+D / Win+M press did.
ScratchDebug := false
Pending := Map()      ; exe -> state of an app that was just launched and is still loading
HiddenWins := Map()   ; hwnd -> true, windows hidden by the scratchpad (shown again on exit)

LastApp := Map()     ; exe -> window that had focus before the scratchpad opened
Watching := Map()    ; hwnd -> timer that waits for the scratchpad window to close

OnExit(ShowHiddenOnExit)

; Hide primary and secondary taskbars (plus any StartAllBack translucent layer) immediately on launch
HideTaskbar() {
    prev := A_DetectHiddenWindows
    DetectHiddenWindows true
    for cls in ["Shell_TrayWnd", "Shell_SecondaryTrayWnd", "SIBTranslucentLayer"] {
        if WinExist("ahk_class " cls)
            WinHide("ahk_class " cls)
    }
    DetectHiddenWindows prev   ; do not leak the setting into hotkey threads
}

ShowTaskbar() {
    prev := A_DetectHiddenWindows
    DetectHiddenWindows true
    for cls in ["Shell_TrayWnd", "Shell_SecondaryTrayWnd", "SIBTranslucentLayer"] {
        if WinExist("ahk_class " cls)
            WinShow("ahk_class " cls)
    }
    DetectHiddenWindows prev
}

; Ensure masir runs automatically after login so komorebi finishes initializing first
EnsureMasir() {
    if ProcessExist("masir.exe")
        return
    ; winget normally installs masir under Program Files; try a per-user install as well
    candidates := [
        A_ProgramFiles "\masir\bin\masir.exe",
        EnvGet("LOCALAPPDATA") "\Programs\masir\bin\masir.exe"
    ]
    for path in candidates {
        if FileExist(path) {
            try Run('"' path '"', , "Hide")
            return
        }
    }
    ; last resort: rely on PATH
    try Run("masir.exe", , "Hide")
}

HideTaskbar()
; Re-run after 300ms and 1000ms in case explorer.exe finishes loading late at login
SetTimer(HideTaskbar, -300)
SetTimer(HideTaskbar, -1000)

; Launch masir 2 seconds after login
SetTimer(EnsureMasir, -2000)

; Press Win + Alt + T to toggle taskbar visibility
#!t:: {
    static hidden := true
    hidden := !hidden
    if hidden
        HideTaskbar()
    else
        ShowTaskbar()
}

; --- Core App Keybinds ---
; Tapping Win alone opens Flow Launcher (Alt+Space). Win + <key> combos are not affected.
~LWin::Send "{Blind}{vkE8}"   ; mask key so the Start menu does not open
~LWin up:: {
    if (A_PriorKey = "LWin")
        Send "!{Space}"
}
#t::Run "wt"
#w::Run "chrome"
#+w::Run "chrome --incognito"
#c::Run "code"
#e::Run '"C:\Program Files\winrust-files\rs-files.exe"'

; --- Komorebi & YASB Keybinds (Caelestia Style) ---
#1::Run "komorebic focus-workspace 0", , "Hide"
#2::Run "komorebic focus-workspace 1", , "Hide"
#3::Run "komorebic focus-workspace 2", , "Hide"
#4::Run "komorebic focus-workspace 3", , "Hide"
#5::Run "komorebic focus-workspace 4", , "Hide"
#6::Run "komorebic focus-workspace 5", , "Hide"
#7::Run "komorebic focus-workspace 6", , "Hide"
#8::Run "komorebic focus-workspace 7", , "Hide"
#9::Run "komorebic focus-workspace 8", , "Hide"
#!1::Run "komorebic move-to-workspace 0", , "Hide"
#!2::Run "komorebic move-to-workspace 1", , "Hide"
#!3::Run "komorebic move-to-workspace 2", , "Hide"
#!4::Run "komorebic move-to-workspace 3", , "Hide"
#!5::Run "komorebic move-to-workspace 4", , "Hide"
#!6::Run "komorebic move-to-workspace 5", , "Hide"
#!7::Run "komorebic move-to-workspace 6", , "Hide"
#!8::Run "komorebic move-to-workspace 7", , "Hide"
#!9::Run "komorebic move-to-workspace 8", , "Hide"
#q::Run "komorebic close", , "Hide"
#f::Run "komorebic toggle-monocle", , "Hide"
#v::Run "komorebic toggle-float", , "Hide"
#+r::Run "komorebic retile", , "Hide"
#b::Run "yasbc toggle-bar", , "Hide"

; --- Window Keybinds ---
#Left::Run "komorebic focus left", , "Hide"
#Right::Run "komorebic focus right", , "Hide"
#Up::Run "komorebic focus up", , "Hide"
#Down::Run "komorebic focus down", , "Hide"
#+Left::Run "komorebic move left", , "Hide"
#+Right::Run "komorebic move right", , "Hide"
#+Up::Run "komorebic move up", , "Hide"
#+Down::Run "komorebic move down", , "Hide"
#!Left::Run "komorebic resize-axis horizontal decrease", , "Hide"
#!Right::Run "komorebic resize-axis horizontal increase", , "Hide"
#!Up::Run "komorebic resize-axis vertical decrease", , "Hide"
#!Down::Run "komorebic resize-axis vertical increase", , "Hide"
#.::Run "komorebic cycle-monitor next", , "Hide"
#,::Run "komorebic cycle-monitor previous", , "Hide"
#+.::Run "komorebic cycle-move-to-monitor next", , "Hide"
#+,::Run "komorebic cycle-move-to-monitor previous", , "Hide"
#/:: {
    MsgBox(
        "Blue Aqua Marine Shortcuts:`n`n"
        "Win         : Flow Launcher`n"
        "Win + T/W/C/E : Terminal / Chrome / Code / Explorer`n"
        "Win + D / M : Scratchpad Discord / Spotify`n"
        "Win + B     : Toggle YASB Bar`n"
        "Win + 1..9  : Focus Workspace (Win+Alt+1..9 Move)`n"
        "Win + Q/F/V : Close / Monocle / Float`n"
        "Win + Arrow : Focus Window (+Shift Move, +Alt Resize)`n"
        "Win + . / , : Focus Monitor (+Shift Move to Monitor)`n"
        "Win + Shift + R : Retile Komorebi",
        "Keybind Cheat Sheet"
    )
}

; --- Scratchpad ---
; Press once: open / show the app on top of everything. Press again while it is focused: hide it.
; ratio 0 = fill the work area, 0.8 = 80 % window centered.
; Nothing here blocks the hotkey: waiting for a freshly launched app is done with a timer.
Scratchpad(exe, launch, fallback := "", ratio := 0) {
    static ruled := Map()
    if !ruled.Has(exe) {
        ruled[exe] := true
        try Run("komorebic float-rule exe " exe, , "Hide")   ; keep it out of tiling
    }

    ; remember where the focus was, so it can go back there afterwards
    if (front := WinExist("A")) {
        try {
            if (WinGetProcessName("ahk_id " front) != exe)
                LastApp[exe] := front
        }
    }

    hwnd := FindMain(exe)
    if !hwnd {
        Tip(exe ": launching")
        LaunchApp(exe, launch, fallback, ratio)
        return
    }

    id := "ahk_id " hwnd
    prev := A_DetectHiddenWindows
    DetectHiddenWindows true
    try {
        shown := (WinGetStyle(id) & 0x10000000) && (WinGetMinMax(id) != -1)
        if (shown && WinActive(id)) {
            Tip(exe ": hide")
            HideWin(hwnd)
        } else {
            Tip(exe ": show")
            ShowWin(hwnd, ratio)
        }
    } finally {
        DetectHiddenWindows prev
    }
}

; Start the app, then place its window as soon as it appears (max 30 s, never blocks)
LaunchApp(exe, launch, fallback, ratio) {
    if Pending.Has(exe)
        return
    ok := false
    try {
        Run launch
        ok := true
    }
    if (!ok && fallback != "") {
        try {
            Run fallback
            ok := true
        }
    }
    if !ok {
        Tip(exe ": could not launch")
        return
    }
    st := {exe: exe, ratio: ratio, deadline: A_TickCount + 30000}
    st.fn := WaitTick.Bind(st)
    Pending[exe] := st
    SetTimer(st.fn, 250)
}

WaitTick(st) {
    if !Pending.Has(st.exe)
        return
    hwnd := FindMain(st.exe, 500, 400)   ; ignore small splash / updater windows
    if hwnd {
        StopWait(st)
        ShowWin(hwnd, st.ratio)
        return
    }
    if (A_TickCount > st.deadline)
        StopWait(st)
}

StopWait(st) {
    SetTimer(st.fn, 0)
    if Pending.Has(st.exe)
        Pending.Delete(st.exe)
}

; Best candidate for the app's real window: has a title, is not a tool window, is big enough
; (or minimized). Visible windows win over hidden ones; bigger wins over smaller.
FindMain(exe, minW := 400, minH := 300) {
    prev := A_DetectHiddenWindows
    DetectHiddenWindows true
    best := 0
    bestScore := -1
    try {
        for hwnd in WinGetList("ahk_exe " exe) {
            id := "ahk_id " hwnd
            if (WinGetTitle(id) = "")
                continue
            if (WinGetExStyle(id) & 0x80)      ; WS_EX_TOOLWINDOW
                continue
            minimized := (WinGetMinMax(id) = -1)
            WinGetPos(, , &w, &h, id)
            if (!minimized && (w < minW || h < minH))
                continue
            visible := (WinGetStyle(id) & 0x10000000) ? 1 : 0   ; WS_VISIBLE
            area := minimized ? 0 : w * h
            score := visible * 1000000000 + area
            if (score > bestScore) {
                best := hwnd
                bestScore := score
            }
        }
    } finally {
        DetectHiddenWindows prev
    }
    return best
}

ShowWin(hwnd, ratio) {
    id := "ahk_id " hwnd
    prev := A_DetectHiddenWindows
    DetectHiddenWindows true
    try {
        if (WinGetMinMax(id) = -1)
            WinRestore id
        WinShow id
        if HiddenWins.Has(hwnd)
            HiddenWins.Delete(hwnd)
        PlaceWin(hwnd, ratio)
        WinActivate id
        try WatchClose(hwnd, WinGetProcessName(id))
    } finally {
        DetectHiddenWindows prev
    }
    ; Some apps restore their old bounds a moment after showing, so place once more
    SetTimer(PlaceWin.Bind(hwnd, ratio, true), -900)
}

; Works for every way of closing: Win+D, Win+Q, Alt+F4 or the app's own button
WatchClose(hwnd, exe) {
    if Watching.Has(hwnd)
        return
    fn := CheckClosed.Bind(hwnd, exe)
    Watching[hwnd] := fn
    SetTimer(fn, 150)
}

CheckClosed(hwnd, exe) {
    if !Watching.Has(hwnd)
        return
    id := "ahk_id " hwnd
    prev := A_DetectHiddenWindows
    DetectHiddenWindows true
    open := false
    try open := WinExist(id) && (WinGetStyle(id) & 0x10000000) && (WinGetMinMax(id) != -1)
    DetectHiddenWindows prev
    if open
        return
    SetTimer(Watching[hwnd], 0)
    Watching.Delete(hwnd)
    if LastApp.Has(exe)
        FocusBack(LastApp[exe])
}

FocusBack(hwnd) {
    id := "ahk_id " hwnd
    try {
        if (!WinExist(id) || WinGetMinMax(id) = -1)
            return
        cloaked := 0   ; non-zero = on another komorebi workspace, leave it there
        DllCall("dwmapi\DwmGetWindowAttribute", "ptr", hwnd, "uint", 14, "int*", &cloaked, "uint", 4)
        if !cloaked
            WinActivate id
    }
}

; Hide instead of minimize: with the taskbar hidden, minimized windows pile up in a corner
HideWin(hwnd) {
    id := "ahk_id " hwnd
    prev := A_DetectHiddenWindows
    DetectHiddenWindows true
    try {
        WinHide id
        HiddenWins[hwnd] := true
    } finally {
        DetectHiddenWindows prev
    }
}

; Adjust gap / barH to taste.
PlaceWin(hwnd, ratio := 0, onlyIfShown := false) {
    gap := 8     ; outer margin in pixels (0 = flush)
    barH := 36   ; YASB bar height, used only if Windows did not already reserve it
    id := "ahk_id " hwnd
    prev := A_DetectHiddenWindows
    DetectHiddenWindows true
    try {
        if !WinExist(id)
            return
        if (onlyIfShown && (!(WinGetStyle(id) & 0x10000000) || WinGetMinMax(id) = -1))
            return
        if (WinGetMinMax(id) != 0)
            WinRestore id
        n := MonitorGetPrimary()
        MonitorGet(n, &mL, &mT, &mR, &mB)
        MonitorGetWorkArea(n, &L, &T, &R, &B)
        if (T <= mT)
            T := mT + barH
        x := L + gap
        y := T + gap
        w := (R - L) - 2 * gap
        h := (B - T) - 2 * gap
        if (ratio > 0) {
            w := Integer((R - L) * ratio)
            h := Integer((B - T) * ratio)
            x := L + Integer(((R - L) - w) / 2)
            y := T + Integer(((B - T) - h) / 2)
        }
        WinMove x, y, w, h, id
    } finally {
        DetectHiddenWindows prev
    }
}

; Never leave a window hidden when this script stops or reloads
ShowHiddenOnExit(*) {
    DetectHiddenWindows true
    for hwnd, _ in HiddenWins {
        try WinShow("ahk_id " hwnd)
    }
}

Tip(msg) {
    if !ScratchDebug
        return
    ToolTip msg
    SetTimer(() => ToolTip(), -1800)
}

#d::Scratchpad("Discord.exe", "discord:", Format('"{1}\Discord\Update.exe" --processStart Discord.exe', EnvGet("LOCALAPPDATA")))
#m::Scratchpad("Spotify.exe", "spotify:", Format('"{1}\Spotify\Spotify.exe"', A_AppData), 0.8)
; --- end scratchpad ---