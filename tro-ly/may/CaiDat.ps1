# Cài đặt Trợ lý giọng nói CAPPL: tự chạy khi mở máy + lối tắt trên Desktop
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$wsh = New-Object -ComObject WScript.Shell
function TaoLoiTat($duong, $thamSo) {
  $s = $wsh.CreateShortcut($duong)
  $s.TargetPath = "$env:WINDIR\System32\wscript.exe"
  $s.Arguments = '"' + (Join-Path $dir 'ChayTroLy.vbs') + '"' + $thamSo
  $s.WorkingDirectory = $dir
  $s.IconLocation = "$env:WINDIR\System32\shell32.dll,138"
  $s.Description = 'Trợ lý giọng nói - Công an phường Phú Lâm'
  $s.Save()
}
$startup = [Environment]::GetFolderPath('Startup')
$desktop = [Environment]::GetFolderPath('Desktop')
TaoLoiTat (Join-Path $startup 'Trợ lý giọng nói CAPPL.lnk') ''
TaoLoiTat (Join-Path $desktop 'Trợ lý giọng nói.lnk') ''
# Mở cổng tường lửa không cần: máy chủ chỉ nghe trên localhost.
Start-Process "$env:WINDIR\System32\wscript.exe" -ArgumentList ('"' + (Join-Path $dir 'ChayTroLy.vbs') + '"')
Write-Host 'Đã cài đặt Trợ lý giọng nói CAPPL.'
