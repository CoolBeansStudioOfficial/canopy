using Canopy;

// Which methods of a program can run? Main calls Print, Print calls itself, and nothing calls Old.
var input = new Calls.Input();
var main = input.Method.Add(new(Id: 1));
var print = input.Method.Add(new(Id: 2));
var old = input.Method.Add(new(Id: 3));
input.Root.Add(new(main));
input.Call.Add(new(main, print));
input.Call.Add(new(print, print));
input.Call.Add(new(old, print));

// A run that had too little memory or too few rounds says with which options another one has enough.
var result = Calls.Run(input, Device.Cores);
while (result.Status != RunStatus.Done && result.Next is { } next) result = Calls.Run(input, Device.Cores, next);
if (result.Status != RunStatus.Done) throw new InvalidOperationException(result.Problem);

foreach (var live in result.Output!.Live) Console.WriteLine($"Method {live.Id} can run.");

[Table] public readonly partial record struct Method(int Id);
[Table] public readonly partial record struct Root(Ref<Method> Method);
[Table] public readonly partial record struct Call(Ref<Method> Caller, Ref<Method> Target);

[Fact(Combine.Any)] public readonly partial record struct Reached(Ref<Method> Method);
[Fact(Combine.Any)] public readonly partial record struct Live(int Id);

[Repeat(BoundedBy = "call depth")]
static class Reaching
{
    [Rule] static Facts<Reached> FromRoots(Table<Root> roots) =>
        from root in roots select new Reached(root.Method);

    [Rule] static Facts<Reached> FromCalls(Table<Call> calls) =>
        from call in calls where call.Caller.Reached select new Reached(call.Target);
}

[Stage(Reads = [typeof(Method), typeof(Root), typeof(Call)], Rules = [typeof(Reaching)])]
public static class Liveness
{
    [Rule] static Facts<Live> Lives(Table<Method> methods) =>
        from method in methods.Rows where method.Reached select new Live(method.Id);
}

[Pipeline(Inputs = [typeof(Method), typeof(Root), typeof(Call)], Stages = [typeof(Liveness)], Outputs = [typeof(Live)])]
public static partial class Calls;
