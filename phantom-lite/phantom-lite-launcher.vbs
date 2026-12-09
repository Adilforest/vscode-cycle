' Launches Phantom Lite hidden, with no console flash, via powershell.exe
' (which Smart App Control trusts). Derives its own folder so the path with
' non-Latin characters never has to be hard-coded.
Dim fso, shell, dir
Set fso = CreateObject("Scripting.FileSystemObject")
Set shell = CreateObject("WScript.Shell")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
shell.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & dir & "\phantom-lite.ps1""", 0, False
