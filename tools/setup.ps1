# One-click setup for Canopy on Windows: checks the .NET SDK, prepares Dawn for desktop WebGPU testing (optional),
# builds the solution, and runs the sample to verify everything works.
param(
    # Skip fetching and linking Dawn (only needed for desktop WebGPU tests; CPU, CUDA, and browser WebGPU need nothing).
    [switch]$NoDawn,

    # Rebuild Dawn even if .local/dawn/webgpu_dawn.dll already exists.
    [switch]$ForceDawn,

    # Also build a precompiled ReadyToRun compiler + runtime in .local/canopy/out.
    [switch]$Prebuild
)

$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath("$PSScriptRoot/..")

Write-Host '==> Checking .NET SDK...'
$dotnet = Get-Command dotnet -ErrorAction SilentlyContinue
if (-not $dotnet) {
    throw 'dotnet SDK 10.0 or newer is required. Install it with: winget install Microsoft.DotNet.SDK.10'
}
$sdkVersion = (& dotnet --version).Trim()
$major = [int]($sdkVersion.Split('.')[0])
if ($major -lt 10) {
    throw "Found .NET SDK $sdkVersion, but Canopy requires .NET 10.0 or newer. Install it with: winget install Microsoft.DotNet.SDK.10"
}
Write-Host "    .NET SDK $sdkVersion OK"

if (-not $NoDawn) {
    $dawn = Join-Path $root '.local\dawn\webgpu_dawn.dll'
    if ($ForceDawn -or -not (Test-Path $dawn)) {
        Write-Host '==> Setting up Dawn (for desktop WebGPU tests)...'
        & "$PSScriptRoot\dawn\get-dawn.ps1"
    } else {
        Write-Host "    Dawn already present at $dawn"
    }
}

Write-Host '==> Building Canopy.slnx...'
dotnet build "$root\Canopy.slnx" -v m --nologo
if ($LASTEXITCODE -ne 0) { throw 'dotnet build Canopy.slnx failed.' }

if ($Prebuild) {
    Write-Host '==> Building ReadyToRun precompiled compiler and runtime...'
    & "$PSScriptRoot\give-out.ps1"
}

Write-Host '==> Running smoke test...'
dotnet test "$root\tests\Canopy.Tests\Canopy.Tests.csproj" --no-build --nologo --filter 'FullyQualifiedName~BudgetTests'
if ($LASTEXITCODE -ne 0) { throw 'Smoke test failed.' }

$cuda = Test-Path "$env:SystemRoot\System32\nvcuda.dll"
$dawnReady = Test-Path (Join-Path $root '.local\dawn\webgpu_dawn.dll')
Write-Host ''
Write-Host 'Canopy setup complete:'
Write-Host "  CPU (SIMD / multicore / scalar): ready"
Write-Host "  CUDA (NVIDIA driver):            $(if ($cuda) { 'detected' } else { 'not detected (optional)' })"
Write-Host "  Dawn (desktop WebGPU tests):     $(if ($dawnReady) { 'ready' } else { 'skipped (optional)' })"
Write-Host "  Browser WebGPU:                  built in (no native dependency)"
