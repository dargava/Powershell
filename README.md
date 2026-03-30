# SumatraPDF Window Manager

A pair of PowerShell scripts to control and lock the position of a [SumatraPDF](https://www.sumatrapdfreader.org/) window on Windows — including support for multi-monitor setups.

---

## Scripts

| Script | Purpose |
|---|---|
| `Move-SumatraPDFWindow.ps1` | Move and/or resize the SumatraPDF window |
| `Watch-SumatraPDFPosition.ps1` | Continuously enforce a position, correcting it if moved |

Both scripts must be placed in the **same folder**.

---

## Requirements

- Windows 10 or later
- PowerShell 5.1 or later
- [SumatraPDF](https://www.sumatrapdfreader.org/)

---

## Setup

Allow local scripts to run (run once as Administrator if needed):

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

---

## Move-SumatraPDFWindow.ps1

Moves and/or resizes the SumatraPDF window. Does nothing if the window is already at the specified position and size.

### Parameters

| Parameter | Type | Default | Description |
|---|---|---|---|
| `-X` | int | `0` | Left position (absolute, or relative offset within `-Screen`) |
| `-Y` | int | `0` | Top position (absolute, or relative offset within `-Screen`) |
| `-Width` | int | `0` | Window width. If `0`, keeps current width |
| `-Height` | int | `0` | Window height. If `0`, keeps current height |
| `-Screen` | int | `0` | Target screen number (1-based). If `0`, uses absolute coordinates |
| `-Info` | switch | | Print current window position, size, and all detected screens |
| `-Verbose` | switch | | Show diagnostic messages |

### Examples

```powershell
# Move to absolute position, keep current size
.\Move-SumatraPDFWindow.ps1 -X 100 -Y 50

# Move and resize to absolute coordinates
.\Move-SumatraPDFWindow.ps1 -X 0 -Y 0 -Width 1280 -Height 900

# Move to the top-left corner of screen 2
.\Move-SumatraPDFWindow.ps1 -Screen 2

# Move to an offset of (100, 50) within screen 2
.\Move-SumatraPDFWindow.ps1 -Screen 2 -X 100 -Y 50

# Move and resize on screen 2
.\Move-SumatraPDFWindow.ps1 -Screen 2 -X 0 -Y 0 -Width 1920 -Height 1080

# Show current window position and available screens
.\Move-SumatraPDFWindow.ps1 -Info

# Capture Info output into a variable
$info = .\Move-SumatraPDFWindow.ps1 -Info
# $info[0] → "X=120 Y=45 Width=1280 Height=900"
# $info[1] → "Screen=1 X=0 Y=0 Width=1920 Height=1080"
# $info[2] → "Screen=2 X=1920 Y=0 Width=2560 Height=1440"

# Show diagnostic output
.\Move-SumatraPDFWindow.ps1 -Screen 2 -Verbose
```

### Notes

- `-X` and `-Y` are **relative to the chosen screen** when `-Screen` is used, so `-Screen 2 -X 0 -Y 0` means the top-left corner of screen 2.
- If the specified `-Screen` number does not exist, the script exits silently (or with a message if `-Verbose` is set).
- The script enumerates all windows belonging to the SumatraPDF process and picks the largest one, which reliably targets the main document window regardless of how Windows reports the process handle.
- Uses `SetWindowPos` to flush Windows' internal position cache before reading, preventing stale coordinate reads.
- All messages are suppressed by default and only shown with `-Verbose`. The `-Info` output always goes to stdout and can be captured in a variable.

---

## Watch-SumatraPDFPosition.ps1

Runs a continuous loop that enforces the SumatraPDF window position. If the window is moved, it snaps it back. If SumatraPDF is not running, it waits until it starts.

### Parameters

| Parameter | Type | Default | Description |
|---|---|---|---|
| `-X` | int | `0` | Target left position |
| `-Y` | int | `0` | Target top position |
| `-Width` | int | `0` | Target width. If `0`, keeps current width |
| `-Height` | int | `0` | Target height. If `0`, keeps current height |
| `-Screen` | int | `0` | Target screen number (1-based) |
| `-Interval` | int | `2000` | Check interval in milliseconds |
| `-Verbose` | switch | | Show status messages each iteration |

### Examples

```powershell
# Lock to top-left of screen 2, check every 2 seconds
.\Watch-SumatraPDFPosition.ps1 -Screen 2

# Lock to a specific position and size
.\Watch-SumatraPDFPosition.ps1 -X 100 -Y 50 -Width 1280 -Height 900

# Lock to screen 2 with a faster check interval and verbose output
.\Watch-SumatraPDFPosition.ps1 -Screen 2 -Interval 500 -Verbose
```

Stop the watcher at any time with **Ctrl+C**.

### Notes

- Each check runs `Move-SumatraPDFWindow.ps1` in an isolated subprocess, which prevents PowerShell control flow from leaking between scripts.
- If SumatraPDF is not running, the watcher simply waits and retries each interval — it will begin enforcing the position automatically once SumatraPDF launches.
- Both scripts must be in the same directory for the watcher to find the move script.

---

## How It Works

`Move-SumatraPDFWindow.ps1` uses the Windows API via inline C# (`Add-Type`) to:

1. Enumerate all top-level windows belonging to the SumatraPDF process (`EnumWindows`)
2. Select the largest window by area (the main document window)
3. Flush the position cache with `SetWindowPos` before reading coordinates
4. Skip the move entirely if position and size already match the target
5. Enumerate connected monitors via `EnumDisplayMonitors` to resolve screen-relative coordinates

---

## License

MIT
