# Build Info

Build Info is an Unreal Engine plugin by [Freezy Force](https://freezyforce.ru). It embeds a build number, timestamp, and Git information into a build so players and testers can tell exactly which executable they are using. Put the version in a menu, copy the full commit hash into a bug report, or compare builds without opening the editor or repository.

The stamp is compiled into the target. It stays the same on every launch of that build, and the plugin does not run Git or read a separate metadata file at runtime.

## Compatibility

Verified with **Unreal Engine 5.9.0 on Windows**: the Editor Development target, a Blueprint graph with split pins, and a packaged **Win64 Development** game. Shipping, other engine versions, and other platforms have not been verified.

The build machine needs Windows PowerShell 5.1 and a compatible Visual Studio C++ toolchain and Windows SDK. The plugin builds native code even if your project uses only Blueprint. Git is optional and is only used at build time.

## Install

1. Close Unreal Editor.
2. Copy the `BuildInfo` folder into your project's `Plugins` folder. The descriptor must be at **`YourProjectName/Plugins/BuildInfo/BuildInfo.uplugin`**.
3. Reopen the project. Open **Edit > Plugins**, find **Build Info**, and enable it. If Unreal prompts you to rebuild the modules or restart the editor, do so before using the node.
4. Set **Project Settings > Description > Project Version** to a base version such as `1.4.0`, then build the target normally.

## Use it in Blueprint

Add **Get Build Info** from **Freezy Force > Build Info**. Use its return value as one struct when you want to pass all metadata together. To read individual fields, right-click the return pin and choose **Split Struct Pin**.

**Whole struct:** use the single return pin when passing all build information together.

![Unreal Engine Blueprint Get Build Info node with a single Return Value struct pin](docs/images/get-build-info-blueprint.png)

**Split struct:** use the expanded pins to access fields such as Display String, Version, and Commit Hash individually.

![Unreal Engine Blueprint Get Build Info node with its return struct split into individual build metadata pins](docs/images/get-build-info-split.png)


### Show a build label in UMG

1. Open a Widget Blueprint for your main or pause menu. In the **Designer**, add a **Text Block**, name it `BuildLabel`, and select **Is Variable** so it can be used in the graph.
2. In the **Graph**, add **Get Build Info**. Right-click its return pin and select **Split Struct Pin**.
3. Drag `BuildLabel` into the graph as a getter. Drag from it and add the Text Block's **Set Text** node. Connect **Event Construct** to the node's execution input.
4. Connect **Display String** from **Get Build Info** to **To Text (String)**, then connect that output to the text input on **Set Text**. Unreal may insert the conversion automatically when you connect the two pins directly.
5. Compile and save the widget. Open the menu in Play In Editor to check the label. Build and launch the game to check the packaged target's own stamp, which can differ from the Editor target's stamp.

Use **Display String** for a ready-made label such as `1.4.0+58 | Git main @ a012bc34de56`. Without Git metadata, the label is just `1.4.0+58`. The label only needs to be set when the widget is constructed; it does not need a Tick event.

## Use it in C++

[See the C++ integration guide](docs/cpp.md) for the module dependency, public header, and a working example that reads the struct and logs the build stamp.

## What the fields mean

| Field | Meaning |
| --- | --- |
| **Project Version** | Base version from project settings. Defaults to `0.0.0` if no project version is set. |
| **Build Number** | Local sequence number, or the number supplied by CI. |
| **Version** | Project version and build number together, for example `1.4.0+58`. |
| **Display String** | Ready-to-show label containing the version and, when available, the branch and short hash. |
| **Commit Hash** | Full Git commit hash: 40 hexadecimal characters for SHA-1 or 64 for SHA-256 repositories. |
| **Short Commit Hash** | First 12 characters of the full hash. Convenient for display, but not guaranteed unique. Use the full hash in bug reports. |
| **Branch** | Current branch name. Empty when HEAD is detached. |
| **Has Git Metadata** | Whether a valid commit hash was available during the build. |
| **Has Tracked Changes** | Whether Git reported staged or unstaged changes to tracked files. Untracked files are not included. |
| **Build Timestamp UTC** | UTC time when the stamp was generated, not when the executable was opened. |
| **Target Name**, **Platform**, **Configuration**, **Target Type** | Which Unreal target was built, for example `MyGame`, `Win64`, `Development`, and `Game`. |
| **Engine Version**, **Engine Changelist** | Unreal Engine version and changelist used by the target. |

If Git is unavailable, the directory is not a Git checkout, or HEAD has no commit, the hash and branch fields are empty and both Git flags are false. On a detached HEAD with a valid commit, the hash fields still work.

## When the number changes

The local sequence starts at **1** and is stored in the project's `Saved` directory. It is local to the checkout, not a shared sequence across a team or CI runners. Clearing the saved counter resets local numbering. A failed build can leave a gap if it already reserved a number.

For a shared release sequence, provide a non-negative integer in **`FF_BUILD_NUMBER`** in the environment that runs UnrealBuildTool or AutomationTool. For example, set `$env:FF_BUILD_NUMBER = '58'` in PowerShell before starting the build. This overrides the local number for that build without advancing the stored counter.

An ordinary UnrealBuildTool build generates a new stamp even if no gameplay code changed. Opening the editor or game, using Play In Editor, applying a Live Coding patch, or packaging with the build step skipped does not create a new baked stamp. Editor and game targets are built separately and can report different build numbers.

## Troubleshooting

- **The node is missing:** Check the descriptor path, enable **Build Info**, and reopen the editor after a successful full rebuild. Live Coding alone does not install a new source plugin.
- **C1083 reports a missing generated header:** Rebuild from UnrealBuildTool or restart the editor and accept the module rebuild prompt. Build Info checks that a current stamp exists even when Unreal reuses a cached build plan. If Unreal is still trying to run a script from a removed install location, close the editor and move only the generated `YourProject/Intermediate/Build` folder out of the project before retrying. Keep your content, config, and saved data in place.
- **The game shows an older value:** Rebuild the **Game** target and package again with **Build** enabled. Reopening or restaging an existing executable cannot change its embedded stamp.

## Metadata and privacy

A distributed build can expose its version, build time, engine and target information, full commit hash, branch name, and tracked-change flag. The plugin does not embed Git credentials, author emails, repository URLs, or local file paths. Use a detached checkout for a release build if you want to include the commit hash without the branch name.

## Credits and license

Copyright (c) 2026 Freezy Force. Released under the [MIT License](LICENSE).

This is an independent implementation inspired by [Void Rose's Unreal Engine build-version video](https://www.youtube.com/watch?v=k9BAm0i8b24). It does not use source code from the referenced project.
