using System;
using System.Diagnostics;
using System.IO;
using UnrealBuildTool;

public class FreezyForceBuildInfo : ModuleRules
{
    public FreezyForceBuildInfo(ReadOnlyTargetRules Target) : base(Target)
    {
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PublicDependencyModuleNames.AddRange(new[] { "Core", "CoreUObject", "Engine" });
        string StampDirectory = Path.Combine(Target.ProjectFile!.Directory.FullName, "Intermediate", "FreezyForceBuildInfo", Target.Name, Target.Platform.ToString(), Target.Configuration.ToString());
        string Stamp = Path.Combine(StampDirectory, "FreezyForceBuildStamp.h");
        string Generator = Path.Combine(PluginDirectory, "Scripts", "Write-BuildInfo.ps1");

        Directory.CreateDirectory(StampDirectory);
        PrivateIncludePaths.Add(StampDirectory);
        GenerateHeaderFuncs.Add(("BuildInfo", (_, _) => EnsureStamp(Target, Generator, Stamp)));
    }

    private static void EnsureStamp(ReadOnlyTargetRules Target, string Generator, string Stamp)
    {
        using Process BuildProcess = Process.GetCurrentProcess();
        DateTime BuildStartedUtc = BuildProcess.StartTime.ToUniversalTime();
        if (File.Exists(Stamp) && File.GetLastWriteTimeUtc(Stamp) >= BuildStartedUtc)
        {
            return;
        }

        string PowerShell = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), "WindowsPowerShell", "v1.0", "powershell.exe");
        var Start = new ProcessStartInfo(PowerShell) { UseShellExecute = false, CreateNoWindow = true };
        foreach (string Argument in new[] {
            "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", Generator,
            "-ProjectFile", Target.ProjectFile!.FullName, "-TargetName", Target.Name, "-TargetPlatform", Target.Platform.ToString(),
            "-TargetConfiguration", Target.Configuration.ToString(), "-TargetType", Target.Type.ToString()
        })
        {
            Start.ArgumentList.Add(Argument);
        }

        using Process Step = Process.Start(Start) ?? throw new InvalidOperationException("Build Info could not start the build stamp generator.");
        if (!Step.WaitForExit(120000))
        {
            Step.Kill(entireProcessTree: true);
            throw new InvalidOperationException("Build Info timed out while generating the build stamp.");
        }
        if (Step.ExitCode != 0 || !File.Exists(Stamp) || File.GetLastWriteTimeUtc(Stamp) < BuildStartedUtc)
        {
            throw new InvalidOperationException($"Build Info did not generate a current build stamp. Exit code: {Step.ExitCode}.");
        }
    }
}
