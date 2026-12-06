# CLAUDE.md: notes for working on PushToDictate with Claude

PushToDictate is a single AutoHotkey v2 script (`PushToDictate.ahk`) that turns
a held button into push-to-talk for the **Claude desktop app on Windows**. It
uses Windows UI Automation through the bundled `UIA.ahk` (UIA-v2 by Descolada,
MIT). It never uses screen coordinates from settings: it finds Claude's buttons
by their accessible **names**.

If you are an AI assistant helping someone change this project: read this file,
then `PushToDictate.ahk` (about 1,000 lines, comments explain each part). Ask the
user for their `PushToDictate_log.txt` and `PushToDictate_buttons.txt` before
guessing. AutoHotkey can only be run on the user's Windows PC.

## Files
| File | What it is |
|---|---|
| `PushToDictate.ahk` | The whole program. |
| `UIA.ahk`, `UIA-LICENSE.txt` | UI Automation library (do not edit; update from upstream). |
| `PushToDictate.ico`, `PushToDictate-rec.ico` | Tray icon: idle (blue) / recording (red). White mouse (right) + speech bubble (left, next to the left button) with three sound waves leaving the mouse towards the bubble. FINAL, approved by the author: do not redesign. Reads at 16-24 px, unlike the earlier thin face profile. Source art: tools/logo/. Multi-size (16-256 px). |
| `PushToDictate-face.ico` | Red face in profile with sound waves; shown as the small symbol next to the mouse pointer while recording (`ShowIndicator`). Packed into the .exe with `FileInstall`, cached in %TEMP% as `PushToDictate-face-<VERSION>.ico`. |
| `PushToDictate.ini` | Created on first run, next to the script. `[settings]` (`Hotkey`, `AutoSend`, `MaxWaitMs`, `EnterDelayMs`, `MinHoldMs`, `Indicator`, `DiagHotkey`), `[buttons]` (overrides, normally commented out), `[state]`. |
| `PushToDictate_log.txt` | Last attempts (about 8,000 characters): timings, text lengths, button names of the active chat. Never the user's text. |
| `PushToDictate_buttons.txt` | Written by tray → Save button list or Ctrl+Alt+F12: every button in the Claude window with name, centre and enabled state. May contain chat titles. |

## How one dictation works
Every step is verified before the next one; a click alone proves nothing.
1. **Press** (`OnPress`, Critical): ignored while a previous message is still
   being sent (`busy`). Take the Claude window under the mouse
   (`ClaudeHwnd`), activate it, collect all buttons and pick the mic button
   **nearest to the mouse** (`NameRx`, not `SkipRx`). Remember its position
   (`lastPt`), the start of the next chat to the right (`RightLimit`), the
   window DPI (`dpiF`) and the text already in the box.
   - Toggle mic (`Dictate`, main window): click, then **"Finish dictation"
     must appear** (`WaitStop`). One retry if the mic is still there; if it
     still doesn't start: notification, and if it starts late it is cancelled.
   - Hold mic (`Press and hold to record`, or any mic with `Dictation
     settings` next to it): mouse button **down** and kept down.
   - Once recording is confirmed: red tray icon and the red face symbol (icon
     `-face.ico`, 32 px) next to the mouse pointer (`ShowIndicator`, switch off with `Indicator=0`).
2. **Release** (`OnRelease`): wait 0.2 s; if a new key-down EVENT arrived
   meanwhile (`lastDownTick`), it was a flicker: keep recording. Don't use
   GetKeyState for this: the hotkey blocks the key, so its state stays "down". The symbol is removed (`HideIndicator`) before anything
   is clicked. Hold mode: release the mouse button first
   (`ReleaseHold`, also on exit). Then `DoRelease` runs with `busy` set:
   - toggle: click **only** "Finish dictation" (or "Cancel dictation" for a
     tap shorter than `MinHoldMs`). **Never click the mic on release**: if no
     stop button is there, dictation wasn't running, so do nothing.
   - a tap sends nothing.
3. **Wait for the text**: poll the message box of the same chat
   (`ChatInputBox`) every 250 ms until it changed and stayed the same for 2
   polls, at most `MaxWaitMs`. No text -> nothing is sent.
4. **Send**: wait for an enabled send button of the same chat (`WaitSend`).
   If it's hidden (Claude still answering), press Enter only if our chat's box
   really has keyboard focus. Then check that the box is empty.
5. Write the attempt to the log (`WriteLog`, also for every early stop).

## Rules that fixed real bugs (keep them)
- **Same chat only (`SamePane`)**: in a split window the neighbouring chat's
  Send can be nearer than our own. Send and stop buttons are accepted only to
  the RIGHT of the mic, on about the same row, and LEFT of the next chat's mic
  (`RightLimit`). The message box is the Edit whose width covers the mic x.
- **Hold button tapped = Claude keeps recording**: a short click on "Press
  and hold to record" makes Claude record continuously (button becomes
  "Stop dictation"). After every hold-mode release, if "Stop dictation"
  appears in our chat within 0.8 s, click it.
- **Disabled mic = another chat is dictating** (one dictation at a time):
  notify, do nothing.
- **Right limit of a pane** = first composer button of the next chat on the
  same row (`Add`, mic, stop, `Dictation settings`), not only its mic, since
  the mic's name changes while it records.
- **Send is verified**: if the box isn't empty after clicking Send, click once
  more if Send is still enabled; every click result is logged.
- **Click only into Claude (`PtIsClaude`)**: before every click the window
  under the point must be the Claude window; otherwise the click is skipped.
- **One dictation at a time (`busy`)**: a press during the send phase would
  overwrite the globals and lose its own key-up (MaxThreadsPerHotkey 1).
- **Pixel limits scale with DPI (`Px`)**; ini numbers are read with `SetInt`
  (a typo falls back to the default instead of throwing).
- **Elements outside the window rect are skipped** (not "y < 0", which broke
  monitors placed above the main one).
- **The recording symbol never gets in the way (`ShowIndicator`)**: it is a
  click-through (`WS_EX_TRANSPARENT`), never-activated (`WS_EX_NOACTIVATE`)
  window (picture control with the face icon, colour key `010101` made see-through with `WinSetTransColor`; falls back to a red dot if the icon file is missing), placed 12/10 px (DPI-scaled) off the pointer, and destroyed in
  `OnRelease` before the first click. A layered window shows nothing until
  `WinSetTransparent`/`WinSetTransColor` is called, so keep that call. Don't show it while the
  script itself is moving the mouse to click (that is why it appears only
  after recording is confirmed).
- **Cached icon in the temp folder carries the version in its name**
  (`PushToDictate-rec-<VERSION>.ico`, `PushToDictate-face-<VERSION>.ico`): the red icon is unpacked only if the
  file doesn't exist, so a fixed name would keep an old icon after an update.
- **Changing any packed icon means bumping `VERSION`**: the temp-folder copies (`-rec-<VERSION>.ico`, `-face-<VERSION>.ico`) are created only if missing, so same version = the old picture stays (seen in 1.1.1: a wrong face icon was cached and survived a fixed rebuild). Also build each icon from the artwork on the user's PC or the project's `tools/logo`, never from an old copy in the workspace.
- **`EditDump` (1.1.3+, diagnostics only)**: when the message box reads empty after having had text (or stays empty >3 s), the log lists every text field with its length. Added to catch the intermittent "len=0 although the text is visible" case (2026-12-02, once after a restart, once with Claude's "View memory" toast on screen). Open question: does the toast shift the layout so a different Edit is picked? Read the log before changing `ChatInputBox`.
- **"No text arrived"** (ready=0, len=0 all the way) means Claude produced no
  text; nothing is sent. Seen on the first try right after Windows started;
  the notification says to wait a few seconds and try again.
- **Never click "Stop response"**: the stop regex requires dictation/recording
  words, and `IsStopName` rejects names containing response / generat /
  answer. Otherwise releasing the key while Claude answers interrupts Claude.
- **Pane by mouse position (`PickMic`, 1.1.5)**: both chats of a split window
  are in ONE web view (tested: its rect covered both). The border is the UIA
  element Thumb named "Resize Chat and Thread" (3 px wide, full height). Only
  mics on the mouse's side count (pane index = number of dividers left of x).
  A first attempt using message-box widths failed: the gap between the boxes is
  not symmetric around the divider. The log shows `pane: mouse x .. pane N, dividers ..`.
- **Claude still loading (1.1.5)**: no mic found within 10 min of Windows start
  (`A_TickCount`) or with fewer than 3 buttons seen = notification "Claude is
  still loading", no update dialog. Every early stop of a press is logged
  (`LogPress`); unexpected errors in press/release are caught and logged.
- **Our own toast can cover Send (1.1.5)**: key auto-repeat after a release made
  "Still sending the previous message" toasts pop up over Claude's Send button
  and `PtIsClaude` skipped the click. Repeats (gap < 400 ms) are now silent. If a
  click is skipped or doesn't send, Send is tried by UIA `Invoke` (no mouse),
  then Enter into our own box. Release is decided in a timer (`FinishRelease`),
  never by sleeping in the key-up thread (a second up would be dropped = stuck recording).
- **Messages never use Windows toasts (1.1.5)**: `Notify` draws its own small
  click-through, no-focus window at the top centre of the mouse's monitor
  (`ShowToast`, 3.5 s). Windows' bottom-right toasts covered Claude's Send button.
  Send is pressed with UIA `Invoke` first (mouse only as fallback). If no text
  appears 6 s after release (`NoTextMs`), stop waiting (too-short hold) so the
  next press isn't blocked for 15 s.
- **Where messages show (1.1.5)**: `ShowToast` puts them in the centre of the
  pane under the mouse (`PaneSpan`, ~45 % of the window height), never at the
  bottom (Send). While recording, a thin red click-through frame (`ShowFrame`,
  4 bars, `Frame=0` in the ini switches it off) marks the pane; it is removed in
  `HideIndicator` before any click. A press while still sending is remembered
  (`pendingPress`) and started when sending ends. Log lines say `start took Nms`.
- **Start speed (1.1.5)**: the face symbol appears at the key-down (before any
  scan) and `OnPress` removes it if nothing started. Hold-mode mics use a fast
  path (`FastMic`/`CacheMic`): the mic and divider UIA elements remembered per
  pane are asked directly; any exception or mismatch falls back to the full scan.
  Frame top/bottom per pane geometry are cached. `startText`, `RightLimit` and
  the frame scan happen after the mouse is down, not before.
- **A new press never waits for the previous send (1.1.6)**: `FinishRelease`
  copies the dictation's state into `r*` globals (`rPt`, `rHwnd`, `rStart`,
  `rRight`, `rHold`, ...), and `DoRelease`/`WaitSend`/`WaitBoxEmpty`/`SamePaneR`
  use only those, so `PressMain` has no `busy` gate any more. `busy` only
  protects the snapshot (a second release waits, with a fresh `FinishRelease.Bind()`
  timer: a timer object can't start again while its own thread runs). While a new
  dictation is `recording` the release phase never uses the mouse or focus
  (`RelClick`, no Enter fallback). The 1.5 s `WaitStop` in hold mode runs only
  after a TAP (it cost 1.5 s per release for nothing). Measured before: busy
  window 1.5-2.6 s after each release.
- **Frame must match the pane, not the window (1.2.1)**: with a thread panel open,
  the pane ends ~80 px before the window's right edge (toolbar), so `FrameYSpan`'s old
  "both pane edges must match a Group" test found nothing and the red frame covered
  the whole window. Now a side that is a divider is matched by the Group's edge on that
  side only, and `lo`/`hi` are narrowed to the matched Groups. Found by a UIA probe
  dumping Groups (>250 px high), Edits and Thumbs of the live window.
- **Hold mode also by neighbour (`HasHoldSibling`)**: right after Windows
  starts, the project/split mic can be named `Dictate` although it records
  only while held. A `Dictation settings` button next to the mic means hold
  mode; the main window has the `Microphone` arrow instead.
- **Wake every web view**: each chat pane has its own
  `Chrome_RenderWidgetHostHWND`; `AllRoots` sends `WM_GETOBJECT` to each,
  otherwise the second pane's buttons are invisible to UIA.
- **Critical in the press handler**, so the key-up waits for the press to finish.
- **DPI**: `SetThreadDpiAwarenessContext(-4)` for monitors with different scaling.
- **AutoHotkey v2 name traps**: don't name variables `log` or `until`, and
  don't define functions that shadow built-ins (`InputBox` broke UIA.ahk).
  In v2 a timer is switched off with `SetTimer fn, 0`; the v1 word `"Off"`
  throws "Parameter #2 of SetTimer requires a Number" (seen in 1.1.0 testing).
  Names are case-insensitive: a global variable may not share a name with a
  function (`rightLimit` vs `RightLimit()` stopped the compiler).

## Button names (Claude desktop app, December 2026)
| Place | Mic | While recording | Send |
|---|---|---|---|
| Main window | `Dictate` (toggle); arrow `Microphone` = device menu, skipped | `Finish dictation`, `Cancel dictation` | `Send message` (hidden while recording; `Stop response` while Claude answers) |
| Project and split windows (chat, thread) | `Press and hold to record` (hold); `Dictation settings` skipped | — | `Send` (disabled when the box is empty) |

When Claude renames a button: update the default regex in the script
(`NameRx`, `HoldRx`, `SkipRx`, `SendRx`, `StopRx`), bump `VERSION`, publish
a release. Users can override a regex in `[buttons]` of their ini meanwhile.

## Hotkey
`[settings] Hotkey=` (default `F13`). F13–F24: global. `XButton1/2`: only while
the mouse is over a Claude window (`CondDown`). Other keys: over Claude or
while Claude is active. The key-up hotkey also fires while `pressed` is true,
so releasing outside Claude still stops recording. Mouse L/R/M buttons and the
wheel are refused.

## Reading the log
```
release <time>  v<version>  hotkey=F13  textBefore=0 chars
mic: Press and hold to record [x4920 y1593]     <- which mic was used
buttons at release: ...                         <- own chat only
stop button: Finish dictation | none, clicked mic spot
422ms: len=180 stable=0 ...                     <- text length while waiting
985ms: send button ready
clicked Send (Send message)
ready=1                                         <- text was detected and stable
```
`ready=0` with `len=0` throughout: Claude produced no text (too short a press,
no microphone, transcription failed). `send button disabled` / `none`: look at
the buttons listed under "buttons near the box".

## Style
- Keep it one script; English comments and English UI (Setup window also has
  Russian, chosen by `A_Language`).
- Test on the user's PC: main chat, split window (chat + thread), two
  monitors, and dictating while Claude is answering.
- The README is in English, Georgian and Russian; keep all three in sync.
