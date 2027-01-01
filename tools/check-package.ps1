# Makes the NuGet package in artifacts, and has a project that knows nothing but the package build and run with it.
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath("$PSScriptRoot/..")
$artifacts = "$root/artifacts"
$sample = "$root/samples/CallGraph"
if (Test-Path $artifacts) { Remove-Item $artifacts -Recurse -Force }

dotnet pack "$root/src/Canopy.Package" -c Release -o $artifacts -v q --nologo | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'The package could not be made.' }
$package = Get-Item "$artifacts/Canopy.Rules.*.nupkg"
$version = $package.BaseName -replace '^Canopy\.Rules\.', ''

# In folders of its own, so that no package of an earlier try with the same version is taken.
Remove-Item "$sample/bin", "$sample/obj" -Recurse -Force -ErrorAction SilentlyContinue
$said = dotnet run --project $sample -c Release "-p:CanopyVersion=$version" "-p:RestoreAdditionalProjectSources=$artifacts" "-p:RestorePackagesPath=$artifacts/restored"
if ($LASTEXITCODE -ne 0) { $said | Out-Host; throw 'The sample could not be built or run with the package.' }
$expected = "Method 1 can run.`nMethod 2 can run."
if (($said -join "`n") -ne $expected) { throw "The sample said:`n$($said -join "`n")`ninstead of:`n$expected" }
Write-Output "$($package.Name), $([math]::Round($package.Length / 1MB, 1)) MB: a project builds and runs with it."
