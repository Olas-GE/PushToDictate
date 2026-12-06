#Requires AutoHotkey v2.0
#SingleInstance Force
;@Ahk2Exe-SetMainIcon PushToDictate.ico
;@Ahk2Exe-SetName PushToDictate
;@Ahk2Exe-SetDescription PushToDictate - push-to-talk for the Claude desktop app
;@Ahk2Exe-SetVersion 1.1.5
;@Ahk2Exe-SetCopyright (c) 2026 Teimuraz Japaridze (Olas GEO)
;@Ahk2Exe-SetCompanyName Olas GEO
#Include %A_ScriptDir%\UIA.ahk
; =============================================================================
;  PushToDictate v1.2.0 - push-to-talk dictation for the Claude desktop app
;  (unofficial; not affiliated with or endorsed by Anthropic)
;  by Teimuraz Japaridze (Olas GEO)  -  https://github.com/Olas-GE/PushToDictate  -  MIT
; =============================================================================
;  Hold your button  -> Claude's built-in dictation starts
;  Release it        -> dictation stops; when the text is in, it is sent
;
;  - Buttons are found by their NAME (Windows UI Automation), not by screen
;    coordinates, so layout changes and window moves don't break it.
;  - Works with several chats: the Claude window under the mouse pointer is
;    used, and in it the mic button nearest to the pointer (split panes too).
;  - No need to click into the message box first.
;
;  Settings: PushToDictate.ini (created next to this script on first run).
;    [settings] Hotkey     = F13 (default), XButton1 / XButton2 (mouse side
;                            buttons), or any key name AutoHotkey knows.
;                            Mouse side buttons work only over the Claude
;                            window, ordinary keys over it or while it is
;                            active; elsewhere they keep their normal
;                            function. F13-F24 work everywhere.
;               AutoSend   = 1 to send after dictation, 0 to only insert text
;               MaxWaitMs  = longest wait for the transcription (15000)
;               EnterDelayMs = plain wait if the message box can't be read
;               MinHoldMs  = a shorter press cancels instead of sending (500)
;               Indicator  = 1 shows a small red face symbol next to the mouse pointer
;                            while recording (default), 0 hides it
;               DiagHotkey = saves the list of Claude buttons (^!F12 =
;                            Ctrl+Alt+F12)
;    [buttons]  NameRegex / HoldRegex / SkipRegex / SendRegex / StopRegex
;               override the built-in button names (leave them out normally,
;               so a new version's names are used).
;  Tray menu: settings, button list, log, start with Windows, check for
;  updates, report a problem. On first run a Setup window (English or
;  Russian, by the Windows language) lets you pick the button and whether
;  to start with Windows (a Startup-folder shortcut; no admin rights needed).
;  Library: UIA-v2 by Descolada (MIT), UIA.ahk in the same folder.
; =============================================================================

global VERSION := "1.2.1"
global APP     := "PushToDictate"
global REPO    := "https://github.com/Olas-GE/PushToDictate"

Persistent
; Per-monitor DPI awareness so clicks land right on monitors with different scaling
DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")

global ini := A_ScriptDir "\" APP ".ini"
CoordMode "Mouse", "Screen"
global recording := false, pressed := false
global lastPt := "", lastHwnd := 0, failHwnd := 0
global holdMode := false, holdFrom := [0, 0]
global lastTip := 0, lastAsk := 0
global startText := "", micName := "", pressTick := 0
global rPt := [0, 0], rHwnd := 0, rStart := "", rRight := 1e9, rHold := false, rPressTick := 0, rMic := "", rPaneInfo := "", rRecTick := 0
global micCache := Map(), gDivEls := [], frameGuis := [], recTick := 0, pendingPress := false, toastGui := 0, gDivs := [], gMousePane := 0, releaseTick := 0, busy := false, paneRightX := 1e9, dpiF := 1.0, lastDownTick := 0, paneInfo := ""
global indGui := 0                    ; small symbol that follows the mouse while recording

; --- settings ----------------------------------------------------------------
EnsureIni()

Cfg(sec, key, def) {
    global ini
    v := ""
    try v := IniRead(ini, sec, key, "")
    v := Trim(v)
    return (v = "") ? def : v
}
Set(key, def) => Cfg("settings", key, def)
; numbers from the ini: a typo (e.g. "500ms") falls back to the default
SetInt(key, def) => IsInteger(v := Set(key, def)) ? Integer(v) : def
ProcName() => Set("ProcessName", "claude.exe")

; Built-in button names of the Claude desktop app (December 2026).
;   main window:   "Dictate" (toggle) -> while recording "Finish dictation" /
;                  "Cancel dictation"; arrow "Microphone" (device menu, skipped);
;                  "Send message" (hidden while recording)
;   project/split: "Press and hold to record" (works only while held down),
;                  "Dictation settings" (skipped), "Send" (disabled when empty)
NameRx() => Cfg("buttons", "NameRegex", "i)^\s*(dictate|start dictation|press and hold to record|კარნახი)\s*$")
HoldRx() => Cfg("buttons", "HoldRegex", "i)hold")    ; mic buttons that record only while held down
SkipRx() => Cfg("buttons", "SkipRegex", "i)option|select|device|setting|menu|language|choose|more|input source|პარამეტ|არჩევ")
SendRx() => Cfg("buttons", "SendRegex", "i)^\s*(send|გაგზავნ)(?!.*feedback)")
StopRx() => Cfg("buttons", "StopRegex", "i)^\s*(stop|finish|done|end)\s+(dictat|record)")
; never click these while looking for the stop button (Claude's "Stop response")
IsStopName(name) => RegExMatch(name, StopRx()) && !RegExMatch(name, "i)response|generat|answer")
; Right after Windows starts, the project/split-window mic can still be named
; "Dictate" although it records only while held. Those panes always have a
; "Dictation settings" button right next to the mic (the main window has the
; "Microphone" arrow instead), so that tells us the mode too.
Px(n) => n * dpiF                         ; pixel limits scale with the window's DPI
HasHoldSibling(btns, mic) {
    for b in btns
        if (b.el != mic.el && Abs(b.y - mic.y) < Px(20) && Abs(b.x - mic.x) < Px(80)
            && RegExMatch(b.name, Cfg("buttons", "HoldSiblingRegex", "i)dictation settings")))
            return true
    return false
}
IsMicName(name) => (name != "" && RegExMatch(name, NameRx()) && !RegExMatch(name, SkipRx()))

EnsureIni() {
    global ini
    if FileExist(ini)
        return
    txt := "
    (
; PushToDictate settings. After editing: tray icon -> Reload.

[settings]
; Your button. Examples:
;   F13       a mouse button mapped to F13 in your mouse software (works everywhere)
;   XButton1  mouse side button Back    (only over the Claude window)
;   XButton2  mouse side button Forward (only over the Claude window)
;   F8, ScrollLock, Pause ...  a keyboard key (only while the mouse is over
;             Claude or Claude is the active window)
; Left, right and middle mouse buttons can't be used.
Hotkey=F13

; 1 = send the message after dictation, 0 = only insert the text
AutoSend=1

; Longest wait for the transcription before sending, in milliseconds
MaxWaitMs=15000

; Plain wait if the message box can't be read, in milliseconds
EnterDelayMs=2500

; A shorter press than this (milliseconds) cancels instead of sending
MinHoldMs=500

; 1 = show a small red face symbol next to the mouse pointer while recording, 0 = hide it
Indicator=1

; Saves the list of Claude buttons to PushToDictate_buttons.txt
; (^ = Ctrl, ! = Alt, + = Shift, # = Win)
DiagHotkey=^!F12

[buttons]
; Button names are built into the script and updated with new versions.
; Only if Claude renamed a button and no update is out yet, remove the
; semicolon in front of a line and change it (regular expressions):
;NameRegex=i)^\s*(dictate|start dictation|press and hold to record)\s*$
;SendRegex=i)^\s*(send)(?!.*feedback)
;StopRegex=i)^\s*(stop|finish|done|end)\s+(dictat|record)
;HoldRegex=i)hold
;SkipRegex=i)option|select|device|setting|menu|language|choose|more|input source
    )"
    try FileAppend StrReplace(txt, "`n", "`r`n"), ini, "UTF-16"
}

; --- hotkeys -----------------------------------------------------------------
global HK := Set("Hotkey", "F13")
global HKBase := RegExReplace(HK, "^[#!^+<>*~$]+")     ; key without modifiers
global HKIsMouse := RegExMatch(HKBase, "i)^XButton[12]$")
global HKIsFKey  := RegExMatch(HKBase, "i)^F(1[3-9]|2[0-4])$")
global HKOk := false

SetupTray()
TrayState(false)
SetupHotkeys()
SyncAutostart()
; closed or reloaded while holding a hold-mode mic: release the mouse button
OnExit((*) => (recording && holdMode) ? ReleaseHold() : 0)
if (Cfg("state", "Welcomed", "0") != "1")
    SetTimer ShowWelcome, -1200

; --- start with Windows ----------------------------------------------------------
; A shortcut in the user's Startup folder (shell:startup), so no admin rights.
StartupLnk() => A_Startup "\" APP ".lnk"
IsAutostart() => FileExist(StartupLnk()) != ""

; Target of the shortcut: the .exe itself, or AutoHotkey + this script.
LnkTarget() => A_IsCompiled ? A_ScriptFullPath : A_AhkPath
LnkArgs()   => A_IsCompiled ? "" : '"' A_ScriptFullPath '"'

SetAutostart(on) {
    lnk := StartupLnk()
    try FileDelete lnk
    if on {
        try FileCreateShortcut LnkTarget(), lnk, A_ScriptDir, LnkArgs()
            , APP " - hold a button to dictate in the Claude desktop app"
        catch as e {
            MsgBox "Couldn't add " APP " to Windows startup:`n" e.Message, APP, "Icon!"
            return
        }
    }
    UpdateAutostartCheck()
}

; If the folder was moved, point the existing shortcut to the new place.
SyncAutostart() {
    if !IsAutostart()
        return
    tgt := "", args := ""
    try FileGetShortcut StartupLnk(), &tgt,, &args
    if (tgt != LnkTarget() || args != LnkArgs())
        SetAutostart(true)
}

ToggleAutostart(*) {
    SetAutostart(!IsAutostart())
    TrayTip IsAutostart() ? APP " will start with Windows." : APP " won't start with Windows any more.", APP
}

UpdateAutostartCheck() {
    try (IsAutostart() ? A_TrayMenu.Check("Start with Windows") : A_TrayMenu.Uncheck("Start with Windows"))
}

; --- welcome / setup window (first run, and tray -> Setup) ----------------------
; Language follows the Windows display language: Russian, else English.
UiLang() {
    pl := SubStr(A_Language, -2)          ; primary language id of the LCID
    return (pl = "19") ? "ru" : "en"
}

UiText(lang) {
    static T := Map(
    "en", {
        intro: "PushToDictate lets you talk to Claude instead of typing.`nNothing to worry about: it only presses Claude's own Dictate and Send buttons for you.",
        how: "How to use:`n1. Point the mouse at the chat you want.`n2. Hold your button and speak.`n3. Release it: the text appears and is sent automatically.",
        yourBtn: "Your button",
        f13: "F13 (a mouse button set to F13 in your mouse software)",
        back: "Mouse side button Back",
        fwd: "Mouse side button Forward",
        keep: "Current setting:",
        f13help: "How to set a mouse button to F13",
        sideNote: "Side buttons work only over the Claude window. In other programs they keep working as usual.",
        autostart: "Start with Windows",
        later: "You can change this later: PushToDictate icon next to the clock -> Setup.",
        cancel: "Cancel"},
    "ru", {
        intro: "PushToDictate позволяет говорить с Claude вместо того, чтобы печатать.`nБеспокоиться не о чем: программа лишь нажимает за вас встроенные кнопки Claude — диктовку (Dictate) и отправку (Send).",
        how: "Как пользоваться:`n1. Наведите мышь на нужный чат.`n2. Нажмите и удерживайте свою кнопку, говорите.`n3. Отпустите кнопку — текст появится и отправится автоматически.",
        yourBtn: "Ваша кнопка",
        f13: "F13 (кнопка мыши, которой в программе мыши назначена F13)",
        back: "Боковая кнопка мыши Back (назад)",
        fwd: "Боковая кнопка мыши Forward (вперёд)",
        keep: "Текущая настройка:",
        f13help: "Как назначить кнопке мыши F13",
        sideNote: "Боковые кнопки работают только над окном Claude. В других программах они работают как обычно.",
        autostart: "Запускать вместе с Windows",
        later: "Всё это можно изменить позже: значок PushToDictate возле часов -> Setup.",
        cancel: "Отмена"})
    return T.Has(lang) ? T[lang] : T["en"]
}

ShowWelcome(*) {
    global ini
    static g := 0
    if g {                                   ; already open: bring it to front
        try {
            g.Show()
            return
        }
    }
    t := UiText(UiLang())
    firstRun := Cfg("state", "Welcomed", "0") != "1"
    cur := Set("Hotkey", "F13")
    keys := ["F13", "XButton1", "XButton2"]
    labels := [t.f13, t.back, t.fwd]
    idx := 0
    for i, k in keys
        if (cur = k)
            idx := i

    g := Gui("+AlwaysOnTop -MinimizeBox", APP)
    g.SetFont("s10", "Segoe UI")
    g.MarginX := 18, g.MarginY := 16
    g.AddText("w470", t.intro)
    g.AddText("w470 y+12", t.how)
    g.SetFont("s10 bold")
    g.AddText("w470 y+14", t.yourBtn)
    g.SetFont("s10 norm")
    radios := []
    for i, lbl in labels
        radios.Push(g.AddRadio((i = 1 ? "Group " : "") "w470 y+6" (i = idx ? " Checked" : ""), lbl))
    if !idx
        radios.Push(g.AddRadio("w470 y+6 Checked", t.keep " " cur))
    g.AddLink("w470 y+8", '<a href="' REPO '#f13">' t.f13help '</a>')
    g.AddText("w470 y+6 cGray", t.sideNote)
    auto := g.AddCheckbox("w470 y+14" ((firstRun || IsAutostart()) ? " Checked" : ""), t.autostart)
    g.AddText("w470 y+12 cGray", t.later)
    okBtn := g.AddButton("w110 y+16 Default", "OK")
    noBtn := g.AddButton("w110 x+10", t.cancel)
    okBtn.OnEvent("Click", Save)
    noBtn.OnEvent("Click", Close)
    g.OnEvent("Close", Close)
    g.OnEvent("Escape", Close)
    g.Show()

    Save(*) {
        global ini
        chosen := cur
        for i, r in radios
            if r.Value
                chosen := (i <= keys.Length) ? keys[i] : cur
        wantAuto := auto.Value
        Close()
        if (wantAuto != IsAutostart())
            SetAutostart(wantAuto)
        if (chosen != cur) {
            try IniWrite chosen, ini, "settings", "Hotkey"
            Reload                           ; re-register the hotkey
        }
    }
    Close(*) {
        global ini
        try IniWrite "1", ini, "state", "Welcomed"
        try g.Destroy()
        g := 0
    }
}

SetupHotkeys() {
    global HK, HKBase, HKIsFKey, HKOk
    if RegExMatch(HKBase, "i)^(LButton|RButton|MButton|Wheel(Up|Down|Left|Right))$") {
        BadHotkey("Left, right and middle mouse buttons and the wheel can't be used.")
        return
    }
    try {
        if !HKIsFKey
            HotIf CondDown
        Hotkey HK, OnPress, "On"
        if !HKIsFKey
            HotIf CondUp
        Hotkey HK " up", OnRelease, "On"
        HotIf
        HKOk := true
    } catch as e {
        HotIf
        BadHotkey("AutoHotkey doesn't know this key name.")
        return
    }
    try Hotkey Set("DiagHotkey", "^!F12"), (*) => DumpButtons(), "On"
    A_IconTip := APP " " VERSION "`nHold " HK " to dictate"
}

BadHotkey(why) {
    global HK, ini
    A_IconTip := APP ": hotkey not set - check settings"
    r := MsgBox('Hotkey="' HK '" in ' APP '.ini can`'t be used.`n' why
        . '`n`nExamples: F13, XButton1, XButton2, F8, ScrollLock.'
        . '`n`nOpen the settings now? (After saving: tray icon -> Reload.)', APP, "YesNo Icon!")
    if (r = "Yes")
        Run 'notepad.exe "' ini '"'
}

MouseOverClaude() {
    MouseGetPos ,, &under
    try return (under && WinGetProcessName("ahk_id " under) = ProcName())
    return false
}
; Mouse side buttons: only over a Claude window. Keyboard keys: over a Claude
; window or while Claude is the active window. Elsewhere the key works as usual.
CondDown(*) => MouseOverClaude() || (!HKIsMouse && WinActive("ahk_exe " ProcName()))
CondUp(*)   => pressed || CondDown()

; --- tray menu ---------------------------------------------------------------
SetupTray() {
    global ini
    m := A_TrayMenu
    m.Delete()
    title := APP " " VERSION
    m.Add(title, (*) => 0)
    m.Disable(title)
    m.Add()
    m.Add("Setup...", ShowWelcome)
    m.Add("Settings", (*) => Run('notepad.exe "' ini '"'))
    m.Add("Save button list", (*) => DumpButtons())
    m.Add("Open log", OpenLog)
    m.Add("Start with Windows", ToggleAutostart)
    UpdateAutostartCheck()
    m.Add()
    m.Add("Check for updates", (*) => Run(REPO "/releases"))
    m.Add("Report a problem", (*) => Run(REPO "/issues"))
    m.Add()
    m.Add("Reload", (*) => Reload())
    m.Add("Exit", (*) => ExitApp())
    A_IconTip := APP " " VERSION
}

; Tray icon: blue microphone when idle, red while recording
; (PushToDictate.ico / PushToDictate-rec.ico next to the script).
; PushToDictate-face.ico is the small face symbol that follows the mouse pointer.
; In the .exe the blue icon is the program's own icon and the red one is
; packed inside and unpacked to the temp folder on first use.
TrayState(rec) {
    if A_IsCompiled {
        if !rec {
            try TraySetIcon A_ScriptFullPath
            return
        }
        f := A_Temp "\" APP "-rec-" VERSION ".ico"   ; version in the name: a new icon replaces an old cached one
        if !FileExist(f) {
            try {
                FileInstall "PushToDictate-rec.ico", f, 1   ; Ahk2Exe packs this file into the .exe
            }
        }
    } else
        f := A_ScriptDir "\" APP (rec ? "-rec" : "") ".ico"
    if FileExist(f)
        try TraySetIcon f
}

; Small symbol that follows the mouse pointer while recording (the red face with
; sound waves from the tray icon), so you can see at the place you are looking
; at that dictation is running. If the icon file is missing it falls back to a
; small red dot. It is a click-through, never-activated window (no keys, clicks
; or focus go to it), sits just beside the pointer, and is removed before the
; script clicks anything. Switch it off with Indicator=0 in the ini.
IndIconPath() {
    if !A_IsCompiled
        return A_ScriptDir "\" APP "-face.ico"
    f := A_Temp "\" APP "-face-" VERSION ".ico"        ; version in the name, like the tray icon cache
    if !FileExist(f) {
        try {
            FileInstall "PushToDictate-face.ico", f, 1  ; Ahk2Exe packs this file into the .exe
        }
    }
    return f
}
IndOffset(&ox, &oy) {
    ox := Round(Px(12))
    oy := Round(Px(10))
}
ShowIndicator() {
    global indGui
    if (SetInt("Indicator", 1) != 1)
        return
    HideIndicator()
    try {
        IndOffset(&ox, &oy)
        MouseGetPos &mx, &my
        indGui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x80020 +E0x08000000")
        ico := IndIconPath()
        sz := Round(Px(32))
        if FileExist(ico) {
            indGui.BackColor := "010101"
            indGui.MarginX := 0
            indGui.MarginY := 0
            indGui.AddPicture("x0 y0 w" sz " h" sz, ico)
            indGui.Show("NA x" (mx + ox) " y" (my + oy) " w" sz " h" sz)
            WinSetTransColor "010101", "ahk_id " indGui.Hwnd   ; the background colour becomes see-through
        } else {
            sz := Round(Px(20))
            indGui.BackColor := "D63031"
            indGui.Show("NA x" (mx + ox) " y" (my + oy) " w" sz " h" sz)
            WinSetTransparent 235, "ahk_id " indGui.Hwnd       ; a layered window shows nothing until this is set
            WinSetRegion("0-0 W" sz " H" sz " E", "ahk_id " indGui.Hwnd)
        }
        SetTimer MoveIndicator, 25
    } catch {
        HideIndicator()
    }
}
MoveIndicator() {
    global indGui
    if !indGui {
        SetTimer MoveIndicator, 0
        return
    }
    try {
        IndOffset(&ox, &oy)
        MouseGetPos &mx, &my
        indGui.Move(mx + ox, my + oy)
    }
}
HideIndicator() {
    global indGui
    HideFrame()
    SetTimer MoveIndicator, 0
    if indGui {
        try indGui.Destroy()
        indGui := 0
    }
}

OpenLog(*) {
    f := A_ScriptDir "\" APP "_log.txt"
    if FileExist(f)
        Run 'notepad.exe "' f '"'
    else
        MsgBox "No log yet. It is written after the first dictation.", APP
}

; --- finding Claude's buttons --------------------------------------------------
ClaudeHwnd() {
    MouseGetPos ,, &under
    try {
        if (under && WinGetProcessName("ahk_id " under) = ProcName())
            return under
    }
    return WinExist("ahk_exe " ProcName())
}

; Wake up accessibility in EVERY web view of the window (split panes each
; have their own one) and return their UIA root elements.
AllRoots(hwnd) {
    static woken := Map()
    roots := []
    try roots.Push(UIA.ElementFromHandle(hwnd))
    try {
        for ctrlHwnd in WinGetControlsHwnd("ahk_id " hwnd) {
            try cls := WinGetClass("ahk_id " ctrlHwnd)
            catch
                continue
            if !InStr(cls, "Chrome_RenderWidgetHostHWND")
                continue
            if !woken.Has(ctrlHwnd) {
                try SendMessage(0x003D, 0, 1,, "ahk_id " ctrlHwnd)   ; WM_GETOBJECT
                woken[ctrlHwnd] := 1
                Sleep 150
            }
            try roots.Push(UIA.ElementFromHandle(ctrlHwnd,, False))
        }
    }
    return roots
}

; Collect elements of a type: name, center, enabled, element.
AllOfType(hwnd, typ) {
    list := [], seen := Map()
    wx := -1e9, wy := -1e9, ww := 2e9, wh := 2e9
    try WinGetPos &wx, &wy, &ww, &wh, "ahk_id " hwnd
    for root in AllRoots(hwnd) {
        try els := root.FindElements({Type: typ})
        catch
            continue
        for el in els {
            try {
                loc := el.Location
                if (loc.w < 10 || loc.h < 10)
                    continue
                x := loc.x + loc.w // 2, y := loc.y + loc.h // 2
                if (x < wx || x > wx + ww || y < wy || y > wy + wh)   ; outside the window = hidden
                    continue
                name := el.Name
                key := name "|" x "|" y
                if seen.Has(key)
                    continue
                seen[key] := 1
                en := true
                try en := el.IsEnabled
                list.Push({name: name, x: x, y: y, l: loc.x, r: loc.x + loc.w, t: loc.y, b: loc.y + loc.h, enabled: en, el: el})
            }
        }
    }
    return list
}
AllButtons(hwnd) => AllOfType(hwnd, "Button")

; In a split window (chat + thread side by side) the buttons of the
; neighbouring chat can be nearer than our own. Claude's Send and Finish
; buttons sit to the RIGHT of the mic, on (about) the same row, before the
; next chat begins - so only those count.
SamePane(b) {
    global lastPt, paneRightX
    return (b.x >= lastPt[1] - Px(20)) && (Abs(b.y - lastPt[2]) < Px(200))
        && (b.x < paneRightX - Px(10))       ; not past the start of the next chat
}
; Same test for the release phase, which works on its own snapshot (rPt, rRight)
; so that a NEW press can start while the previous message is still being sent.
SamePaneR(b) {
    global rPt, rRight
    return (b.x >= rPt[1] - Px(20)) && (Abs(b.y - rPt[2]) < Px(200))
        && (b.x < rRight - Px(10))
}
; x of the nearest other mic to the right on the same row (start of the next
; chat in a split window), or 1e9 if there is none
RightLimit(btns, mic) {
    lim := 1e9
    for b in btns
        if b.x > mic.x + Px(100) && Abs(b.y - mic.y) < Px(30) && b.x < lim
            && (IsMicName(b.name) || IsStopName(b.name) || RegExMatch(b.name, "i)^\s*add\s*$|dictation settings"))
            lim := b.x
    return lim
}

; Is the point inside a Claude window (and not covered by another program)?
PtIsClaude(x, y) {
    global lastHwnd
    h := DllCall("WindowFromPoint", "int64", (y << 32) | (x & 0xFFFFFFFF), "ptr")
    return h && DllCall("GetAncestor", "ptr", h, "uint", 2, "ptr") = lastHwnd
}

; The message box of the mic's own chat: the box whose width covers the mic.
ChatInputBox(hwnd, pt) {
    edits := AllOfType(hwnd, "Edit")
    best := "", bestD := 1e9
    for e in edits
        if (e.l - 10 <= pt[1] && pt[1] <= e.r + 10 && Abs(e.y - pt[2]) < bestD)
            bestD := Abs(e.y - pt[2]), best := e
    if (best != "" && bestD < 600)
        return best
    return Nearest(edits, (n) => true, pt[1], pt[2], 900)
}

; Text currently in the message box of the mic's chat ("" if none).
; Returns -1 if no message box could be found at all.
InputText(hwnd, pt) {
    box := ChatInputBox(hwnd, pt)
    if (box = "")
        return -1
    t := ""
    try t := box.el.Value
    if (t = "")
        try t := box.el.TextPattern.DocumentRange.GetText()
    return Trim(t, " `t`r`n")
}

; Diagnostics only: lists every text field in the window with the text length,
; written to the log when the message box unexpectedly reads empty.
EditDump(hwnd) {
    out := "  text fields now:`r`n"
    try {
        for e in AllOfType(hwnd, "Edit") {
            v := ""
            try v := e.el.Value
            if (v = "") {
                try v := e.el.TextPattern.DocumentRange.GetText()
            }
            out .= "   Edit [x" e.l "-" e.r " y" e.y "] len=" StrLen(Trim(v, " `t`r`n")) "`r`n"
        }
    } catch {
        out .= "   (could not list)`r`n"
    }
    return out
}

; Nearest button to (px, py) whose name passes test; maxD limits distance.
Nearest(list, test, px, py, maxD := 1e9, where := "") {
    best := "", bestD := maxD ** 2
    for b in list {
        if !test(b.name) || (where != "" && !where(b))
            continue
        d := (b.x - px) ** 2 + (b.y - py) ** 2
        if (d < bestD)
            bestD := d, best := b
    }
    return best
}

DoClick(x, y, quiet := false) {
    if !PtIsClaude(x, y) {                   ; covered or the user switched windows
        if !quiet
            Notify("Claude's window is covered or not in front - click skipped.")
        return false
    }
    MouseGetPos &ox, &oy
    MouseMove x - 3, y - 3, 0
    Sleep 40
    MouseMove x, y, 0
    Sleep 40
    Click "down"
    Sleep 50
    Click "up"
    Sleep 40
    MouseMove ox, oy, 0
    return true
}

; Mouse click for the release phase. If a NEW dictation is already recording, the
; mouse is in use (button held down in the new chat): never click then.
RelClick(x, y, quiet := false) {
    if recording
        return false
    return DoClick(x, y, quiet)
}

Tip(msg) {
    global lastTip
    if (A_TickCount - lastTip > 15000) {     ; don't repeat while the key is held
        TrayTip msg, APP
        lastTip := A_TickCount
    }
}

; The mic button wasn't found: most likely Claude changed its interface.
MicNotFound(hwnd, btns := "") {
    global failHwnd, lastAsk
    failHwnd := hwnd
    n := IsObject(btns) ? btns.Length : 0
    ; Right after Windows or Claude starts, the window exists but its buttons
    ; don't yet: that is not an update problem, just wait a few seconds.
    loading := (A_TickCount < 600000) || (n < 3)
    LogPress("mic button not found", n " buttons seen" (loading ? ", Claude probably still loading" : ""))
    if loading {
        Notify("Claude is still loading. Wait a few seconds and try again.")
        return
    }
    Notify("Dictate button not found. Claude may have updated. Tray icon -> Check for updates.")
    if (A_TickCount - lastAsk > 600000 || lastAsk = 0) {   ; ask at most every 10 min
        lastAsk := A_TickCount
        SetTimer AskUpdate, -400                           ; outside the hotkey thread
    }
}
AskUpdate() {
    global failHwnd
    r := MsgBox("The Dictate button wasn't found in the Claude window.`n"
        . "Claude may have updated its interface.`n`n"
        . "Yes  - open the " APP " page and check for a new version`n"
        . "No   - save the list of Claude buttons (attach it to a problem report)`n"
        . "Cancel - do nothing", APP, "YesNoCancel Icon?")
    if (r = "Yes")
        Run REPO "/releases"
    else if (r = "No")
        DumpButtons(failHwnd)
}

; Short tray notification (not a blocking window). Same text isn't repeated
; within 4 seconds, so holding the key doesn't flood the screen.
Notify(msg) {
    static last := "", lastT := 0
    if (msg = last && A_TickCount - lastT < 4000)
        return
    last := msg, lastT := A_TickCount
    try {
        ShowToast(msg)
    } catch {
        TrayTip msg, APP                     ; fallback: Windows toast
    }
}

; Our own small message: top centre of the monitor the mouse is on, so it can
; never sit over Claude's Send button (Windows' bottom-right toasts did, and
; swallowed the click). Click-through, never takes focus, gone after 3.5 s.
ShowToast(msg) {
    global toastGui
    HideToast()
    MouseGetPos &mx, &my, &under
    ; centre of the pane the mouse is in (and about the middle of its height);
    ; if the mouse isn't over Claude: centre of the monitor it is on
    l := 0, t := 0, r := A_ScreenWidth, midY := -1
    ok := false
    try {
        if (under && WinGetProcessName("ahk_id " under) = ProcName()) {
            PaneSpan(mx, under, &l, &r)
            WinGetPos(, &wy, , &wh, "ahk_id " under)
            midY := wy + Round(wh * 0.45)
            ok := true
        }
    }
    if !ok {
        loop MonitorGetCount() {
            MonitorGet(A_Index, &ml, &mt, &mr, &mb)
            if (mx >= ml && mx < mr && my >= mt && my < mb) {
                l := ml, t := mt, r := mr
                break
            }
        }
        midY := t + Round(Px(40))
    }
    g := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x80020 +E0x08000000")
    g.BackColor := "202124"
    g.MarginX := Round(Px(18)), g.MarginY := Round(Px(10))
    g.SetFont("s11 w600 cWhite", "Segoe UI")
    g.AddText("w" Round(Px(560)), msg)
    g.Show("NA x-32000 y-32000 AutoSize")       ; off-screen first, to measure the width
    WinGetPos(,, &gw,, "ahk_id " g.Hwnd)
    g.Move(l + (r - l - gw) // 2, midY)
    WinSetTransparent 240, "ahk_id " g.Hwnd  ; a layered window shows nothing until this is set
    toastGui := g
    SetTimer HideToast, -3500
}
; Left and right edge (screen x) of the pane that contains x: the window edges,
; narrowed by the dividers found in the last PickMic.
PaneSpan(x, hwnd, &lo, &hi) {
    global gDivs
    WinGetPos(&wx, , &ww, , "ahk_id " hwnd)
    lo := wx, hi := wx + ww
    for d in gDivs {
        if (d < x && d > lo)
            lo := d
        else if (d >= x && d < hi)
            hi := d
    }
}

; Top and bottom of a pane's content for the frame. From a UIA probe (2026-12-06):
; each pane is a Group spanning the pane's width from its header line down to the
; bottom, with a second Group (the chat itself) starting just under the title.
; Frame top = top of that second Group; frame bottom = bottom of the first.
; If nothing fits, top/bottom keep the values passed in (the window's).
FrameYSpan(hwnd, &lo, &hi, &top, &bot) {
    tops := Map(), maxB := 0
    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
    ; A side that is a divider is matched by the Group's edge on that side only:
    ; the window edge on the other side is NOT the pane's edge (1.2.1: with a thread
    ; panel open the pane ends ~80 px before the window edge, because of the right
    ; toolbar, so the old "both edges must match" test found nothing and the frame
    ; covered the whole window). Neither side a divider: both edges, as before.
    leftDiv := (lo > wx + Px(20)), rightDiv := (hi < wx + ww - Px(20))
    newLo := 1e9, newHi := -1e9
    for root in AllRoots(hwnd) {
        try els := root.FindElements({Type: "Group"})
        catch
            continue
        for el in els {
            try {
                loc := el.Location
                ; only Groups that span the whole pane width and start inside the
                ; window (the scrolling chat feed is a huge Group that starts far
                ; above it, and the messages' own groups are a bit narrower)
                if (loc.h < Px(300) || loc.y < wy)
                    continue
                gl := loc.x, gr := loc.x + loc.w
                if (leftDiv && !rightDiv) {
                    if (Abs(gl - lo) > Px(16) || gr > hi + Px(16))
                        continue
                } else if (rightDiv && !leftDiv) {
                    if (Abs(gr - hi) > Px(16) || gl < lo - Px(16))
                        continue
                } else if (Abs(gl - lo) > Px(16) || Abs(gr - hi) > Px(16))
                    continue
                tops[loc.y] := 1
                if (loc.y + loc.h > maxB)
                    maxB := loc.y + loc.h
                newLo := Min(newLo, gl), newHi := Max(newHi, gr)
            }
        }
    }
    if (newHi > newLo) {
        if (leftDiv && !rightDiv)
            hi := Min(hi, newHi)
        else if (rightDiv && !leftDiv)
            lo := Max(lo, newLo)
    }
    first := 1e9
    for y, v in tops
        if (y < first)
            first := y
    second := 1e9
    for y, v in tops
        if (y > first + Px(30) && y < second)
            second := y
    if (second < 1e9)
        top := second
    else if (first < 1e9 && first > wy + Px(60))
        top := first                         ; only one Group (seen with a thread panel): it starts under the title bar
    if (maxB > 0)
        bot := Min(maxB, wy + wh)            ; a pane's Group can reach below a small window
}

; Red frame around the pane that is recording: click-through, never takes focus,
; four thin bars. Removed together with the face symbol (HideIndicator).
ShowFrame(hwnd, x) {
    global frameGuis
    HideFrame()
    if (SetInt("Frame", 1) != 1)
        return
    try {
        PaneSpan(x, hwnd, &lo, &hi)
        WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
        top := wy, bot := wy + wh
        static cache := Map()
        ck := lo "|" hi "|" wy "|" wh
        if cache.Has(ck) {                   ; same pane geometry as before: no scan needed
            top := cache[ck][1], bot := cache[ck][2], lo := cache[ck][3], hi := cache[ck][4]
        } else {
            FrameYSpan(hwnd, &lo, &hi, &top, &bot)
            if (top > wy)
                cache[ck] := [top, bot, lo, hi]
        }
        ; A maximized window reaches ~12 px past the screen edge, which would draw
        ; the right/bottom bar on the neighbouring monitor: clamp to the monitor
        ; that holds the pane's centre.
        cx := (lo + hi) // 2, cy := (top + bot) // 2
        loop MonitorGetCount() {
            MonitorGet(A_Index, &ml, &mt, &mr, &mb)
            if (cx >= ml && cx < mr && cy >= mt && cy < mb) {
                lo := Max(lo, ml), hi := Min(hi, mr), top := Max(top, mt), bot := Min(bot, mb)
                break
            }
        }
        global paneInfo
        paneInfo .= " | frame x" lo "-" hi " y" top "-" bot " (window y" wy "-" (wy + wh) ")"
        th := Max(2, Round(Px(1.5)))
        rects := [[lo, top, hi - lo, th], [lo, bot - th, hi - lo, th], [lo, top, th, bot - top], [hi - th, top, th, bot - top]]
        for rc in rects {
            g := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x80020 +E0x08000000")
            g.BackColor := "D63031"
            g.Show("NA x" rc[1] " y" rc[2] " w" rc[3] " h" rc[4])
            WinSetTransparent 210, "ahk_id " g.Hwnd
            frameGuis.Push(g)
        }
    } catch {
        HideFrame()
    }
}
HideFrame() {
    global frameGuis
    for g in frameGuis {
        try g.Destroy()
    }
    frameGuis := []
}

HideToast() {
    global toastGui
    SetTimer HideToast, 0
    if toastGui {
        try toastGui.Destroy()
        toastGui := 0
    }
}

; Append one attempt to the log (keeps the last ~8,000 characters).
WriteLog(txt) {
    f := A_ScriptDir "\" APP "_log.txt"
    prevLog := ""
    try prevLog := FileRead(f, "UTF-8")
    if (StrLen(prevLog) > 8000)
        prevLog := SubStr(prevLog, -8000)
    try FileDelete f
    try FileAppend prevLog "`r`n" txt, f, "UTF-8"
}
LogHead(what, rel := false) {
    global startText, micName, lastPt, holdMode, pressTick, paneInfo, recTick
    global rStart, rMic, rPt, rHold, rPressTick, rPaneInfo, rRecTick
    ; rel: the snapshot taken at the release (a new press may already be running)
    st := rel ? rStart : startText, mn := rel ? rMic : micName, pt := rel ? rPt : lastPt
    hm := rel ? rHold : holdMode, pt0 := rel ? rPressTick : pressTick
    pi := rel ? rPaneInfo : paneInfo, rt := rel ? rRecTick : recTick
    return what " " FormatTime(, "yyyy-MM-dd HH:mm:ss") "  v" VERSION "  hotkey=" HK
        . "  textBefore=" (st = -1 ? "no box" : StrLen(st) " chars") "`r`n"
        . "mic: " mn " [x" pt[1] " y" pt[2] "]" (hm ? "  (hold)" : "  (toggle)")
        . "  held " (A_TickCount - pt0) "ms  (start took " (rt - pt0) "ms)`r`n"
        . (pi != "" ? "pane: " pi "`r`n" : "")
}

; The stop button ("Finish dictation") of the mic's own chat, or "" if it
; doesn't show up within ms. Its presence is the proof that recording runs.
WaitStop(hwnd, ms, rel := false) {
    global lastPt, rPt
    endT := A_TickCount + ms
    loop {
        pt := rel ? rPt : lastPt
        b := Nearest(AllButtons(hwnd), IsStopName, pt[1], pt[2], 2500, rel ? SamePaneR : SamePane)
        if (b != "") || (A_TickCount > endT)
            return b
        Sleep 150
    }
}

; --- push-to-talk --------------------------------------------------------------
; Every step is checked before the next one (a click alone proves nothing):
;   press   -> toggle mic: "Finish dictation" must appear (one retry), else stop
;   release -> must still be released 0.2 s later (ignores a short flicker);
;              a tap under MinHoldMs cancels instead of sending
;   stop    -> only "Finish dictation" is clicked, never the mic again
;   send    -> the message box must be empty afterwards
; Tiny key trace (PushToDictate_keys.txt, last ~4000 characters): one line per
; key-down burst / key-up that reaches the script, and how long handling took.
; Tells "the script never saw the key" (mouse software) from "the script was
; busy / stuck" when a press seems lost.
Trace(msg) {
    static n := 0
    f := A_ScriptDir "\" APP "_keys.txt"
    try FileAppend FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  " msg "`r`n", f, "UTF-8"
    if (++n > 150) {
        n := 0
        try {
            s := FileRead(f, "UTF-8")
            if (StrLen(s) > 4000) {
                FileDelete f
                FileAppend SubStr(s, -3500), f, "UTF-8"
            }
        }
    }
}

OnPress(thisHotkey) {
    global pressed, lastDownTick, recording, busy
    Critical                ; let the key-up wait until the press is fully handled
    t0 := A_TickCount
    fresh := (t0 - lastDownTick) > 400      ; a new press, not a key auto-repeat
    if fresh
        Trace("DOWN   recording=" recording " busy=" busy)
    try
        PressMain()
    catch as e {
        ; an unexpected error must never leave the script stuck or show an error window
        pressed := false
        WriteLog("press error " FormatTime(, "yyyy-MM-dd HH:mm:ss") "  v" VERSION "  " e.Message "  (line " e.Line ", uptime " (A_TickCount // 1000) "s)`r`n")
        Notify("Something went wrong with the button press. See the log (tray icon -> Open log).")
    }
    if !recording
        HideIndicator()                      ; the instant symbol, if nothing started
    if fresh
        Trace("handled in " (A_TickCount - t0) "ms  recording=" recording)
}

; Why a press did nothing: one short line in the log (no chat text, no titles).
LogPress(why, extra := "") {
    global paneInfo
    static lastWhy := "", lastT := 0
    if (why = lastWhy && A_TickCount - lastT < 5000)   ; key auto-repeat must not flood the log
        return
    lastWhy := why, lastT := A_TickCount
    WriteLog("press " FormatTime(, "yyyy-MM-dd HH:mm:ss") "  v" VERSION "  hotkey=" HK "  uptime " (A_TickCount // 1000) "s`r`n"
        . why "`r`n" (extra != "" ? extra "`r`n" : "") (paneInfo != "" ? "pane: " paneInfo "`r`n" : ""))
}

; Which mic does the mouse belong to? Both chats of a split window live in ONE
; web view (tested: its rectangle covers both), so the border is the divider
; element itself (Thumb "Resize Chat and Thread", found with a UIA probe on
; 2026-12-06). Only mics on the mouse's side of the divider(s) count; the nearest
; of those wins. No divider / no mic on that side: nearest overall, as before.
; x of every tall, thin "Resize ..." handle in the window. AllOfType can't be
; used: it skips elements narrower than 10 px, and the divider is ~3 px wide.
Dividers(hwnd) {
    global gDivEls
    xs := [], gDivEls := []
    for root in AllRoots(hwnd) {
        try els := root.FindElements({Type: "Thumb"})
        catch
            continue
        for el in els {
            try {
                loc := el.Location
                if (loc.h > Px(200) && RegExMatch(el.Name, "i)resize")) {
                    xs.Push(loc.x + loc.w // 2)
                    gDivEls.Push(el)
                }
            }
        }
    }
    return xs
}

PickMic(hwnd, btns, mx, my) {
    global paneInfo, gDivs, gMousePane
    ; the draggable divider between two chats ("Resize Chat and Thread", a Thumb
    ; element, ~3 px wide): its x is the real border and follows window resizing
    divs := Dividers(hwnd)
    mp := 0
    for d in divs
        if (mx > d)
            mp++
    best := "", bestD := 1e18, bestAny := "", bestAnyD := 1e18, info := ""
    for b in btns {
        if !IsMicName(b.name)
            continue
        bp := 0
        for d in divs
            if (b.x > d)
                bp++
        dist := (b.x - mx) ** 2 + (b.y - my) ** 2
        info .= "[mic x" b.x " pane " bp "] "
        if (dist < bestAnyD)
            bestAnyD := dist, bestAny := b
        if (bp = mp && dist < bestD)
            bestD := dist, best := b
    }
    paneInfo := "mouse x " mx " pane " mp ", dividers " divs.Length (divs.Length ? " at x" divs[1] : "") ", mics: " info
    gDivs := divs, gMousePane := mp
    return (best != "") ? best : bestAny
}
; pane number of an x position, counted by the dividers found in PickMic
PaneIdx(x) {
    global gDivs
    n := 0
    for d in gDivs
        if (x > d)
            n++
    return n
}

PressMain() {
    global recording, pressed, lastPt, lastHwnd, startText, holdMode, holdFrom, micName, pressTick, paneRightX, dpiF, lastDownTick, paneInfo, pendingPress, recTick
    gap := A_TickCount - lastDownTick
    lastDownTick := A_TickCount   ; every key-down, also repeats (see OnRelease)
    if recording            ; ignore key auto-repeat while held
        return
    ; (1.1.6: a press is no longer held back while the previous message is being
    ; sent; that send works on its own snapshot, see FinishRelease.)
    pressed := true
    pressTick := A_TickCount
    paneInfo := ""
    hwnd := ClaudeHwnd()
    if !hwnd {
        Notify("Claude isn't open. Start the Claude app and try again.")
        LogPress("Claude window not found")
        return
    }
    if !WinActive("ahk_id " hwnd) {
        WinActivate "ahk_id " hwnd
        WinWaitActive "ahk_id " hwnd,, 2
    }
    MouseGetPos &mx, &my
    dpiF := 1.0
    try dpiF := DllCall("GetDpiForWindow", "ptr", hwnd, "uint") / 96
    if !(dpiF > 0)
        dpiF := 1.0
    ; Instant feedback: the face symbol shows at the pointer at once ("I heard
    ; the key"); the scans below take 0.2-0.6 s. OnPress removes it again if
    ; nothing starts. It is click-through, so it can't get in the way.
    ShowIndicator()
    ; Fast path (hold-mode mics only): the mic element found last time in this pane
    ; is asked directly (name, place, enabled): a few milliseconds instead of
    ; scanning the whole window. Anything unexpected -> full scan below.
    mic := FastMic(hwnd, mx, my)
    fast := (mic != "")
    btns := ""
    if !fast {
        btns := AllButtons(hwnd)
        ; Split window: only the mic of the pane the mouse is in counts, so a mic of
        ; the neighbouring chat can't win just because it is nearer.
        mic := PickMic(hwnd, btns, mx, my)
        ; Dictation already running in THIS pane (a recording that never stopped: the
        ; mic button is then named "Stop dictation", so it isn't found as a mic and the
        ; mic of another chat would be picked, wrongly blamed as "another chat is
        ; dictating"). Stop it here instead of starting something new.
        here := ""
        for b in btns
            if (IsStopName(b.name) && PaneIdx(b.x) = gMousePane && Abs(b.y - my) < Px(900))
                here := b
        if (here != "") {
            lastHwnd := hwnd                 ; DoClick checks the window under the point against it
            ok := DoClick(here.x, here.y)
            Notify("Dictation was still running in this chat - stopped it. Hold the button again to dictate.")
            LogPress("dictation was still running in this pane (" here.name "): " (ok ? "clicked it" : "click skipped"))
            return
        }
        if (mic != "" && !mic.enabled) {
            ; The previous chat may still be finishing its dictation (mic greyed for
            ; a moment): look again for up to 1.5 s while the key is still held.
            loop 6 {
                if !pressed
                    break
                Sleep 250
                btns := AllButtons(hwnd)
                mic := PickMic(hwnd, btns, mx, my)
                if (mic = "" || mic.enabled)
                    break
            }
        }
        if (mic != "" && !mic.enabled) {
            ; Claude allows one dictation at a time: another chat is still recording
            Notify("Another chat is still dictating. Stop it there first (Stop dictation), then try again.")
            LogPress("mic is disabled: another chat is dictating", "mic: " mic.name " [x" mic.x " y" mic.y "]")
            return
        }
        if (mic = "") {
            MicNotFound(hwnd, btns)
            return
        }
    }
    lastPt := [mic.x, mic.y], lastHwnd := hwnd, micName := mic.name
    startText := ""
    if fast
        holdMode := true
    else {
        paneRightX := RightLimit(btns, mic)
        holdMode := RegExMatch(mic.name, HoldRx()) || HasHoldSibling(btns, mic)
        if (holdMode && PaneIdx(mic.x) = gMousePane)     ; remember it for the fast path
            CacheMic(hwnd, mic)
    }
    if holdMode {                            ; push-to-talk button: keep it pressed
        if !PtIsClaude(mic.x, mic.y) {
            Notify("Claude's window is covered or not in front - try again.")
            LogPress("window covered or not in front", "mic: " mic.name " [x" mic.x " y" mic.y "]")
            return
        }
        holdFrom := [mx, my]
        MouseMove mic.x - 3, mic.y - 3, 0
        Sleep 40
        MouseMove mic.x, mic.y, 0
        Sleep 40
        Click "down"
    } else {
        DoClick(mic.x, mic.y)
        if (WaitStop(hwnd, 1500) = "") {
            ; not recording yet (Claude still loading?): one more try, but only
            ; if the mic is still there - never click a spot that changed
            again := Nearest(AllButtons(hwnd), IsMicName, mic.x, mic.y, 60)
            if (again != "") {
                DoClick(again.x, again.y)
                started := WaitStop(hwnd, 1500) != ""
            } else
                started := false
            if !started {
                ; it may still start a moment later: then cancel it, so it
                ; never keeps running on its own
                if (late := WaitStop(hwnd, 1000)) != "" {
                    c := Nearest(AllButtons(hwnd), (n) => RegExMatch(n, "i)^\s*cancel\s+(dictat|record)"), late.x, late.y, Px(300), SamePane)
                    DoClick((c != "" ? c : late).x, (c != "" ? c : late).y)
                }
                Notify("Dictation didn't start. Claude may still be loading - wait a few seconds and try again.")
                WriteLog(LogHead("press") "dictation didn't start (no Finish dictation button), nothing else done`r`n")
                return
            }
        }
    }
    recording := true
    recTick := A_TickCount                   ; for the log: how long the start took
    TrayState(true)
    ShowFrame(hwnd, mic.x)                   ; (the face symbol is already up since the key-down)
    if fast                                  ; the scan the fast path skipped, done while the user speaks
        paneRightX := RightLimit(AllButtons(hwnd), mic)
    startText := InputText(hwnd, lastPt)     ; only needed at release: read after the start, not before
}

; --- fast path: remember the mic element of each pane ---------------------------
CacheMic(hwnd, mic) {
    global micCache, gDivEls, gMousePane
    if !micCache.Has(hwnd)
        micCache[hwnd] := Map()
    micCache[hwnd][gMousePane] := {el: mic.el, divEls: gDivEls}
}

FastMic(hwnd, mx, my) {
    global micCache, gDivs, gMousePane, paneInfo
    if !micCache.Has(hwnd)
        return ""
    ents := micCache[hwnd]
    divEls := ""
    for k, v in ents {
        divEls := v.divEls
        break
    }
    divx := []
    try {
        for e in divEls {
            loc := e.Location
            divx.Push(loc.x + loc.w // 2)
        }
    } catch {
        return ""
    }
    mp := 0
    for d in divx
        if (mx > d)
            mp++
    if !ents.Has(mp)
        return ""
    el := ents[mp].el
    try {
        nm := el.Name
        loc := el.Location
        en := el.IsEnabled
    } catch {
        return ""
    }
    if (!IsMicName(nm) || !en || loc.w < 10 || loc.h < 10)
        return ""
    x := loc.x + loc.w // 2, y := loc.y + loc.h // 2
    bp := 0
    for d in divx
        if (x > d)
            bp++
    if (bp != mp)
        return ""
    gDivs := divx, gMousePane := mp
    paneInfo := "fast path: cached mic x" x " in pane " mp ", mouse x " mx
    return {name: nm, x: x, y: y, enabled: en, el: el}
}

OnRelease(thisHotkey) {
    global pressed, releaseTick, pendingPress
    Trace("UP     recording=" recording " pending=" pendingPress)
    pressed := false
    if pendingPress {                        ; pressed while sending, released before we were free
        pendingPress := false
        Notify("Still sending the previous message - hold the button again.")
        return
    }
    if !recording
        return
    ; Don't wait here: while this thread sleeps, a second key-up (up-down-up
    ; bounce of the mouse software) would be thrown away by MaxThreadsPerHotkey
    ; and the recording would never stop (seen 2026-12-06, held 40 s). So only
    ; remember the time and decide in a timer; every new key-up restarts it.
    releaseTick := A_TickCount
    SetTimer(FinishRelease.Bind(), -200)     ; own timer object: runs even while an earlier one is still busy
}

FinishRelease() {
    global recording, pressed, lastPt, lastHwnd, startText, holdMode, holdFrom, micName, pressTick, busy, releaseTick, pendingPress, paneRightX, recTick, paneInfo
    global rPt, rHwnd, rStart, rRight, rHold, rPressTick, rMic, rPaneInfo, rRecTick
    if !recording
        return
    ; a key-up immediately followed by a key-down is a flicker of the button
    ; (or of the mouse software), not a real release: keep recording and wait
    ; for the next key-up. Decided by the key EVENTS, not GetKeyState: the
    ; hotkey blocks the key, so Windows' key state stays "down".
    if (lastDownTick > releaseTick) {
        pressed := true
        WriteLog(LogHead("flicker") "key-up ignored: the key was down again 0.2 s later`r`n")
        return
    }
    if busy {
        ; the previous message is still being sent and uses the r* snapshot:
        ; wait for it (a fresh timer object each time, so it can't be skipped)
        SetTimer(FinishRelease.Bind(), -100)
        return
    }
    recording := false
    TrayState(false)
    HideIndicator()                          ; before any click: the symbol must never get in the way
    if holdMode
        ReleaseHold()                        ; first of all: let go of the mouse button
    ; Snapshot of this dictation: from here on a NEW press may start at once
    ; while this message is verified and sent (that was the 1-2 s delay).
    rPt := lastPt, rHwnd := lastHwnd, rStart := startText, rRight := paneRightX
    rHold := holdMode, rPressTick := pressTick, rMic := micName, rPaneInfo := paneInfo, rRecTick := recTick
    busy := true                             ; only guards the snapshot now
    try DoRelease()
    catch as e {
        WriteLog("release error " FormatTime(, "yyyy-MM-dd HH:mm:ss") "  v" VERSION "  " e.Message "  (line " e.Line ")`r`n")
        Notify("Something went wrong while sending. See the log (tray icon -> Open log).")
    }
    finally busy := false
    ; the button was pressed again while we were still sending and is still held:
    ; start that dictation now instead of dropping it
    if pendingPress {
        pendingPress := false
        SetTimer StartPending, -20
    }
}
StartPending() {
    OnPress("")
}

; Hold mode: back onto the mic (in case the pointer drifted), then mouse up.
ReleaseHold() {
    global lastPt, holdFrom
    ; Return the pointer to where the user has it NOW (not where it was at the
    ; press: during the hold the user moves on, and snapping back to the old
    ; spot felt like the pointer "staying behind"). Already on the mic: no jump.
    MouseGetPos &cx, &cy
    if (Abs(cx - lastPt[1]) > Px(40) || Abs(cy - lastPt[2]) > Px(40)) {
        MouseMove lastPt[1], lastPt[2], 0
        Click "up"
        Sleep 15
        MouseMove cx, cy, 0
    } else
        Click "up"
}
DoRelease() {
    global rPt, rHwnd, rStart, rHold, rPressTick
    logTxt := LogHead("release", true)
    tap := (A_TickCount - rPressTick) < SetInt("MinHoldMs", 500)
    nearBtns := "", stopBtn := ""
    if rHold {
        nearBtns := "(hold mode)`r`n"
        ; Claude treats a short click on "Press and hold to record" as "start
        ; recording and keep going" (button becomes "Stop dictation"). Never
        ; leave it running: if it appeared in our chat, click it.
        ; Only after a TAP: a real hold never leaves "Stop dictation" behind, and
        ; waiting 1.5 s here for nothing was most of the delay before a new press
        ; could start (the late check below still catches a slow one).
        if (tap && (st := WaitStop(rHwnd, 1500, true)) != "") {
            RelClick(st.x, st.y)
            nearBtns .= "   Claude kept recording after release (" st.name "): clicked it`r`n"
            stopBtn := st
        }
    } else {
        for b in AllButtons(rHwnd) {
            if (Abs(b.y - rPt[2]) < 400 && b.x >= rPt[1] - 60)   ; own chat only, not the chat list
                nearBtns .= "   " b.name " [x" b.x " y" b.y (b.enabled ? "" : " disabled") "]`r`n"
            if IsStopName(b.name) && SamePaneR(b)
                stopBtn := b
        }
        if (stopBtn = "") {
            ; never click the mic here: it would START a new dictation
            Notify("Dictation wasn't running, nothing was sent.")
            WriteLog(logTxt "buttons at release:`r`n" nearBtns "no Finish dictation button: dictation wasn't running, nothing done`r`n")
            return
        }
        if tap {                             ; too short: cancel instead of sending
            cancel := Nearest(AllButtons(rHwnd), (n) => RegExMatch(n, "i)^\s*cancel\s+(dictat|record)"), stopBtn.x, stopBtn.y, 300, SamePaneR)
            RelClick((cancel != "" ? cancel : stopBtn).x, (cancel != "" ? cancel : stopBtn).y)
        } else
            RelClick(stopBtn.x, stopBtn.y)
        ; make sure it really stopped: if the button is still there, click again
        loop 2 {
            Sleep 500
            againB := Nearest(AllButtons(rHwnd), IsStopName, stopBtn.x, stopBtn.y, 60)
            if (againB = "")
                break
            RelClick(againB.x, againB.y)
            nearBtns .= "   (stop clicked again)`r`n"
        }
    }
    logTxt .= "buttons at release:`r`n" nearBtns "stop button: " (stopBtn = "" ? "-" : stopBtn.name) "`r`n"
    if tap {
        Notify("Hold the button while you speak. A short tap sends nothing.")
        WriteLog(logTxt "short tap (under MinHoldMs): dictation " (rHold ? "released" : "cancelled") ", nothing sent`r`n")
        return
    }
    if (Set("AutoSend", "1") != "1") {
        WriteLog(logTxt "AutoSend=0: text left in the box`r`n")
        return
    }
    ; Wait until the dictated text has arrived in the message box and has
    ; stopped changing, then press Send of THAT chat.
    t0 := A_TickCount
    deadline := t0 + SetInt("MaxWaitMs", 15000)
    prev := "", stable := 0, ready := false, noBox := false, dumped := false
    Sleep 150                                ; (was 400: text lands within ~0.4 s, and every ms here blocks the next press)
    while (A_TickCount < deadline) {
        t := InputText(rHwnd, rPt)
        if (t = -1) {
            noBox := true
            logTxt .= (A_TickCount - t0) "ms: message box not found`r`n"
            break
        }
        changed := (t != "" && t != rStart)
        stable := (changed && t = prev) ? stable + 1 : 0
        logTxt .= (A_TickCount - t0) "ms: len=" StrLen(t) " stable=" stable "`r`n"
        if (!dumped && t = "" && (prev != "" || A_TickCount - t0 > 3000)) {
            dumped := true                   ; the box went empty (or never filled): record every text field
            logTxt .= EditDump(rHwnd)
        }
        ; Nothing at all after a few seconds (too short a hold: Claude has nothing
        ; to transcribe): stop waiting, so the next press isn't blocked for 15 s.
        ; Slowest real transcription seen: 3.3 s.
        if ((t = "" || t = rStart) && A_TickCount - t0 > SetInt("NoTextMs", 6000))
            break
        prev := t
        if (stable >= 2) {
            ready := true
            break
        }
        Sleep 120
    }
    if rHold && (late := WaitStop(rHwnd, 0, true)) != "" {
        ; Claude kept recording and showed its stop button only after our first look
        ; (slow, or busy while switching chats): never leave it running
        RelClick(late.x, late.y)
        logTxt .= "   late: Claude was still recording (" late.name "), clicked it`r`n"
    }
    if noBox                                 ; can't read the box: plain wait
        Sleep SetInt("EnterDelayMs", 2500)
    if !(ready || noBox) {
        Notify("No text arrived from Claude's dictation, nothing was sent. If Windows or Claude has only just started, wait a few seconds and try again.")
        WriteLog(logTxt "no text arrived: nothing sent`r`nready=0`r`n")
        return
    }
    ; The Send button can appear only a moment after the text, so wait for it.
    sendBtn := WaitSend(1500)
    if !(sendBtn != "" && sendBtn.enabled) && !recording && WinActive("ahk_id " rHwnd) {
        ; Send hidden (Claude still answering, or dictation finishing): Enter
        ; sends / queues the message from the box
        box := ChatInputBox(rHwnd, rPt)
        focused := false
        if (box != "") {
            try box.el.SetFocus()
            Sleep 80
            try focused := box.el.HasKeyboardFocus
        }
        if focused {                         ; Enter only into OUR chat's box
            Send "{Enter}"
            logTxt .= (A_TickCount - t0) "ms: Send hidden, pressed Enter`r`n"
        } else
            logTxt .= (A_TickCount - t0) "ms: Send hidden, box not focused - Enter not pressed`r`n"
        sendBtn := WaitSend(3000)
    }
    logTxt .= (A_TickCount - t0) "ms: send button " (sendBtn = "" ? "none" : sendBtn.enabled ? "ready" : "disabled") "`r`n"
    if (sendBtn != "" && sendBtn.enabled) {
        ; Invoke first (no mouse): a toast over the button, or the user moving to
        ; another window, can't make it miss. The mouse click is only the fallback.
        via := ""
        try {
            sendBtn.el.InvokePattern.Invoke()
            via := "Invoke"
        }
        if (via = "" || !WaitBoxEmpty(1500)) {
            ok := RelClick(sendBtn.x, sendBtn.y, true)
            via .= (via = "" ? "" : " (box not empty), then ") (ok ? "mouse click" : "mouse click skipped: window covered")
        }
        logTxt .= "Send (" sendBtn.name ") via " via "`r`n"
    }
    ; check the result: the box must be empty now
    sent := false
    loop 10 {
        Sleep 200
        a := InputText(rHwnd, rPt)
        if (a = "" || a = rStart) {
            sent := true
            break
        }
    }
    if !sent {
        ; The mouse click can be swallowed (a toast or popup over the Send button
        ; takes it: seen 2026-12-06, second monitor, and with an attached image).
        ; Second try: UIA "Invoke" on the button (no mouse, so nothing can cover it).
        again := WaitSend(500)
        if (again != "" && again.enabled) {
            logTxt .= "text still there (Send at x" again.x " y" again.y "): trying Invoke`r`n"
            try again.el.InvokePattern.Invoke()
            catch as e
                logTxt .= "   Invoke failed: " e.Message "`r`n"
            sent := WaitBoxEmpty(2000)
        }
    }
    if !sent && !recording && WinActive("ahk_id " rHwnd) {
        ; Third try: Enter, but only into OUR chat's box and only if it still has the text
        box := ChatInputBox(rHwnd, rPt)
        focused := false
        if (box != "") {
            try box.el.SetFocus()
            Sleep 80
            try focused := box.el.HasKeyboardFocus
        }
        if (focused && InputText(rHwnd, rPt) != "") {
            Send "{Enter}"
            logTxt .= "still there: pressed Enter in the box`r`n"
            sent := WaitBoxEmpty(2000)
        } else
            logTxt .= "still there: box not focused or empty, Enter not pressed`r`n"
    }
    logTxt .= "box after sending: " (sent ? "empty (sent)" : "text still there") "`r`n"
    if !sent {
        Notify("The text is in the box but wasn't sent. Press Enter to send it.")
        logTxt .= "buttons near the box:`r`n"
        for b in AllButtons(rHwnd)
            if (Abs(b.y - rPt[2]) < 400 && b.x >= rPt[1] - 60)
                logTxt .= "   " b.name " [x" b.x " y" b.y (b.enabled ? "" : " disabled") "]`r`n"
    }
    WriteLog(logTxt "ready=" ready "`r`n")
}

; Is the message box empty (or back to what it was before) within ms?
WaitBoxEmpty(ms) {
    global rHwnd, rPt, rStart
    endT := A_TickCount + ms
    loop {
        a := InputText(rHwnd, rPt)
        if (a = "" || a = rStart)
            return true
        if (A_TickCount > endT)
            return false
        Sleep 200
    }
}

WaitSend(ms) {
    global rHwnd, rPt
    endT := A_TickCount + ms
    loop {
        b := Nearest(AllButtons(rHwnd), (n) => RegExMatch(n, SendRx()), rPt[1], rPt[2], 2500, SamePaneR)
        if (b != "" && b.enabled) || (A_TickCount > endT)
            return b
        Sleep 200
    }
}

; --- diagnostic: dump every button in the Claude window ------------------------
DumpButtons(hwnd := 0) {
    if !hwnd
        hwnd := ClaudeHwnd()
    if !hwnd {
        MsgBox "Claude window not found.", APP
        return
    }
    claudeVer := "?"
    try claudeVer := FileGetVersion(WinGetProcessPath("ahk_id " hwnd))
    out := APP " " VERSION " button list  " FormatTime(, "yyyy-MM-dd HH:mm") "`r`n"
         . "Claude app " claudeVer "  |  Windows " A_OSVersion "  |  AutoHotkey " A_AhkVersion "`r`n"
         . ">> = mic button   S> = send button`r`n`r`n"
    try {
        for b in AllButtons(hwnd) {
            aid := ""
            try aid := b.el.AutomationId
            out .= (IsMicName(b.name) ? ">> " : RegExMatch(b.name, SendRx()) ? "S> " : "   ")
                 . b.name "   [x" b.x " y" b.y (b.enabled ? "" : " disabled") "]"
                 . (aid != "" ? "   id=" aid : "") "`r`n"
        }
    } catch as e {
        out .= "ERROR: " e.Message
    }
    f := A_ScriptDir "\" APP "_buttons.txt"
    try FileDelete f
    FileAppend out, f, "UTF-8"
    Run 'notepad.exe "' f '"'
}
