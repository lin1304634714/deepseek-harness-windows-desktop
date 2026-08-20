[CmdletBinding()]
param(
  [switch]$NoOpen,
  [switch]$NoErrorDialog
)

$ErrorActionPreference = 'Stop'
$installRoot = $PSScriptRoot
$settingsPath = Join-Path $installRoot 'settings.json'
$logRoot = Join-Path $installRoot 'logs'
$pidPath = Join-Path $logRoot 'server.pid'

function Show-LauncherError {
  param([string]$Message)

  Add-Type -AssemblyName PresentationFramework -ErrorAction SilentlyContinue
  [System.Windows.MessageBox]::Show(
    $Message,
    'DeepSeek Harness 启动失败',
    [System.Windows.MessageBoxButton]::OK,
    [System.Windows.MessageBoxImage]::Error
  ) | Out-Null
}

function Test-TcpPort {
  param(
    [string]$HostName,
    [int]$Port
  )

  $client = New-Object System.Net.Sockets.TcpClient
  try {
    $result = $client.BeginConnect($HostName, $Port, $null, $null)
    if (-not $result.AsyncWaitHandle.WaitOne(350, $false)) {
      return $false
    }
    $client.EndConnect($result)
    return $true
  }
  catch {
    return $false
  }
  finally {
    $client.Close()
  }
}

function Test-HarnessPage {
  param([string]$Url)

  try {
    $response = Invoke-WebRequest -UseBasicParsing -Uri $Url -TimeoutSec 3
    return $response.StatusCode -eq 200 -and (
      $response.Content -match 'DeepSeek Harness' -or
      $response.Content -match '__DSH_BOOT__'
    )
  }
  catch {
    return $false
  }
}

function Find-AppBrowser {
  $candidates = @(
    (Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe'),
    (Join-Path $env:ProgramFiles 'Microsoft\Edge\Application\msedge.exe'),
    (Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\Application\msedge.exe'),
    (Join-Path $env:LOCALAPPDATA 'Google\Chrome\Application\chrome.exe'),
    (Join-Path $env:ProgramFiles 'Google\Chrome\Application\chrome.exe')
  )

  foreach ($candidate in $candidates) {
    if ($candidate -and (Test-Path -LiteralPath $candidate)) {
      return $candidate
    }
  }
  return $null
}

try {
  if (-not (Test-Path -LiteralPath $settingsPath)) {
    throw "缺少配置文件：$settingsPath"
  }

  $settings = Get-Content -Raw -Encoding UTF8 $settingsPath | ConvertFrom-Json
  $port = [int]$settings.port
  if ($port -lt 1 -or $port -gt 65535) {
    throw "settings.json 中的 port 必须在 1 到 65535 之间。"
  }

  $workspaceSetting = [string]$settings.workspace
  if ([string]::IsNullOrWhiteSpace($workspaceSetting)) {
    throw "settings.json 中的 workspace 不能为空。"
  }
  if ([System.IO.Path]::IsPathRooted($workspaceSetting)) {
    $workspaceRoot = [System.IO.Path]::GetFullPath($workspaceSetting)
  }
  else {
    $workspaceRoot = [System.IO.Path]::GetFullPath((Join-Path $installRoot $workspaceSetting))
  }
  if (-not (Test-Path -LiteralPath $workspaceRoot -PathType Container)) {
    throw "工作区目录不存在：$workspaceRoot"
  }

  $url = "http://127.0.0.1:$port"
  $portInUse = Test-TcpPort -HostName '127.0.0.1' -Port $port
  if ($portInUse -and -not (Test-HarnessPage -Url $url)) {
    throw "端口 $port 已被其他程序占用。请关闭占用程序，或修改 settings.json 中的 port。"
  }

  if (-not $portInUse) {
    $nodeCommand = Get-Command node.exe -ErrorAction SilentlyContinue
    if (-not $nodeCommand) {
      throw '未找到 Node.js。请先安装 Node.js 22.19 或 24 以上版本，然后运行 Install-DeepSeek-Harness.ps1。'
    }

    $dshBin = Join-Path $installRoot 'node_modules\@deepseek-ai\dsh\lib\bin.js'
    if (-not (Test-Path -LiteralPath $dshBin)) {
      throw 'DeepSeek Harness 尚未安装。请先运行 Install-DeepSeek-Harness.ps1。'
    }

    New-Item -ItemType Directory -Force -Path $logRoot | Out-Null
    $stdoutPath = Join-Path $logRoot 'server.out.log'
    $stderrPath = Join-Path $logRoot 'server.err.log'
    $quotedBin = '"' + $dshBin + '"'
    $arguments = @($quotedBin, 'web', '--no-open', '--port', [string]$port)
    $startParameters = @{
      FilePath = $nodeCommand.Source
      ArgumentList = $arguments
      WorkingDirectory = $workspaceRoot
      WindowStyle = 'Hidden'
      RedirectStandardOutput = $stdoutPath
      RedirectStandardError = $stderrPath
      PassThru = $true
    }
    $serverProcess = Start-Process @startParameters
    Set-Content -LiteralPath $pidPath -Value $serverProcess.Id -Encoding ASCII

    $deadline = (Get-Date).AddSeconds(60)
    while ((Get-Date) -lt $deadline) {
      if ($serverProcess.HasExited) {
        $details = if (Test-Path -LiteralPath $stderrPath) {
          (Get-Content -Tail 20 -Encoding UTF8 $stderrPath) -join [Environment]::NewLine
        }
        else {
          '没有生成错误日志。'
        }
        throw "服务进程提前退出。`n`n$details"
      }
      if (Test-HarnessPage -Url $url) {
        break
      }
      Start-Sleep -Milliseconds 500
    }

    if (-not (Test-HarnessPage -Url $url)) {
      throw "服务在 60 秒内没有就绪。请查看日志目录：$logRoot"
    }
  }

  if (-not $NoOpen) {
    $openMode = [string]$settings.openMode
    $browser = Find-AppBrowser
    if ($openMode -eq 'app' -and $browser) {
      Start-Process -FilePath $browser -ArgumentList @("--app=$url", '--start-maximized') | Out-Null
    }
    else {
      Start-Process $url | Out-Null
    }
  }
}
catch {
  if ($NoErrorDialog) {
    Write-Error $_.Exception.Message
  }
  else {
    Show-LauncherError -Message $_.Exception.Message
  }
  exit 1
}
