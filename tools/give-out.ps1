# Makes the precompiled (ReadyToRun) compiler and runtime for a target platform. Canopy's own rules are much code of which most
# runs once in each compilation, and .NET takes longer to JIT that than to run it. ReadyToRun eliminates that cold-start cost.
# The output folder contains Canopy.Compiler.dll (analyzer), Canopy.dll (runtime + analyzer), Canopy.xml, and Use.props so any
# project can import it directly with <Import Project="path/to/out/Use.props" />.
# For x64 the translation targets AVX2 (x86-64-v3); on CPUs without AVX2 .NET falls back to JIT transparently.
param(
    [string]$To = "$PSScriptRoot/../.local/canopy/out",

    # The Canopy that builds it. tools/build-itself.ps1 makes one from the same source, and the seed gives the same rules.
    [string]$BuiltBy = "$PSScriptRoot/../seed",

    # Target RuntimeIdentifier (e.g. win-x64, linux-x64, osx-arm64). Defaults to the current platform.
    [string]$Runtime
)

$ErrorActionPreference = 'Stop'
$project = [IO.Path]::GetFullPath("$PSScriptRoot/../src/Canopy.Compiler")
$to = [IO.Path]::GetFullPath($To)
if (-not $Runtime) {
    $arch = [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant()
    if ([Runtime.InteropServices.RuntimeInformation]::IsOSPlatform([Runtime.InteropServices.OSPlatform]::Windows)) { $Runtime = "win-$arch" }
    elseif ([Runtime.InteropServices.RuntimeInformation]::IsOSPlatform([Runtime.InteropServices.OSPlatform]::OSX)) { $Runtime = "osx-$arch" }
    else { $Runtime = "linux-$arch" }
}

if (Test-Path $to) { Remove-Item $to -Recurse -Force }
dotnet publish $project -v q --nologo -c Release -r $Runtime --self-contained false '-p:PublishReadyToRun=true' "-p:CanopyBuiltBy=$([IO.Path]::GetFullPath($BuiltBy))" -o "$to/all" | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'The compiler could not be made.' }
Copy-Item "$to/all/Canopy.dll", "$to/all/Canopy.xml", "$to/all/Canopy.Compiler.dll" $to -ErrorAction SilentlyContinue
Remove-Item "$to/all" -Recurse -Force

# Drop a standalone Use.props so any project can consume the prebuilt bundle directly.
Set-Content (Join-Path $to 'Use.props') -Encoding utf8 @"
<Project>
  <ItemGroup>
    <CompilerVisibleProperty Include="CanopyMerging;CanopyCards;CanopyUnsolved;CanopyMostKernels;CanopyMostKernelSize;CanopyReport" />
    <Reference Include="`$(MSBuildThisFileDirectory)Canopy.dll" />
    <Analyzer Include="`$(MSBuildThisFileDirectory)Canopy.Compiler.dll;`$(MSBuildThisFileDirectory)Canopy.dll" />
  </ItemGroup>
</Project>
"@

Write-Output "$(@(Get-ChildItem $to -Filter *.dll).Count) ReadyToRun libraries for $Runtime in $to"
