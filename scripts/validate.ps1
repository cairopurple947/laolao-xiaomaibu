#Requires -Version 5.1
<#
.SYNOPSIS
    Godot 4.7 本地无头体检脚本（Windows）
    读取 .godot_path.local（或 PATH 中的 godot），运行无头编辑器校验项目是否有脚本/资源报错。
#>

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$LocalPathFile = Join-Path $ProjectRoot ".godot_path.local"

function Resolve-GodotExecutable {
    if ($env:GODOT_BIN -and (Test-Path $env:GODOT_BIN)) {
        return $env:GODOT_BIN
    }

    if (Test-Path $LocalPathFile) {
        $lines = Get-Content -Path $LocalPathFile -Encoding UTF8
        foreach ($line in $lines) {
            $trimmed = $line.Trim().Trim('"').Trim("'")
            if ($trimmed -and -not $trimmed.StartsWith("#")) {
                if (Test-Path $trimmed) {
                    return $trimmed
                } else {
                    Write-Host "⚠️  .godot_path.local 中记录的路径不存在：$trimmed" -ForegroundColor Yellow
                }
            }
        }
    }

    foreach ($cmdName in @("godot", "godot4", "godot.exe", "godot4.exe")) {
        $cmd = Get-Command $cmdName -ErrorAction SilentlyContinue
        if ($cmd -and $cmd.Source) {
            return $cmd.Source
        }
    }

    return $null
}

$GodotExe = Resolve-GodotExecutable
if (-not $GodotExe) {
    Write-Host "❌ 找不到 Godot 4.7 可执行文件！" -ForegroundColor Red
    Write-Host "请把本机 Godot 4.7 的完整路径写入项目根目录的 .godot_path.local 文件中，例如：" -ForegroundColor Yellow
    Write-Host "  C:\Users\你的用户名\Desktop\Godot_v4.7.2-stable_win64.exe" -ForegroundColor Cyan
    exit 1
}

$LogFile = Join-Path $env:TEMP ("godot_validate_" + $PID + ".log")
if (Test-Path $LogFile) {
    Remove-Item $LogFile -Force -ErrorAction SilentlyContinue
}

Write-Host "🔍 正在使用 Godot 进行本地无头体检..." -ForegroundColor Cyan
Write-Host "   引擎路径：$GodotExe" -ForegroundColor DarkGray
Write-Host "   项目目录：$ProjectRoot" -ForegroundColor DarkGray

try {
    # 首次克隆（尚无 .godot/imported 缓存）时先导入字体与图片资源，避免自定义字体预加载误报
    $ImportedDir = Join-Path $ProjectRoot ".godot\imported"
    if (-not (Test-Path $ImportedDir)) {
        Write-Host "   检测到首次运行（尚无 .godot/imported 缓存），正在初始化导入资源..." -ForegroundColor DarkGray
        Start-Process -FilePath $GodotExe `
            -ArgumentList @("--headless", "--import", "--path", $ProjectRoot) `
            -Wait -NoNewWindow | Out-Null
    }

    $proc = Start-Process -FilePath $GodotExe `
        -ArgumentList @("--headless", "--editor", "--quit-after", "1", "--path", $ProjectRoot, "--log-file", $LogFile) `
        -Wait -PassThru -NoNewWindow

    $exitCode = $proc.ExitCode
    $logLines = @()
    if (Test-Path $LogFile) {
        $logLines = Get-Content -Path $LogFile -Encoding UTF8
    }

    $errorLines = @()
    foreach ($line in $logLines) {
        # 过滤 Godot 4.7.2 已知无害退出清理日志
        if ($line -match "Unreferenced static string") {
            continue
        }
        if ($line -match "(^|\s)(SCRIPT ERROR:|Parse Error:|ERROR:|Failed to load|Cannot load)") {
            $errorLines += $line
        }
    }

    if ($exitCode -ne 0 -or $errorLines.Count -gt 0) {
        Write-Host ""
        Write-Host "❌ 本地无头体检未通过！（退出码：$exitCode，报错数：$($errorLines.Count)）" -ForegroundColor Red
        Write-Host "---- 错误详情 ----" -ForegroundColor Yellow
        if ($errorLines.Count -gt 0) {
            foreach ($err in $errorLines) {
                Write-Host "  $err" -ForegroundColor Red
            }
        } else {
            foreach ($l in $logLines) {
                Write-Host "  $l"
            }
        }
        Write-Host "------------------" -ForegroundColor Yellow
        Write-Host "请先修复以上报错并重新运行体检，确认 0 报错后再提交推送。" -ForegroundColor Yellow
        exit 1
    }

    Write-Host "✅ 本地无头体检通过：0 报错！（退出码：0）" -ForegroundColor Green
    exit 0
}
finally {
    if (Test-Path $LogFile) {
        Remove-Item $LogFile -Force -ErrorAction SilentlyContinue
    }
}
