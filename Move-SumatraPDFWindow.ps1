# Move-SumatraPDFWindow.ps1
# Usage: .\Move-SumatraPDFWindow.ps1 -Screen 2 [-X 100 -Y 100] [-Width 1280 -Height 800] [-Verbose]
#        .\Move-SumatraPDFWindow.ps1 -X 100 -Y 100 [-Width 1280 -Height 800] [-Verbose]
#        .\Move-SumatraPDFWindow.ps1 -Info
#        $info = .\Move-SumatraPDFWindow.ps1 -Info

param (
    [int]$Screen = 0,
    [int]$X = 0,
    [int]$Y = 0,
    [int]$Width = 0,
    [int]$Height = 0,
    [switch]$Verbose,
    [switch]$Info
)

if (-not ([System.Management.Automation.PSTypeName]'WinAPIMover').Type) {
    Add-Type @"
    using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Text;
    public class WinAPIMover {
        public delegate bool EnumWindowsProc(IntPtr h, IntPtr l);
        public delegate bool MonitorEnumProc(IntPtr hMonitor, IntPtr hdc, ref RECT r, IntPtr lParam);

        [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc f, IntPtr l);
        [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
        [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
        [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int ht, bool r);
        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
        [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
        [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr hWndAfter, int x, int y, int w, int ht, uint flags);
        [DllImport("user32.dll")] public static extern bool EnumDisplayMonitors(IntPtr hdc, IntPtr clip, MonitorEnumProc f, IntPtr lParam);

        [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }

        private static List<RECT> _monitors;
        private static bool MonitorCallback(IntPtr hMonitor, IntPtr hdc, ref RECT r, IntPtr lParam) {
            _monitors.Add(r); return true;
        }

        public static List<IntPtr> GetWindowsForPid(int pid) {
            var result = new List<IntPtr>();
            EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if ((int)p == pid) result.Add(h); return true; }, IntPtr.Zero);
            return result;
        }
        public static RECT GetFreshWindowRect(IntPtr h) {
            SetWindowPos(h, IntPtr.Zero, 0, 0, 0, 0, 0x0002 | 0x0001 | 0x0004);
            RECT r; GetWindowRect(h, out r); return r;
        }
        public static List<RECT> GetMonitors() {
            _monitors = new List<RECT>();
            EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, MonitorCallback, IntPtr.Zero);
            return _monitors;
        }
    }
"@
}

& {
    $proc = Get-Process -Name "SumatraPDF" -ErrorAction SilentlyContinue
    if (-not $proc) { if ($Verbose) { Write-Host "SumatraPDF is not running." -ForegroundColor Yellow }; break }

    $monitors = [WinAPIMover]::GetMonitors()

    $bestHwnd = $null; $bestArea = 0
    foreach ($h in [WinAPIMover]::GetWindowsForPid([int]$proc.Id)) {
        $r = [WinAPIMover]::GetFreshWindowRect($h)
        $w = $r.Right - $r.Left; $ht = $r.Bottom - $r.Top; $area = $w * $ht
        if ($Verbose) { Write-Host "  Handle=$h  Pos=($($r.Left),$($r.Top))  Size=${w}x${ht}  Visible=$([WinAPIMover]::IsWindowVisible($h))" }
        if ($area -gt $bestArea) { $bestArea = $area; $bestHwnd = $h }
    }
    if (-not $bestHwnd -or $bestArea -eq 0) { if ($Verbose) { Write-Host "No usable window found." -ForegroundColor Red }; break }

    $r2 = [WinAPIMover]::GetFreshWindowRect($bestHwnd)
    $curW = $r2.Right - $r2.Left; $curH = $r2.Bottom - $r2.Top

    if ($Info) {
        Write-Output "X=$($r2.Left) Y=$($r2.Top) Width=$curW Height=$curH"
        for ($i = 0; $i -lt $monitors.Count; $i++) {
            $m = $monitors[$i]; $mw = $m.Right - $m.Left; $mh = $m.Bottom - $m.Top
            Write-Output "Screen=$($i+1) X=$($m.Left) Y=$($m.Top) Width=$mw Height=$mh"
        }
        break
    }

    if ($Screen -gt 0) {
        if ($Screen -gt $monitors.Count) { if ($Verbose) { Write-Host "Screen $Screen does not exist. Available: 1..$($monitors.Count)." -ForegroundColor Red }; break }
        $m = $monitors[$Screen - 1]
        $X = $m.Left + $X; $Y = $m.Top + $Y
        if ($Verbose) { Write-Host "Screen $Screen selected: origin=($($m.Left),$($m.Top)) -> target=($X,$Y)" }
    }

    if ($Width  -eq 0) { $Width  = $curW }
    if ($Height -eq 0) { $Height = $curH }

    if ($r2.Left -eq $X -and $r2.Top -eq $Y -and $curW -eq $Width -and $curH -eq $Height) { if ($Verbose) { Write-Host "Already at X=$X Y=$Y Size=${Width}x${Height}, nothing to do." -ForegroundColor Cyan }; break }

    [WinAPIMover]::ShowWindow($bestHwnd, 9) | Out-Null
    Start-Sleep -Milliseconds 200
    $ok = [WinAPIMover]::MoveWindow($bestHwnd, $X, $Y, $Width, $Height, $true)
    if ($Verbose) { if ($ok) { Write-Host "Moved to X=$X Y=$Y Size=${Width}x${Height}" -ForegroundColor Green } else { Write-Host "Move failed." -ForegroundColor Red } }
}
