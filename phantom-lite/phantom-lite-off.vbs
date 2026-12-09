' Phantom Lite OFF: stops the worker and confirms.
Dim fso, shell, dir
Set fso = CreateObject("Scripting.FileSystemObject")
Set shell = CreateObject("WScript.Shell")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
shell.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & dir & "\phantom-lite-stop.ps1""", 0, True
shell.Popup "Phantom Lite: OFF" & vbCrLf & "Activity simulation stopped.", 2, "Phantom Lite", 48
