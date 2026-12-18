# Đóng gói bản chạy Windows vào thư mục build/ rồi nén zip.
# Chưa cài export template nên dùng chính file Godot làm "máy chạy": Godot tự mở DemNguyen.pck nằm cạnh DemNguyen.exe.
# Cách dùng (PowerShell, ở thư mục dự án):  .\tools\build_exe.ps1 -GodotDir "D:\New folder\Godot_v4.8-stable_win64.exe"
param([string]$GodotDir = "D:\New folder\Godot_v4.8-stable_win64.exe", [string]$Version = "0.9.0")
$root = Join-Path $PSScriptRoot ".."
$build = Join-Path $root "build"
New-Item -ItemType Directory -Force $build | Out-Null
& (Join-Path $GodotDir "Godot_v4.8-stable_win64_console.exe") --headless --path $root --export-pack "Windows Desktop" (Join-Path $build "DemNguyen.pck")
Copy-Item (Join-Path $GodotDir "Godot_v4.8-stable_win64.exe") (Join-Path $build "DemNguyen.exe") -Force
$zip = Join-Path $root "exports\DemNguyen-v$Version-demo-windows.zip"
New-Item -ItemType Directory -Force (Split-Path $zip) | Out-Null
Compress-Archive -Path (Join-Path $build "DemNguyen.exe"), (Join-Path $build "DemNguyen.pck") -DestinationPath $zip -Force
"Xong: $zip"
