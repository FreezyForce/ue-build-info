#pragma once

#include "CoreMinimal.h"
#include "Kismet/BlueprintFunctionLibrary.h"
#include "FreezyForceBuildInfoLibrary.generated.h"

USTRUCT(BlueprintType)
struct FREEZYFORCEBUILDINFO_API FFreezyForceBuildInfo
{
    GENERATED_BODY()

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString ProjectVersion;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    int64 BuildNumber = 0;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString Version;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString DisplayString;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString EngineVersion;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    int64 EngineChangelist = 0;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString CommitHash;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString ShortCommitHash;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString Branch;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString BuildTimestampUtc;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString TargetName;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString Platform;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString Configuration;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    FString TargetType;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    bool HasGitMetadata = false;

    UPROPERTY(BlueprintReadOnly, Category = "Build Info")
    bool HasTrackedChanges = false;
};

UCLASS()
class FREEZYFORCEBUILDINFO_API UFreezyForceBuildInfoLibrary : public UBlueprintFunctionLibrary
{
    GENERATED_BODY()

public:
    UFUNCTION(BlueprintPure, Category = "Freezy Force|Build Info", meta = (DisplayName = "Get Build Info"))
    static FFreezyForceBuildInfo GetBuildInfo();
};
