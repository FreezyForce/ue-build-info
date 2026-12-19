#include "FreezyForceBuildInfoLibrary.h"
#include "FreezyForceBuildStamp.h"
#include "Misc/EngineVersion.h"
#include "Modules/ModuleManager.h"

IMPLEMENT_MODULE(FDefaultModuleImpl, FreezyForceBuildInfo)

FFreezyForceBuildInfo UFreezyForceBuildInfoLibrary::GetBuildInfo()
{
    using namespace FreezyForceBuildStamp;

    static const FFreezyForceBuildInfo Snapshot = []
    {
        FFreezyForceBuildInfo Info;
        Info.ProjectVersion = ProjectVersion;
        Info.BuildNumber = BuildNumber;
        Info.Version = Version;
        Info.CommitHash = CommitHash;
        Info.ShortCommitHash = ShortCommitHash;
        Info.Branch = Branch;
        Info.BuildTimestampUtc = BuildTimestampUtc;
        Info.TargetName = TargetName;
        Info.Platform = Platform;
        Info.Configuration = Configuration;
        Info.TargetType = TargetType;
        Info.HasGitMetadata = HasGitMetadata;
        Info.HasTrackedChanges = HasTrackedChanges;
        const FEngineVersion& Engine = FEngineVersion::Current();
        Info.EngineVersion = Engine.ToString(EVersionComponent::Patch);
        Info.EngineChangelist = Engine.GetChangelist();
        Info.DisplayString = Info.Version;
        if (Info.HasGitMetadata)
        {
            Info.DisplayString += TEXT(" | Git ");
            if (!Info.Branch.IsEmpty())
            {
                Info.DisplayString += Info.Branch + TEXT(" @ ");
            }
            Info.DisplayString += Info.ShortCommitHash;
        }
        return Info;
    }();

    return Snapshot;
}
