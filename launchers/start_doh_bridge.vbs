Set fso = CreateObject("Scripting.FileSystemObject")
scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)
baseDir = fso.GetParentFolderName(scriptDir)
Set WshShell = CreateObject("WScript.Shell")

cmdLauncher = fso.BuildPath(scriptDir, "start_doh_bridge.cmd")
If Not fso.FileExists(cmdLauncher) Then
    cmdLauncher = fso.BuildPath(fso.BuildPath(baseDir, "launchers"), "start_doh_bridge.cmd")
End If
If Not fso.FileExists(cmdLauncher) Then
    cmdLauncher = "C:\AdGuardHome\start_doh_bridge.cmd"
End If

If fso.FileExists(cmdLauncher) Then
    WshShell.Run "cmd.exe /c """"" & cmdLauncher & """""", 0, False
    WScript.Quit 0
End If

target = fso.BuildPath(scriptDir, "doh-tor-bridge.js")
If Not fso.FileExists(target) Then
    target = fso.BuildPath(fso.BuildPath(baseDir, "scripts"), "doh-tor-bridge.js")
End If
If Not fso.FileExists(target) Then
    target = "C:\AdGuardHome\doh-tor-bridge.js"
End If

nodeExe = fso.BuildPath(fso.BuildPath(scriptDir, "node"), "node.exe")
If Not fso.FileExists(nodeExe) Then
    nodeExe = fso.BuildPath(fso.BuildPath(baseDir, "node"), "node.exe")
End If
If Not fso.FileExists(nodeExe) Then
    nodeExe = "C:\AdGuardHome\node\node.exe"
End If
If Not fso.FileExists(nodeExe) Then
    nodeExe = fso.BuildPath(WshShell.ExpandEnvironmentStrings("%ProgramFiles%"), "nodejs\node.exe")
End If
If Not fso.FileExists(nodeExe) Then
    nodeExe = fso.BuildPath(WshShell.ExpandEnvironmentStrings("%ProgramFiles(x86)%"), "nodejs\node.exe")
End If
If Not fso.FileExists(nodeExe) Then
    WScript.Quit 2
End If

WshShell.Run """" & nodeExe & """ """ & target & """", 0, False
