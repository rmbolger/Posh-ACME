using System;
using System.IO;
using System.Reflection;
using System.Runtime.Loader;

namespace CryptoHelper.Loader;

public sealed class LoadContext : AssemblyLoadContext
{
    private static LoadContext? s_instance;
    private static readonly object s_sync = new();
    private readonly Assembly _thisAssembly = typeof(LoadContext).Assembly;
    private readonly Assembly _moduleAssembly;
    private readonly AssemblyDependencyResolver _resolver;
    private readonly string _assemblyDir;

    private LoadContext(string modulePath) : base("CryptoHelper", isCollectible: false)
    {
        _resolver = new AssemblyDependencyResolver(modulePath);
        _moduleAssembly = LoadFromAssemblyPath(modulePath);
        _assemblyDir = Path.GetDirectoryName(modulePath) ?? "";
    }

    protected override Assembly? Load(AssemblyName assemblyName)
    {
        // Checks to see if we are trying to access our current assembly
        // (CryptoHelper.Loader). If so return the already loaded assembly object
        // so there is only one copy of it in the process.
        if (AssemblyName.ReferenceMatchesDefinition(_thisAssembly.GetName(), assemblyName))
        {
            return _thisAssembly;
        }

        // Returning null will fallback to the default loading behaviour.
        string? asmPath = _resolver.ResolveAssemblyToPath(assemblyName);
        return asmPath is null ? null : LoadFromAssemblyPath(asmPath);

        // There is a known bug with the AssemblyDependencyResolver when running
        // inside a WinRM based PSSession (PowerShell 7 target). 5.1 targets on WinRM
        // or even 7 through SSH are unaffected. The method below works around
        // the bug by manually constructing the path to the assembly in the same directory
        // as the module. But it can fail loading native dependencies or complicated
        // dependency chains. So we're going to leave it here commented out for now.
        //
        // string asmPath = Path.Join(_assemblyDir, $"{assemblyName.Name}.dll");
        // if (File.Exists(asmPath))
        //     return LoadFromAssemblyPath(asmPath);
        // return null;
    }

    protected override IntPtr LoadUnmanagedDll(string unmanagedDllName)
    {
        string? libPath = _resolver.ResolveUnmanagedDllToPath(unmanagedDllName);
        return libPath is null ? IntPtr.Zero : LoadUnmanagedDllFromPath(libPath);
    }

    public static Assembly Initialize()
    {
        lock (s_sync)
        {
            if (s_instance is null)
            {
                string assemblyPath = typeof(LoadContext).Assembly.Location;
                string modulePath = Path.Combine(Path.GetDirectoryName(assemblyPath)!, "CryptoHelper.dll");
                s_instance = new LoadContext(modulePath);
            }

            return s_instance._moduleAssembly;
        }
    }
}
