# Working on Canopy

[docs/CANOPY.md](docs/CANOPY.md) says what Canopy is. Code that differs from it is wrong. Only the owner changes it, so open an issue first
for anything that it does not have.

## Building

```
dotnet build Canopy.slnx
```

This takes 2 to 4 minutes and, while the compiler's own rules are built, up to 21 GB of memory (measured with .NET 10.0.400 on Windows;
12 GB were too few). A project that uses the package does not build them.

Canopy's own rules are written in Canopy, so an older one in `seed` builds it. `tools/build-itself.ps1` has the result build itself again and
compares the bytes. With `-Keep` it puts the result into `seed`, which is only needed when the old one can no longer build the source. What the
seed writes runs on the library in `src/Canopy`, so a method that written code calls keeps its meaning, and a new meaning gets a new name.

The history here begins inside IL2Native's repository. It leaves out the seeds that later ones replaced, so old commits do not build.

## Testing

| | |
|---|---|
| Without cards | Set `CANOPY_CARDS` to `no`, and `dotnet test tests/Canopy.Tests --filter "Needs!=Cards&Takes!=Long"` |
| A change | `tools/check.ps1`: every test that is not long, on every device. Minutes |
| A release | `tools/check.ps1 -Release`: every test, the random programs, Canopy building itself, and its package. More than an hour |

`check.ps1` needs WebGPU cards of two vendors and an NVIDIA card with CUDA, and Dawn from `tools/dawn/get-dawn.ps1` or `get-dawn.sh`. The checks
on GitHub have no cards. If you have not all of these, say in the pull request on what you tested.

- A test is never weakened, skipped or deleted to make a change pass.
- A claim about speed comes with what was measured, on what, and against what.
- A test that takes more than about 20 seconds has the trait `Takes=Long`.
- Everything public says what it does in a line or two, which a test checks.

## A release

Set `Version` in `Directory.Build.props`, add it to `CHANGELOG.md`, run `tools/check.ps1 -Release`, and push the tag `v` and the version. GitHub
then makes the package and a draft of the release with it.
