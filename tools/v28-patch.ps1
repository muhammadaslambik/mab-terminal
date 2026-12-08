$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$js   = Join-Path $root 'tools\v8.js'
$html = Join-Path $root 'public\index.html'
$enc  = New-Object System.Text.UTF8Encoding($false)
$J = [IO.File]::ReadAllText($js, $enc)
$H = [IO.File]::ReadAllText($html, $enc)

if ($J.Contains('/*v28*/')) { Write-Host 'SKIP: v28 sudah terpasang'; exit 0 }
if (-not $J.Contains('/*v27*/')) { throw 'v27 belum terpasang di tools\v8.js' }

$anchor = @'
function crbParts(){if(crbT)return crbT;
'@
$ins = @'
function crbParts(){/*v28*/try{if(typeof DSC==='function'&&typeof CRT==='function'){const a=String(DSC()||'').trim(),b=String(CRT()||'').trim();if(a&&b)return [a,b]}}catch(e){}return [S('Disclaimer: Situs ini hanya eksperimen belaka, terkait analisa pakar tidak benar-benar bersumber dari pakar tersebut. Nama pakar yang disebutkan hanyalah simulasi belaka.','Disclaimer: This site is purely an experiment. The expert analyses are not actually sourced from the experts named. The expert names mentioned are purely simulated.'),S('Dibuat oleh Muhammad Aslambik, S.Hum.','Created by Muhammad Aslambik, S.Hum.')]}
function crbParts0(){if(crbT)return crbT;
'@

function Count($t, $a) { ([regex]::Matches($t, [regex]::Escape($a))).Count }

$open = '<script id="v8-js">'
$i = $H.IndexOf($open)
if ($i -lt 0) { throw 'Blok <script id="v8-js"> tidak ditemukan' }
$s = $i + $open.Length
$e = $H.IndexOf('</script>', $s)
$old = $H.Substring($s, $e - $s)
$n1 = ($old -replace "`r`n", "`n").Trim()
$n2 = ($J -replace "`r`n", "`n").Trim()
if ($n1 -ne $n2) { throw 'Blok v8-js di index.html berbeda dengan tools\v8.js. Batal.' }

if ((Count $J $anchor) -ne 1) { throw ('Anchor di v8.js cocok ' + (Count $J $anchor) + ' kali, harus 1') }
if ((Count $old $anchor) -ne 1) { throw 'Anchor di index.html tidak cocok tepat 1 kali' }

Copy-Item $js   (Join-Path $env:TEMP 'v8.js.v28.bak') -Force
Copy-Item $html (Join-Path $env:TEMP 'index.html.v28.bak') -Force

$J2 = $J.Replace($anchor, $ins)
$H2 = $H.Substring(0, $s) + $old.Replace($anchor, $ins) + $H.Substring($e)
[IO.File]::WriteAllText($js, $J2, $enc)
[IO.File]::WriteAllText($html, $H2, $enc)

& node --check $js
if ($LASTEXITCODE -ne 0) {
  Copy-Item (Join-Path $env:TEMP 'v8.js.v28.bak') $js -Force
  Copy-Item (Join-Path $env:TEMP 'index.html.v28.bak') $html -Force
  throw 'node --check gagal, berkas dipulihkan'
}
Write-Host 'OK: v28 terpasang (disclaimer + kredit di menu hamburger)'
