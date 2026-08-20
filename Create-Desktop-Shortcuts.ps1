[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$installRoot = $PSScriptRoot
$desktop = [Environment]::GetFolderPath('Desktop')
$shell = New-Object -ComObject WScript.Shell
$powershell = Join-Path $PSHOME 'powershell.exe'
$edgeCandidates = @(
  (Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe'),
  (Join-Path $env:ProgramFiles 'Microsoft\Edge\Application\msedge.exe'),
  (Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\Application\msedge.exe')
)
$iconPath = $powershell
foreach ($candidate in $edgeCandidates) {
  if ($candidate -and (Test-Path -LiteralPath $candidate)) {
    $iconPath = $candidate
    break
  }
}

$startScript = Join-Path $installRoot 'Start-DeepSeek-Harness.ps1'
$startShortcutPath = Join-Path $desktop 'DeepSeek Harness.lnk'
$startShortcut = $shell.CreateShortcut($startShortcutPath)
$startShortcut.TargetPath = $powershell
$startShortcut.Arguments = "-NoLogo -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$startScript`""
$startShortcut.WorkingDirectory = $installRoot
$startShortcut.IconLocation = "$iconPath,0"
$startShortcut.Description = '启动 DeepSeek Harness 桌面应用'
$startShortcut.Save()

$stopScript = Join-Path $installRoot 'Stop-DeepSeek-Harness.ps1'
$stopShortcutPath = Join-Path $desktop '关闭 DeepSeek Harness 服务.lnk'
$stopShortcut = $shell.CreateShortcut($stopShortcutPath)
$stopShortcut.TargetPath = $powershell
$stopShortcut.Arguments = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$stopScript`""
$stopShortcut.WorkingDirectory = $installRoot
$stopShortcut.IconLocation = "$powershell,0"
$stopShortcut.Description = '停止 DeepSeek Harness 后台服务'
$stopShortcut.Save()

Write-Host "已创建桌面快捷方式：$startShortcutPath"
Write-Host "已创建停止快捷方式：$stopShortcutPath"
