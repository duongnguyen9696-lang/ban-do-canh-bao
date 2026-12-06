param($k, $t)
# Cai Tro ly giong noi CAPPL vao D:\TienIch\TroLyGiongNoi
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$d = 'D:\TienIch\TroLyGiongNoi'
New-Item -ItemType Directory -Force -Path $d | Out-Null
$u = 'https://duongnguyen9696-lang.github.io/ban-do-canh-bao/tro-ly/may/'
foreach ($f in 'MayChu.ps1','LienKetDienThoai.ps1','index.html','cauhinh.json','ChayTroLy.vbs','CaiDat.ps1','GoCaiDat.ps1','CAI DAT.bat','GO CAI DAT.bat') {
  Invoke-WebRequest -UseBasicParsing -Uri ($u + [uri]::EscapeDataString($f)) -OutFile (Join-Path $d $f)
}
('{"khoa":"' + $k + '","kenh":"' + $t + '"}') | Set-Content -Path (Join-Path $d 'bimat.json') -Encoding ASCII
& (Join-Path $d 'CaiDat.ps1')
Write-Host 'XONG - Tro ly giong noi da cai va dang chay.'
Start-Sleep -Seconds 5
