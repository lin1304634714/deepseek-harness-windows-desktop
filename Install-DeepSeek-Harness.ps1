[CmdletBinding()]
param(
  [switch]$NoStart
)

$ErrorActionPreference = 'Stop'
$installRoot = $PSScriptRoot

function Get-NodeVersion {
  $nodeCommand = Get-Command node.exe -ErrorAction SilentlyContinue
  if (-not $nodeCommand) {
    throw '未找到 Node.js。请先从 https://nodejs.org/ 安装 Node.js 22.19 LTS 或 24 以上版本。'
  }
  $rawVersion = (& $nodeCommand.Source --version).Trim().TrimStart('v')
  return [version]$rawVersion
}

$nodeVersion = Get-NodeVersion
$supported = (
  ($nodeVersion.Major -eq 22 -and $nodeVersion -ge [version]'22.19.0') -or
  $nodeVersion.Major -ge 24
)
if (-not $supported) {
  throw "当前 Node.js 版本为 $nodeVersion；DeepSeek Harness 需要 22.19 或 24 以上版本。"
}

$corepackCommand = Get-Command corepack.cmd -ErrorAction SilentlyContinue
if (-not $corepackCommand) {
  throw '未找到 Corepack。请重新安装官方 Node.js，或运行 npm install -g corepack。'
}

Push-Location $installRoot
try {
  if (Test-Path -LiteralPath (Join-Path $installRoot 'pnpm-lock.yaml')) {
    & $corepackCommand.Source pnpm install --frozen-lockfile
  }
  else {
    & $corepackCommand.Source pnpm install
  }
  if ($LASTEXITCODE -ne 0) {
    throw "pnpm 安装失败，退出码：$LASTEXITCODE"
  }
}
finally {
  Pop-Location
}

& (Join-Path $installRoot 'Create-Desktop-Shortcuts.ps1')
if (-not $NoStart) {
  & (Join-Path $installRoot 'Start-DeepSeek-Harness.ps1')
}
