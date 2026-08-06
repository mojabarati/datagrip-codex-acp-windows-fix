[CmdletBinding()]
param(
    [Parameter()]
    [string]$AcpRoot,

    [Parameter()]
    [string]$AgentVersion,

    [Parameter()]
    [switch]$ForceCloseDataGrip
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Resolve-AcpRoot {
    param([string]$RequestedRoot)

    if ($RequestedRoot) {
        $resolved = [System.IO.Path]::GetFullPath($RequestedRoot)
        if (-not (Test-Path -LiteralPath $resolved -PathType Container)) {
            throw "The supplied ACP root does not exist: $resolved"
        }
        return $resolved
    }

    $candidate = Get-ChildItem -LiteralPath (Join-Path $env:LOCALAPPDATA 'JetBrains') -Directory -ErrorAction Stop |
        Where-Object { $_.Name -like 'DataGrip*' } |
        ForEach-Object {
            $path = Join-Path $_.FullName 'acp-agents'
            if (Test-Path -LiteralPath $path -PathType Container) { Get-Item -LiteralPath $path }
        } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1

    if (-not $candidate) { throw 'No DataGrip acp-agents directory was found.' }
    return $candidate.FullName
}

$resolvedAcpRoot = Resolve-AcpRoot -RequestedRoot $AcpRoot
$codexRoot = Join-Path $resolvedAcpRoot 'codex-acp'

if (-not (Test-Path -LiteralPath $codexRoot -PathType Container)) {
    throw "Codex ACP directory does not exist: $codexRoot"
}

$dataGripProcesses = @(Get-Process -Name 'datagrip64' -ErrorAction SilentlyContinue)
if ($dataGripProcesses) {
    if (-not $ForceCloseDataGrip) {
        throw 'DataGrip is running. Close it, or rerun with -ForceCloseDataGrip.'
    }
    $dataGripProcesses | Stop-Process -Force
    Start-Sleep -Seconds 3
}

$acpProcesses = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
    Where-Object {
        ($_.ExecutablePath -and $_.ExecutablePath.StartsWith($resolvedAcpRoot, [System.StringComparison]::OrdinalIgnoreCase)) -or
        ($_.CommandLine -and $_.CommandLine -like "*$resolvedAcpRoot*")
    }
foreach ($process in $acpProcesses) {
    if ($process.ProcessId -ne $PID) {
        Stop-Process -Id $process.ProcessId -Force -ErrorAction SilentlyContinue
    }
}
Start-Sleep -Seconds 2

if (-not $AgentVersion) {
    $versionCandidate = Get-ChildItem -LiteralPath $codexRoot -Directory -ErrorAction Stop |
        Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
        Sort-Object { [version]$_.Name } -Descending |
        Select-Object -First 1

    if (-not $versionCandidate) { throw 'Could not determine the active Codex ACP version.' }
    $AgentVersion = $versionCandidate.Name
}

$final = Join-Path $codexRoot $AgentVersion
$backup = Get-ChildItem -LiteralPath $codexRoot -Directory -ErrorAction Stop |
    Where-Object { $_.Name -like "$AgentVersion.backup-*" } |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1

if (-not $backup) {
    throw "No backup was found for agent version $AgentVersion under $codexRoot"
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

if (Test-Path -LiteralPath $final -PathType Container) {
    $failedPath = "$final.failed-$stamp"
    Move-Item -LiteralPath $final -Destination $failedPath
    Write-Host "Current installation preserved at: $failedPath"
}

Move-Item -LiteralPath $backup.FullName -Destination $final

Write-Host "Restored: $final" -ForegroundColor Green
Write-Host 'Reopen DataGrip and test the integrated Codex agent.' -ForegroundColor Green
