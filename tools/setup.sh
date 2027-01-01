#!/usr/bin/env bash
# One-click setup for Canopy on Linux/macOS: checks the .NET SDK, prepares Dawn on Linux for desktop WebGPU testing (optional),
# builds the solution, and runs the sample to verify everything works.
set -euo pipefail

no_dawn=0
force_dawn=0
prebuild=0
for arg in "$@"; do
    case "$arg" in
        --no-dawn) no_dawn=1 ;;
        --force-dawn) force_dawn=1 ;;
        --prebuild) prebuild=1 ;;
        *) echo "Unknown option: $arg" >&2; exit 1 ;;
    esac
done

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)

echo "==> Checking .NET SDK..."
if ! command -v dotnet >/dev/null 2>&1; then
    echo "dotnet SDK 10.0 or newer is required: https://dot.net/download" >&2
    exit 1
fi
sdk_version=$(dotnet --version)
major=${sdk_version%%.*}
if [ "$major" -lt 10 ]; then
    echo "Found .NET SDK $sdk_version, but Canopy requires .NET 10.0 or newer." >&2
    exit 1
fi
echo "    .NET SDK $sdk_version OK"

if [ "$no_dawn" -eq 0 ] && [ "$(uname -s)" = "Linux" ]; then
    dawn="$root/.local/dawn/libwebgpu_dawn.so"
    if [ "$force_dawn" -eq 1 ] || [ ! -f "$dawn" ]; then
        echo "==> Setting up Dawn (for desktop WebGPU tests)..."
        "$here/dawn/get-dawn.sh"
    else
        echo "    Dawn already present at $dawn"
    fi
fi

echo "==> Building Canopy.slnx..."
dotnet build "$root/Canopy.slnx" -v m --nologo

if [ "$prebuild" -eq 1 ]; then
    echo "==> Building ReadyToRun precompiled compiler and runtime..."
    pwsh "$here/give-out.ps1"
fi

echo "==> Running smoke test..."
dotnet test "$root/tests/Canopy.Tests/Canopy.Tests.csproj" --no-build --nologo --filter 'FullyQualifiedName~BudgetTests'

echo ""
echo "Canopy setup complete."
