# Chạy bot cân bằng trên cả 3 bản đồ, dùng thư mục save riêng (DemNguyenBot) nên không đụng save thật.
# Cách dùng (PowerShell, ở thư mục dự án):  .\tools\balance_bot.ps1 -Godot "đường\dẫn\Godot_console.exe" -Runs 3
param([string]$Godot = "godot", [int]$Runs = 2, [int]$Difficulty = 1)
$override = Join-Path $PSScriptRoot "..\override.cfg"
"[application]`nconfig/use_custom_user_dir=true`nconfig/custom_user_dir_name=`"DemNguyenBot`"" | Set-Content -Encoding utf8 $override
try {
    foreach ($map in @("lang", "tha_ma", "dam_lay")) {
        for ($i = 1; $i -le $Runs; $i++) {
            $bot = Join-Path $env:APPDATA "DemNguyenBot"
            if (Test-Path $bot) { Remove-Item -Recurse -Force $bot }
            & $Godot --headless --fixed-fps 60 --path (Join-Path $PSScriptRoot "..") --script res://tools/balance_bot.gd -- $map $i $Difficulty 2>$null | Select-String "BOT_RESULT"
        }
    }
} finally { Remove-Item $override -ErrorAction SilentlyContinue }
