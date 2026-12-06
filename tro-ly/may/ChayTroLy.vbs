' Tro ly giong noi CAPPL - khoi chay an (may chu + lien ket dien thoai + cua so nghe tren may)
Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
d = fso.GetParentFolderName(WScript.ScriptFullName)
ps = "powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "
sh.Run ps & """" & d & "\MayChu.ps1""", 0, False
sh.Run ps & """" & d & "\LienKetDienThoai.ps1""", 0, False
WScript.Sleep 4000
If WScript.Arguments.Count = 0 Then
  prof = sh.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\TroLyGiongNoiCAPPL\Edge"
  sh.Run "msedge --user-data-dir=""" & prof & """ --app=http://localhost:8686/ --window-size=380,620 --window-position=20,20 --no-first-run --no-default-browser-check --use-fake-ui-for-media-stream --autoplay-policy=no-user-gesture-required --disable-background-timer-throttling --disable-renderer-backgrounding --disable-backgrounding-occluded-windows", 7, False
End If
