# Tro ly giong noi CAPPL - lien ket dien thoai
# Nhan lenh tu dien thoai qua kenh ntfy.sh (ma hoa AES-256 + ky HMAC-SHA256),
# chuyen cho may chu cuc bo thuc hien, roi gui ket qua (ma hoa) ve dien thoai.
$ErrorActionPreference = 'Continue'
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$mtx = New-Object System.Threading.Mutex($false, 'Local\TroLyGiongNoiCAPPL_DT')
if (-not $mtx.WaitOne(0)) { exit }

$utf8 = New-Object System.Text.UTF8Encoding($false)
$nhatKy = Join-Path $dir 'nhatky.txt'
function Ghi([string]$s) { try { Add-Content -Path $nhatKy -Value ((Get-Date -Format 'dd/MM/yyyy HH:mm:ss') + '  [DT] ' + $s) -Encoding UTF8 } catch {} }

function TuB64Url([string]$s) {
  $s = $s.Replace('-', '+').Replace('_', '/')
  switch ($s.Length % 4) { 2 { $s += '==' } 3 { $s += '=' } }
  [Convert]::FromBase64String($s)
}

$bm = Get-Content (Join-Path $dir 'bimat.json') -Raw | ConvertFrom-Json
$khoa = TuB64Url $bm.khoa
$kEnc = $khoa[0..31]; $kMac = $khoa[32..63]
$kenhLenh = $bm.kenh
$kenhTraLoi = $bm.kenh + '-tl'
$tokFile = Join-Path $dir 'token.txt'
while (-not (Test-Path $tokFile)) { Start-Sleep -Seconds 2 }
Start-Sleep -Milliseconds 500
$token = (Get-Content $tokFile -Raw).Trim()

function BangNhau([byte[]]$a, [byte[]]$b) {
  if ($a.Length -ne $b.Length) { return $false }
  $d = 0; for ($i = 0; $i -lt $a.Length; $i++) { $d = $d -bor ($a[$i] -bxor $b[$i]) }; return ($d -eq 0)
}
function GiaiMa([string]$s) {
  $b = [Convert]::FromBase64String($s.Trim())
  if ($b.Length -lt 64) { throw 'goi tin ngan' }
  $iv = $b[0..15]; $ct = $b[16..($b.Length - 33)]; $mac = $b[($b.Length - 32)..($b.Length - 1)]
  $h = New-Object System.Security.Cryptography.HMACSHA256 (,[byte[]]$kMac)
  $tinh = $h.ComputeHash([byte[]]($iv + $ct))
  if (-not (BangNhau $tinh $mac)) { throw 'sai chu ky' }
  $aes = [System.Security.Cryptography.Aes]::Create()
  $aes.Key = [byte[]]$kEnc; $aes.IV = [byte[]]$iv; $aes.Mode = 'CBC'; $aes.Padding = 'PKCS7'
  $pt = $aes.CreateDecryptor().TransformFinalBlock([byte[]]$ct, 0, $ct.Length)
  return $utf8.GetString($pt)
}
function MaHoa([string]$s) {
  $aes = [System.Security.Cryptography.Aes]::Create()
  $aes.Key = [byte[]]$kEnc; $aes.Mode = 'CBC'; $aes.Padding = 'PKCS7'; $aes.GenerateIV()
  $p = $utf8.GetBytes($s)
  $ct = $aes.CreateEncryptor().TransformFinalBlock($p, 0, $p.Length)
  $h = New-Object System.Security.Cryptography.HMACSHA256 (,[byte[]]$kMac)
  $mac = $h.ComputeHash([byte[]]($aes.IV + $ct))
  return [Convert]::ToBase64String([byte[]]($aes.IV + $ct + $mac))
}
function GuiTraLoi($obj) {
  try {
    $body = MaHoa ($obj | ConvertTo-Json -Compress)
    Invoke-RestMethod -Method Post -Uri "https://ntfy.sh/$kenhTraLoi" -Body $body -ContentType 'text/plain' -TimeoutSec 15 | Out-Null
  } catch { Ghi ('Khong gui duoc tra loi: ' + $_.Exception.Message) }
}
function GoiMayChu($a, $v) {
  try {
    $b = $utf8.GetBytes((@{ a = $a; v = $v } | ConvertTo-Json -Compress))
    return Invoke-RestMethod -Method Post -Uri 'http://localhost:8686/lenh' -Headers @{ 'X-Token' = $token } -Body $b -ContentType 'application/json; charset=utf-8' -TimeoutSec 20
  } catch { return @{ ok = $false; loi = 'may chu tro ly chua chay' } }
}

$daXuLy = New-Object System.Collections.Generic.HashSet[string]
$tu = 'since=2m'

while ($true) {
  try {
    $req = [System.Net.HttpWebRequest]::Create("https://ntfy.sh/$kenhLenh/json?$tu")
    $req.Timeout = 30000; $req.ReadWriteTimeout = 120000
    $resp = $req.GetResponse()
    $sr = New-Object IO.StreamReader($resp.GetResponseStream(), $utf8)
    Ghi 'Da ket noi kenh dien thoai.'
    while ($true) {
      $dong = $sr.ReadLine()
      if ($null -eq $dong) { break }
      $tin = $dong | ConvertFrom-Json
      if ($tin.event -ne 'message') { continue }
      $tu = 'since=' + $tin.id
      try {
        $l = (GiaiMa $tin.message) | ConvertFrom-Json
        $lech = [Math]::Abs(([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()) - [int64]$l.t)
        if ($lech -gt 120000) { Ghi 'Bo lenh qua han.'; continue }
        if (-not $daXuLy.Add([string]$l.id)) { continue }
        Ghi ("Lenh tu dien thoai: " + $l.a + '  ' + $l.v)
        $kq = GoiMayChu ([string]$l.a) ([string]$l.v)
        GuiTraLoi @{ id = $l.id; ok = [bool]$kq.ok; kq = [string]$kq.kq; ten = [string]$kq.ten; loi = [string]$kq.loi }
      } catch { Ghi ('Bo goi tin: ' + $_.Exception.Message) }
    }
    $sr.Close(); $resp.Close()
  } catch {
    Ghi ('Mat ket noi kenh: ' + $_.Exception.Message)
    Start-Sleep -Seconds 10
  }
  Start-Sleep -Seconds 2
}
