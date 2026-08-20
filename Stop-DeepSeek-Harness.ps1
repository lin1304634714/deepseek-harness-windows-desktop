[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$installRoot = $PSScriptRoot
$pidPath = Join-Path $installRoot 'logs\server.pid'

if (-not (Test-Path -LiteralPath $pidPath)) {
  Write-Host '没有找到由桌面启动器记录的 DeepSeek Harness 服务。'
  exit 0
}

$serverPid = [int](Get-Content -Raw -LiteralPath $pidPath)
$process = Get-CimInstance Win32_Process -Filter "ProcessId = $serverPid" -ErrorAction SilentlyContinue
if (-not $process) {
  Remove-Item -LiteralPath $pidPath -Force
  Write-Host '服务已经停止，已清理旧的 PID 记录。'
  exit 0
}

$expectedBin = Join-Path $installRoot 'node_modules\@deepseek-ai\dsh\lib\bin.js'
$normalizedExpected = $expectedBin.ToLowerInvariant()
$normalizedCommand = ([string]$process.CommandLine).ToLowerInvariant()
if (-not $normalizedCommand.Contains($normalizedExpected)) {
  throw "PID $serverPid 当前属于另一个进程，已拒绝停止。"
}

Stop-Process -Id $serverPid -Force
Remove-Item -LiteralPath $pidPath -Force
Write-Host 'DeepSeek Harness 服务已停止。'
