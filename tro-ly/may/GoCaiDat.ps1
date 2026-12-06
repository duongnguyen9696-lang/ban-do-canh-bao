# Gỡ Trợ lý giọng nói CAPPL
Remove-Item (Join-Path ([Environment]::GetFolderPath('Startup')) 'Trợ lý giọng nói CAPPL.lnk') -ErrorAction SilentlyContinue
Remove-Item (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Trợ lý giọng nói.lnk') -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'MayChu\.ps1|LienKetDienThoai\.ps1' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Write-Host 'Đã gỡ Trợ lý giọng nói CAPPL.'
