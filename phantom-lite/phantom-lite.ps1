# Phantom Lite (PowerShell edition)
# Ultra-light activity keeper for Manic Time. Sends a harmless Shift keystroke
# once per second so the machine never looks idle, with a single tray on/off
# toggle. Runs under Microsoft-signed powershell.exe, which Smart App Control
# trusts - a locally compiled .exe is blocked by SAC on this laptop.
# ASCII only on purpose: PowerShell 5.1 misreads a non-ASCII .ps1 without a BOM.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class PL {
    [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
    [DllImport("kernel32.dll")] public static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] public static extern bool SetProcessWorkingSetSize(IntPtr p, IntPtr min, IntPtr max);
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
    // Shift down + up: registers as keyboard input for Manic Time, changes nothing typed.
    public static void Shift() { keybd_event(0x10,0,0,UIntPtr.Zero); keybd_event(0x10,0,2,UIntPtr.Zero); }
    public static void Trim() { SetProcessWorkingSetSize(GetCurrentProcess(), (IntPtr)(-1), (IntPtr)(-1)); }
    public static void HideConsole() { ShowWindow(GetConsoleWindow(), 0); }
}
"@

# Hide the console even if launched without -WindowStyle Hidden.
[void][PL]::HideConsole()

# Single instance: a second launch just exits.
$created = $false
$mutex = New-Object System.Threading.Mutex($true, 'PhantomLiteSingleInstance', [ref]$created)
if (-not $created) { return }

$stateFile = Join-Path $PSScriptRoot 'phantom-lite.state'
$script:active = $true
if (Test-Path $stateFile) {
    try { if ((Get-Content $stateFile -Raw).Trim() -eq 'off') { $script:active = $false } } catch { }
}

function New-Dot {
    param([System.Drawing.Color]$Color)
    $bmp = New-Object System.Drawing.Bitmap 16, 16
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)
    $brush = New-Object System.Drawing.SolidBrush $Color
    $g.FillEllipse($brush, 2, 2, 11, 11)
    $brush.Dispose(); $g.Dispose()
    $ico = [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
    $bmp.Dispose()
    return $ico
}
$script:iconOn  = New-Dot ([System.Drawing.Color]::LimeGreen)
$script:iconOff = New-Dot ([System.Drawing.Color]::Gray)

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({ [PL]::Shift() })

# Return unused pages to Windows every 60s so the footprint stays small.
$trimTimer = New-Object System.Windows.Forms.Timer
$trimTimer.Interval = 60000
$trimTimer.Add_Tick({ [PL]::Trim() })
$trimTimer.Start()

$notify = New-Object System.Windows.Forms.NotifyIcon
$menu = New-Object System.Windows.Forms.ContextMenuStrip
$itemToggle = New-Object System.Windows.Forms.ToolStripMenuItem 'Activity enabled'
$itemExit   = New-Object System.Windows.Forms.ToolStripMenuItem 'Exit'
[void]$menu.Items.Add($itemToggle)
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
[void]$menu.Items.Add($itemExit)
$notify.ContextMenuStrip = $menu

function Update-Tray {
    param([bool]$Notify)
    $timer.Enabled = $script:active
    $itemToggle.Checked = $script:active
    $notify.Icon = $(if ($script:active) { $script:iconOn } else { $script:iconOff })
    $notify.Text = $(if ($script:active) { 'Phantom Lite: ON' } else { 'Phantom Lite: OFF' })
    if ($Notify) {
        $notify.BalloonTipTitle = 'Phantom Lite'
        $notify.BalloonTipText = $(if ($script:active) { 'Activity ON' } else { 'Activity OFF' })
        $notify.ShowBalloonTip(800)
    }
}

function Set-Active {
    param([bool]$Value)
    $script:active = $Value
    try { Set-Content -Path $stateFile -Value $(if ($Value) { 'on' } else { 'off' }) -Encoding ASCII } catch { }
    Update-Tray $true
}

$itemToggle.Add_Click({ Set-Active (-not $script:active) })
$itemExit.Add_Click({ $notify.Visible = $false; [System.Windows.Forms.Application]::Exit() })
$notify.Add_MouseClick({
    param($s, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) { Set-Active (-not $script:active) }
})

# Set the Icon BEFORE making the NotifyIcon visible: a NotifyIcon shown before
# its Icon is assigned often never appears in the tray.
Update-Tray $false
$notify.Visible = $true

# A one-time startup balloon so the icon is easy to find: Windows 11 drops new
# tray icons into the hidden-icons overflow (the ^ arrow) by default.
$notify.BalloonTipTitle = 'Phantom Lite'
$notify.BalloonTipText = 'Running. Find the dot under the ^ (hidden icons) arrow by the clock; drag it onto the taskbar to keep it visible.'
$notify.ShowBalloonTip(6000)

[PL]::Trim()

[System.Windows.Forms.Application]::Run()

$notify.Dispose()
$mutex.ReleaseMutex()
