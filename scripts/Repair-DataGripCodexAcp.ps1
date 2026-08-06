[CmdletBinding()]
param(
    [Parameter()]
    [string]$AcpRoot,

    [Parameter()]
    [ValidatePattern('^\d+\.\d+\.\d+([-.][0-9A-Za-z.-]+)?$')]
    [string]$AgentVersion = '1.1.9',

    [Parameter()]
    [switch]$ForceCloseDataGrip
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Write-Section {
    param([Parameter(Mandatory)][string]$Title)
    Write-Host "`n=== $Title ===" -ForegroundColor Cyan
}

function Resolve-AcpRoot {
    param([string]$RequestedRoot)

    if ($RequestedRoot) {
        $resolved = [System.IO.Path]::GetFullPath($RequestedRoot)
        if (-not (Test-Path -LiteralPath $resolved -PathType Container)) {
            throw "The supplied ACP root does not exist: $resolved"
        }
        return $resolved
    }

    $jetBrainsRoot = Join-Path $env:LOCALAPPDATA 'JetBrains'
    if (-not (Test-Path -LiteralPath $jetBrainsRoot -PathType Container)) {
        throw "JetBrains system directory was not found: $jetBrainsRoot"
    }

    $candidates = Get-ChildItem -LiteralPath $jetBrainsRoot -Directory -ErrorAction Stop |
        Where-Object { $_.Name -like 'DataGrip*' } |
        ForEach-Object {
            $candidate = Join-Path $_.FullName 'acp-agents'
            if (Test-Path -LiteralPath $candidate -PathType Container) {
                Get-Item -LiteralPath $candidate
            }
        } |
        Sort-Object LastWriteTime -Descending

    if (-not $candidates) {
        throw 'No DataGrip acp-agents directory was found. Trigger the integrated Codex installation once, close DataGrip, and retry. You can also pass -AcpRoot explicitly.'
    }

    if (@($candidates).Count -gt 1) {
        Write-Warning "Multiple DataGrip ACP roots were found. Using the most recently modified path: $($candidates[0].FullName)"
    }

    return $candidates[0].FullName
}

function Get-ManagedRuntime {
    param([Parameter(Mandatory)][string]$ResolvedAcpRoot)

    $nodeRoot = Join-Path $ResolvedAcpRoot '.runtimes\node'
    if (-not (Test-Path -LiteralPath $nodeRoot -PathType Container)) {
        throw "Managed Node runtime directory was not found: $nodeRoot"
    }

    $runtimeCandidates = Get-ChildItem -LiteralPath $nodeRoot -Directory -ErrorAction Stop |
        Where-Object {
            Test-Path -LiteralPath (Join-Path $_.FullName 'npm.cmd') -PathType Leaf
        } |
        Sort-Object {
            try { [version]$_.Name } catch { [version]'0.0.0' }
        } -Descending

    if (-not $runtimeCandidates) {
        throw "No valid managed npm.cmd was found under: $nodeRoot"
    }

    return $runtimeCandidates[0].FullName
}

function Get-AcpProcesses {
    param([Parameter(Mandatory)][string]$ResolvedAcpRoot)

    return Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object {
            ($_.ExecutablePath -and $_.ExecutablePath.StartsWith($ResolvedAcpRoot, [System.StringComparison]::OrdinalIgnoreCase)) -or
            ($_.CommandLine -and $_.CommandLine -like "*$ResolvedAcpRoot*")
        }
}

function Stop-StaleAcpProcesses {
    param([Parameter(Mandatory)][string]$ResolvedAcpRoot)

    $processes = @(Get-AcpProcesses -ResolvedAcpRoot $ResolvedAcpRoot)
    if (-not $processes) {
        Write-Host 'No stale ACP process was found.'
        return
    }

    foreach ($process in $processes) {
        if ($process.ProcessId -eq $PID) { continue }
        Write-Host "Stopping $($process.Name), PID=$($process.ProcessId)"
        Stop-Process -Id $process.ProcessId -Force -ErrorAction SilentlyContinue
    }

    Start-Sleep -Seconds 3
}

function Invoke-ManagedNpm {
    param(
        [Parameter(Mandatory)][string]$NpmPath,
        [Parameter(Mandatory)][string[]]$Arguments
    )

    & $NpmPath @Arguments
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) {
        throw "npm failed with exit code $exitCode."
    }
}

if ($env:OS -ne 'Windows_NT') {
    throw 'This repair is intended for Windows only.'
}

Write-Section 'Resolving DataGrip ACP environment'
$resolvedAcpRoot = Resolve-AcpRoot -RequestedRoot $AcpRoot
$runtime = Get-ManagedRuntime -ResolvedAcpRoot $resolvedAcpRoot
$npm = Join-Path $runtime 'npm.cmd'
$cache = Join-Path $runtime 'npm-cache'

Write-Host "ACP root: $resolvedAcpRoot"
Write-Host "Managed runtime: $runtime"
Write-Host "Agent version: $AgentVersion"

Write-Section 'Checking DataGrip process state'
$dataGripProcesses = @(Get-Process -Name 'datagrip64' -ErrorAction SilentlyContinue)
if ($dataGripProcesses) {
    if (-not $ForceCloseDataGrip) {
        throw 'DataGrip is running. Close it completely, or rerun with -ForceCloseDataGrip.'
    }

    foreach ($process in $dataGripProcesses) {
        Write-Host "Stopping DataGrip PID=$($process.Id)"
        Stop-Process -Id $process.Id -Force
    }
    Start-Sleep -Seconds 3
}

Stop-StaleAcpProcesses -ResolvedAcpRoot $resolvedAcpRoot

Write-Section 'Checking managed npm'
& $npm --version
if ($LASTEXITCODE -ne 0) {
    throw 'DataGrip managed npm could not run.'
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$codexRoot = Join-Path $resolvedAcpRoot 'codex-acp'
$final = Join-Path $codexRoot $AgentVersion
$incomplete = Join-Path $codexRoot "$AgentVersion.incomplete"
$manual = Join-Path $codexRoot "$AgentVersion.manual-$stamp"

if (-not (Test-Path -LiteralPath $codexRoot -PathType Container)) {
    New-Item -ItemType Directory -Path $codexRoot -Force | Out-Null
}

Write-Section 'Preserving stale staging directory'
if (Test-Path -LiteralPath $incomplete -PathType Container) {
    $staleBackup = "$incomplete.stale-$stamp"
    Move-Item -LiteralPath $incomplete -Destination $staleBackup
    Write-Host "Moved stale staging directory to: $staleBackup"
}
else {
    Write-Host 'No incomplete staging directory exists.'
}

Write-Section 'Preparing isolated installation directory'
New-Item -ItemType Directory -Path $manual -Force | Out-Null
@'
{
  "name": "datagrip-native-codex-acp-repair",
  "version": "1.0.0",
  "private": true
}
'@ | Set-Content -LiteralPath (Join-Path $manual 'package.json') -Encoding UTF8

$env:npm_config_cache = $cache
$env:npm_config_fetch_retries = '5'
$env:npm_config_fetch_retry_mintimeout = '20000'
$env:npm_config_fetch_retry_maxtimeout = '120000'
$env:npm_config_fetch_timeout = '600000'
$env:npm_config_optional = 'true'
$env:npm_config_omit = ''

Write-Host "Installation directory: $manual"
Write-Host "npm cache: $cache"

Write-Section 'Installing Codex ACP adapter'
Invoke-ManagedNpm -NpmPath $npm -Arguments @(
        'install',
        "--prefix=$manual",
        "@agentclientprotocol/codex-acp@$AgentVersion",
        '--include=optional',
        '--no-audit',
        '--no-fund',
        '--loglevel=notice'
    )

$launcher = Join-Path $manual 'node_modules\.bin\codex-acp.cmd'
if (-not (Test-Path -LiteralPath $launcher -PathType Leaf)) {
    throw "codex-acp.cmd was not created: $launcher"
}

& $launcher --version
if ($LASTEXITCODE -ne 0) {
    throw 'The codex-acp launcher exists but failed its version check.'
}

$codexPackageJson = Join-Path $manual 'node_modules\@openai\codex\package.json'
if (-not (Test-Path -LiteralPath $codexPackageJson -PathType Leaf)) {
    throw "The bundled @openai/codex package was not found: $codexPackageJson"
}

$codexPackage = Get-Content -LiteralPath $codexPackageJson -Raw | ConvertFrom-Json
$codexCliVersion = [string]$codexPackage.version
if (-not $codexCliVersion) {
    throw 'Could not determine the bundled @openai/codex version.'
}

Write-Host "Bundled Codex CLI package version: $codexCliVersion"

function Find-NativeCodexExe {
    param([Parameter(Mandatory)][string]$SearchRoot)

    return Get-ChildItem -LiteralPath $SearchRoot -Filter 'codex.exe' -File -Recurse -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match 'win32-x64|x86_64-pc-windows' } |
        Select-Object -First 1
}

$nodeModules = Join-Path $manual 'node_modules'
$codexExe = Find-NativeCodexExe -SearchRoot $nodeModules

if (-not $codexExe) {
    Write-Section 'Installing missing Windows x64 Codex binary'
    $windowsAlias = "@openai/codex-win32-x64@npm:@openai/codex@${codexCliVersion}-win32-x64"
    Invoke-ManagedNpm -NpmPath $npm -Arguments @(
            'install',
            "--prefix=$manual",
            $windowsAlias,
            '--include=optional',
            '--no-audit',
            '--no-fund',
            '--loglevel=notice'
        )

    $codexExe = Find-NativeCodexExe -SearchRoot $nodeModules
}

if (-not $codexExe) {
    throw 'Native Windows codex.exe was not installed. Check antivirus quarantine and the npm debug log.'
}

Write-Section 'Testing native Codex executable'
Write-Host "Native executable: $($codexExe.FullName)"
& $codexExe.FullName --version
$nativeExitCode = $LASTEXITCODE
Write-Host "Native exit code: $nativeExitCode"
if ($nativeExitCode -ne 0) {
    throw "codex.exe exists but cannot run. Exit code: $nativeExitCode"
}

Write-Section 'Promoting verified installation'
if (Test-Path -LiteralPath $final -PathType Container) {
    $finalBackup = "$final.backup-$stamp"
    Move-Item -LiteralPath $final -Destination $finalBackup
    Write-Host "Existing installation backed up to: $finalBackup"
}

Move-Item -LiteralPath $manual -Destination $final

$finalLauncher = Join-Path $final 'node_modules\.bin\codex-acp.cmd'
$finalNodeModules = Join-Path $final 'node_modules'
$finalCodexExe = Find-NativeCodexExe -SearchRoot $finalNodeModules

if (-not (Test-Path -LiteralPath $finalLauncher -PathType Leaf)) {
    throw 'Final ACP launcher is missing after promotion.'
}
if (-not $finalCodexExe) {
    throw 'Final native Codex executable is missing after promotion.'
}

Write-Section 'DATAGRIP NATIVE CODEX READY'
Write-Host "ACP launcher: $finalLauncher" -ForegroundColor Green
Write-Host "Native Codex: $($finalCodexExe.FullName)" -ForegroundColor Green
Write-Host 'Reopen DataGrip, create a new AI Chat, select the integrated Codex agent, and complete authentication.' -ForegroundColor Green
