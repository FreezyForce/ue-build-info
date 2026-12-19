# Use Build Info in C++

Install and enable the plugin as described in the [README](../README.md). These examples use the public C++ API from the verified **Unreal Engine 5.9.0 Win64 Development** build. The plugin's friendly name in Unreal Editor is **Build Info**; the module, header, and type names below are the C++ identifiers.

## Add the module dependency

Open your game module's `Build.cs` file, for example `Source/MyGame/MyGame.Build.cs`. Inside the existing module constructor, add the dependency:

```csharp
PrivateDependencyModuleNames.Add("FreezyForceBuildInfo");
```

This is enough when you use Build Info from a `.cpp` file. Use `PublicDependencyModuleNames` instead if one of your module's public headers includes the plugin header or exposes its types. Do not list the same dependency in both places.

## Read the build stamp

Include the public header in the `.cpp` file that needs the stamp, and call the same getter used by Blueprint:

```cpp
#include "FreezyForceBuildInfoLibrary.h"

void LogCurrentBuild()
{
    const FFreezyForceBuildInfo Info = UFreezyForceBuildInfoLibrary::GetBuildInfo();

    UE_LOG(LogTemp, Display, TEXT("Build: %s"), *Info.DisplayString);

    if (Info.HasGitMetadata)
    {
        UE_LOG(LogTemp, Display, TEXT("Commit: %s"), *Info.CommitHash);
    }
}
```

Call the function during game startup or when opening a diagnostics screen. Use **DisplayString** for a human-readable label, **Version** for a version without Git text, and **CommitHash** for bug reports. **ShortCommitHash** is useful in compact UI, but it is not guaranteed to identify a commit uniquely.

The getter returns the complete struct by value. Keep the struct if you need more than one field. There is no need to call the getter every frame: the values are baked into the target and do not change between launches. See the [field reference](../README.md#what-the-fields-mean) and [build-number behavior](../README.md#when-the-number-changes) for the full details.
