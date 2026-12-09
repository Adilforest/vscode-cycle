' Phantom Lite ON: starts the worker hidden (no console flash) and confirms.
Dim fso, shell, dir
Set fso = CreateObject("Scripting.FileSystemObject")
Set shell = CreateObject("WScript.Shell")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
shell.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & dir & "\phantom-lite-run.ps1""", 0, False
shell.Popup "Phantom Lite: ON" & vbCrLf & "Activity is being simulated.", 2, "Phantom Lite", 64
