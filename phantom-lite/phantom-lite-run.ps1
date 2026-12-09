# Phantom Lite worker.
# Sends a harmless Shift keystroke once per second so Manic Time never sees an
# idle period. Runs hidden until stopped. No tray icon (unreliable on this
# Windows 11); controlled by the desktop ON / OFF shortcuts.
# Runs under Microsoft-signed powershell.exe, which Smart App Control trusts.

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class PL {
    [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
    [DllImport("kernel32.dll")] public static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] public static extern bool SetProcessWorkingSetSize(IntPtr p, IntPtr min, IntPtr max);
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
    public static void Shift() { keybd_event(0x10,0,0,UIntPtr.Zero); keybd_event(0x10,0,2,UIntPtr.Zero); }
    public static void Trim() { SetProcessWorkingSetSize(GetCurrentProcess(), (IntPtr)(-1), (IntPtr)(-1)); }
    public static void HideConsole() { ShowWindow(GetConsoleWindow(), 0); }
}
"@

[void][PL]::HideConsole()

# Single instance: if the worker is already running, just exit.
$created = $false
$mutex = New-Object System.Threading.Mutex($true, 'PhantomLiteSingleInstance', [ref]$created)
if (-not $created) { return }

[PL]::Trim()
$i = 0
while ($true) {
    [PL]::Shift()
    Start-Sleep -Seconds 1
    $i++
    if ($i % 60 -eq 0) { [PL]::Trim() }   # return unused pages to Windows each minute
}
