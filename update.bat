@echo off
chcp 65001 >nul
cd /d "%~dp0"

echo Dang dong bo cau hinh tu .env vao env-config.js...

where node >nul 2>nul
if %errorlevel%==0 (
  node scripts\generate-env.mjs
  if errorlevel 1 (
    echo [LOI] Khong the tao env-config.js tu .env.
    if "%1" neq "--no-pause" pause
    exit /b 1
  )
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$allowed = @('SUPABASE_URL','SUPABASE_PUBLISHABLE_KEY','SUPABASE_ANON_KEY');" ^
    "$q = [string][char]34; $sq = [string][char]39; $nl = [Environment]::NewLine;" ^
    "$cfg = [ordered]@{};" ^
    "if (Test-Path '.\.env') {" ^
    "  foreach ($raw in Get-Content -Path '.\.env' -Encoding UTF8) {" ^
    "    $line = $raw.Trim();" ^
    "    if (-not $line -or $line.StartsWith('#')) { continue };" ^
    "    $idx = $line.IndexOf('=');" ^
    "    if ($idx -le 0) { continue };" ^
    "    $k = $line.Substring(0, $idx).Trim();" ^
    "    $v = $line.Substring($idx + 1).Trim();" ^
    "    if (($v.StartsWith($q) -and $v.EndsWith($q)) -or ($v.StartsWith($sq) -and $v.EndsWith($sq))) { $v = $v.Substring(1, $v.Length - 2) };" ^
    "    if ($allowed -contains $k -and $v) {" ^
    "      if ($v.StartsWith('sb_secret_')) { throw 'Khong duoc xuat khoa bi mat sb_secret_* ra client!' };" ^
    "      $cfg[$k] = $v" ^
    "    }" ^
    "  }" ^
    "};" ^
    "$utf8 = New-Object System.Text.UTF8Encoding $false;" ^
    "$json = if ($cfg.Count -gt 0) { $cfg | ConvertTo-Json -Depth 2 } else { '{}' };" ^
    "$content = '// Auto-generated from .env - DO NOT COMMIT (listed in .gitignore)' + $nl + 'window.__ENV__ = Object.freeze(' + $json + ');' + $nl;" ^
    "[System.IO.File]::WriteAllText((Join-Path (Get-Location) 'env-config.js'), $content, $utf8);"
)

echo Dang quet thu muc 3d/ va Video/...

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$findThumb = { param($base, $dir) foreach ($ext in @('.png','.jpg','.jpeg','.webp')) { $p1 = Join-Path $dir ($base + $ext); if (Test-Path $p1) { return ($dir.TrimStart('.\') -replace '\\','/') + '/' + $base + $ext }; $p2 = Join-Path '.' ($base + $ext); if (Test-Path $p2) { return $base + $ext } }; return $null };" ^
  "$m = @(Get-ChildItem -Path '.\3d' -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -match '^\.(glb|gltf|ply)$' } | Sort-Object Name | ForEach-Object { @{ name = $_.BaseName; path = '3d/' + $_.Name; format = $_.Extension.TrimStart('.').ToLower(); size = $_.Length; thumb = (& $findThumb $_.BaseName '.\3d') } });" ^
  "$v = @(Get-ChildItem -Path '.\Video' -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -match '^\.(mp4|webm|mov)$' } | Sort-Object Name | ForEach-Object { @{ name = $_.BaseName; path = 'Video/' + $_.Name; format = $_.Extension.TrimStart('.').ToLower(); size = $_.Length; thumb = (& $findThumb $_.BaseName '.\Video') } });" ^
  "$data = [ordered]@{ models = $m; videos = $v };" ^
  "$json = $data | ConvertTo-Json -Depth 4;" ^
  "$utf8 = New-Object System.Text.UTF8Encoding $false;" ^
  "[System.IO.File]::WriteAllText((Join-Path (Get-Location) 'manifest.js'), 'window.ASSET_MANIFEST = ' + $json + ';', $utf8);"

echo Hoan tat! Da cap nhat env-config.js va manifest.js.
if "%1" neq "--no-pause" timeout /t 2 >nul
