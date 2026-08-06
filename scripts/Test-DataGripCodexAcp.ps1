[CmdletBinding()]
param(
    [Parameter()]
    [string]$AcpRoot,

    [Parameter()]
    [string]$AgentVersion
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

    $jetBrainsRoot = Join-Path $env:LOCALAPPDATA 'JetBrains'
    $candidate = Get-ChildItem -LiteralPath $jetBrainsRoot -Directory -ErrorAction Stop |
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

function Resolve-AgentVersion {
    param(
        [Parameter(Mandatory)][string]$ResolvedAcpRoot,
        [string]$RequestedVersion
    )

    if ($RequestedVersion) { return $RequestedVersion }

    $codexRoot = Join-Path $ResolvedAcpRoot 'codex-acp'
    if (-not (Test-Path -LiteralPath $codexRoot -PathType Container)) {
        throw "Codex ACP directory was not found: $codexRoot"
    }

    $candidate = Get-ChildItem -LiteralPath $codexRoot -Directory -ErrorAction Stop |
        Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
        Sort-Object { [version]$_.Name } -Descending |
        Select-Object -First 1

    if (-not $candidate) { throw 'No final semantic-version Codex ACP directory was found.' }
    return $candidate.Name
}

function Write-Check {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][bool]$Passed,
        [string]$Details
    )

    $status = if ($Passed) { 'PASS' } else { 'FAIL' }
    $color = if ($Passed) { 'Green' } else { 'Red' }
    Write-Host ("[{0}] {1}" -f $status, $Name) -ForegroundColor $color
    if ($Details) { Write-Host "       $Details" }
}

$resolvedAcpRoot = Resolve-AcpRoot -RequestedRoot $AcpRoot
$resolvedAgentVersion = Resolve-AgentVersion -ResolvedAcpRoot $resolvedAcpRoot -RequestedVersion $AgentVersion
$final = Join-Path (Join-Path $resolvedAcpRoot 'codex-acp') $resolvedAgentVersion
$launcher = Join-Path $final 'node_modules\.bin\codex-acp.cmd'
$nodeModules = Join-Path $final 'node_modules'

Write-Host "ACP root: $resolvedAcpRoot"
Write-Host "Agent version: $resolvedAgentVersion`n"

$allPassed = $true

$finalExists = Test-Path -LiteralPath $final -PathType Container
Write-Check -Name 'Final agent directory exists' -Passed $finalExists -Details $final
$allPassed = $allPassed -and $finalExists

$launcherExists = Test-Path -LiteralPath $launcher -PathType Leaf
Write-Check -Name 'codex-acp launcher exists' -Passed $launcherExists -Details $launcher
$allPassed = $allPassed -and $launcherExists

if ($launcherExists) {
    & $launcher --version
    $launcherPass = ($LASTEXITCODE -eq 0)
    Write-Check -Name 'codex-acp launcher runs' -Passed $launcherPass
    $allPassed = $allPassed -and $launcherPass
}

$codexExe = $null
if (Test-Path -LiteralPath $nodeModules -PathType Container) {
    $codexExe = Get-ChildItem -LiteralPath $nodeModules -Filter 'codex.exe' -File -Recurse -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match 'win32-x64|x86_64-pc-windows' } |
        Select-Object -First 1
}

$nativeExists = ($null -ne $codexExe)
Write-Check -Name 'Native Windows codex.exe exists' -Passed $nativeExists -Details $(if ($nativeExists) { $codexExe.FullName } else { $nodeModules })
$allPassed = $allPassed -and $nativeExists

if ($nativeExists) {
    & $codexExe.FullName --version
    $nativePass = ($LASTEXITCODE -eq 0)
    Write-Check -Name 'Native Codex executable runs' -Passed $nativePass
    $allPassed = $allPassed -and $nativePass
}

$incomplete = Join-Path (Join-Path $resolvedAcpRoot 'codex-acp') "$resolvedAgentVersion.incomplete"
$incompleteAbsent = -not (Test-Path -LiteralPath $incomplete)
Write-Check -Name 'No active incomplete staging directory' -Passed $incompleteAbsent -Details $incomplete
$allPassed = $allPassed -and $incompleteAbsent

Write-Host ''
if ($allPassed) {
    Write-Host 'RESULT: PASS' -ForegroundColor Green
    exit 0
}

Write-Host 'RESULT: FAIL' -ForegroundColor Red
exit 1
