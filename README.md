# Canopy

Canopy is a rule language in C# and the solver for it. A program is a set of rules over tables. Canopy solves the whole set when it is
built, into one general form that a graphics card or a processor runs. The same input gives the same bytes on every device.

```csharp
[Table] public readonly partial record struct Method(int Id);
[Table] public readonly partial record struct Root(Ref<Method> Method);
[Table] public readonly partial record struct Call(Ref<Method> Caller, Ref<Method> Target);

[Fact(Combine.Any)] public readonly partial record struct Reached(Ref<Method> Method);

[Repeat(BoundedBy = "call depth")]
static class Reaching
{
    [Rule] static Facts<Reached> FromRoots(Table<Root> roots) =>
        from root in roots select new Reached(root.Method);

    // A call in a method that is reached makes its target reached.
    [Rule] static Facts<Reached> FromCalls(Table<Call> calls) =>
        from call in calls where call.Caller.Reached select new Reached(call.Target);
}
```

[samples/CallGraph](samples/CallGraph/Program.cs) is this as a whole program. [docs/CANOPY.md](docs/CANOPY.md) specifies the language, and
[tests/Canopy.Examples](tests/Canopy.Examples) has its examples and more.

- **Rules are C#.** The C# compiler checks them and its editors understand them. What Canopy cannot run is an error at the code that is wrong.
- **Rules say nothing about devices.** There are no kernels, layouts or hints to write.
- **All rules are solved together.** Facts that nothing needs are not computed, and rules over the same rows become one operation.
- **Results do not depend on the device.** Tests compare every back end with the rules run as plain C#, with random programs too.

## What it needs

| | |
|---|---|
| **To build** | The .NET 10 SDK or newer, with `dotnet build`. Canopy runs inside the C# compiler and needs that to run on .NET 10, so building with the MSBuild of Visual Studio is not tested |
| **Processors** | Nothing more. One core or all of them, with SIMD |
| **WebGPU** | A WebGPU-capable browser (`WebGpuBrowser`), with nothing extra to install. On desktop, `tools/dawn` builds Dawn for local WebGPU testing |
| **CUDA** | An NVIDIA card (Volta or newer) and its normal driver |

Canopy is tested on Windows with cards from NVIDIA, AMD and Intel.

## Using it

The package is `Canopy.Rules`. (`Canopy` on NuGet is another project.) Install it from NuGet.org or GitHub Packages:

```
dotnet add package Canopy.Rules
```

To install from GitHub Packages, add `https://nuget.pkg.github.com/CoolBeansStudioOfficial/index.json` as a NuGet source, or pack locally
with `tools/check-package.ps1` into `artifacts`:

```
dotnet add package Canopy.Rules --source path/to/canopy/artifacts
```

For zero-cold-start builds, GitHub Releases ship precompiled ReadyToRun bundles (`canopy-<version>-<rid>.zip` / `.tar.gz`), or you can build
one locally with `tools/give-out.ps1` and import its `Use.props`:

```xml
<Import Project="path/to/canopy-bundle/Use.props" />
```

A project can also use the source, for instance as a git submodule, and import one file:

```xml
<Import Project="path/to/canopy/src/Canopy.Compiler/Use.props" />
```

To set up a development checkout in one step (SDK check, optional Dawn for desktop WebGPU tests, full build, and sample run):

```powershell
./tools/setup.ps1        # Windows (pass -NoDawn to skip desktop WebGPU tests, -Prebuild for ReadyToRun)
./tools/setup.sh         # Linux / macOS (pass --no-dawn or --prebuild)
```

A pipeline names its inputs, stages and outputs, and gets a `Run`:

```csharp
var result = Calls.Run(input, Device.Cores);
while (result.Status != RunStatus.Done && result.Next is { } next) result = Calls.Run(input, Device.Cores, next);
```

`Device.Cores`, `Device.SingleCore` and `Device.Scalar` are always there. Cards come from `CudaDriver.Open().Devices` and
`WebGpuLibrary.Open(path).Devices`. Both take a folder in which translated kernels are kept, without which the first run of each process
translates them again.

A run keeps nothing for the next one. What it says in `Next` is passed to the next by whoever calls it, and makes that one faster.

A project may set `CanopyCards` to `false` to have no kernels for cards made, `CanopyUnsolved` to `false` to emit only the solved form,
and `CanopyReport` to `true` to have the build print what each pipeline came to.

## How fast it is

Milliseconds from giving the inputs to having the outputs, the middle of 9 warm runs, on a Ryzen 7 7800X3D and an RTX 4070 SUPER on
2026-12-30. The call graph is that of Roslyn: 161,344 methods and 558,055 calls.

| | One core | 16 threads | WebGPU | CUDA |
|---|---|---|---|---|
| Methods that are reached | 5.2 | 3.1 | 5.8 | 1.4 |
| Ownership of parameters, in rounds | 3.6 | 1.6 | 1.8 | 0.9 |
| Ownership of parameters, by tree | 3.6 | 1.5 | 2.1 | 1.0 |
| One chain of 1,000,000 rows | 6.8 | 4.9 | 3.9 | 2.4 |
| Places of 10,000,000 operations | 16.1 | 5.6 | 14.0 | 11.9 |

The first run on a card takes longer, because its kernels are translated and it learns how much memory and how many rounds it needs.
[All of it](tests/Canopy.Timing/results/ryzen-7800x3d-rtx-4070-super.txt), with first runs and an integrated AMD card, was written by
`dotnet run -c Release --project tests/Canopy.Timing`.

## Known limits

- The first build in a process takes seconds, because .NET translates the compiler as it runs. `tools/give-out.ps1` makes one that is
  translated before, for the system that it runs on.
- [Limits.cs](src/Canopy/Limits.cs) says for each operation which method it uses, what is proven, and where a faster one is known. The cost
  report of a pipeline shows it.
- One run uses one device, and its tables must fit that device's memory. A run that does not fit says so.
- NVIDIA's driver 617.42 mixes up values in WebGPU kernels that write many pieces of text. Canopy keeps its kernels below that. CUDA on the
  same card is right.

## Working on it

[CONTRIBUTING.md](CONTRIBUTING.md) says how it is built and tested. Canopy is [MIT licensed](LICENSE).
