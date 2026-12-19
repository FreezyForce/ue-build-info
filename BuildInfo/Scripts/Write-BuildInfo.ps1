[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$ProjectFile,
    [Parameter(Mandatory = $true)][ValidatePattern('^[A-Za-z0-9_][A-Za-z0-9_.-]*$')][string]$TargetName,
    [Parameter(Mandatory = $true)][ValidatePattern('^[A-Za-z0-9_]+$')][string]$TargetPlatform,
    [Parameter(Mandatory = $true)][ValidatePattern('^[A-Za-z0-9_]+$')][string]$TargetConfiguration,
    [Parameter(Mandatory = $true)][ValidatePattern('^[A-Za-z0-9_]+$')][string]$TargetType
)

$ErrorActionPreference = 'Stop'
$ProjectDirectory = Split-Path -LiteralPath (Get-Item -LiteralPath $ProjectFile).FullName
$StateDirectory = Join-Path $ProjectDirectory 'Saved\FreezyForceBuildInfo'
$StampDirectory = Join-Path $ProjectDirectory "Intermediate\FreezyForceBuildInfo\$TargetName\$TargetPlatform\$TargetConfiguration"
$Encoding = [System.Text.UTF8Encoding]::new($false)
$Invariant = [Globalization.CultureInfo]::InvariantCulture

function Write-AtomicText([string]$File, [string]$Text) {
    $TempFile = "$File.$([Guid]::NewGuid().ToString('N')).tmp"
    try {
        [IO.File]::WriteAllText($TempFile, $Text, $Encoding)
        if ([IO.File]::Exists($File)) {
            [IO.File]::Replace($TempFile, $File, [NullString]::Value)
        } else {
            [IO.File]::Move($TempFile, $File)
        }
    } finally {
        if ([IO.File]::Exists($TempFile)) { [IO.File]::Delete($TempFile) }
    }
}

function Read-BuildNumber([string]$Value, [string]$Label) {
    $Result = 0L
    if ($Value -notmatch '^[0-9]+$' -or
        -not [long]::TryParse($Value, [Globalization.NumberStyles]::None, $Invariant, [ref]$Result)) {
        throw "$Label must be a non-negative 64-bit integer."
    }
    return $Result
}

function Get-ProjectVersion {
    $Ini = Join-Path $ProjectDirectory 'Config\DefaultGame.ini'
    $Section = ''
    $Version = ''
    if (Test-Path -LiteralPath $Ini -PathType Leaf) {
        foreach ($Line in [IO.File]::ReadLines($Ini)) {
            if ($Line -match '^\s*\[([^\]]+)\]\s*(?:[;#].*)?$') {
                $Section = $Matches[1].Trim()
            } elseif ($Section -ieq '/Script/EngineSettings.GeneralProjectSettings' -and
                      $Line -match '^\s*ProjectVersion\s*=\s*(.*?)\s*$') {
                $Version = $Matches[1].Trim().Trim('"')
            }
        }
    }
    if ($Version) { return $Version }
    return '0.0.0'
}

function Read-Git([string[]]$Arguments) {
    if (-not $Git) { return '' }

    $Start = [Diagnostics.ProcessStartInfo]::new($Git.Source, ($Arguments -join ' '))
    $Start.WorkingDirectory = $ProjectDirectory
    $Start.UseShellExecute = $false
    $Start.CreateNoWindow = $true
    $Start.RedirectStandardOutput = $true
    $Start.RedirectStandardError = $true
    $Start.StandardOutputEncoding = $Encoding
    $Start.StandardErrorEncoding = $Encoding
    $Process = $null
    try {
        $Process = [Diagnostics.Process]::Start($Start)
        $Output = $Process.StandardOutput.ReadToEndAsync()
        [void]$Process.StandardError.ReadToEndAsync()
        if (-not $Process.WaitForExit(30000)) {
            $Process.Kill()
            $Process.WaitForExit()
            return ''
        }
        if ($Process.ExitCode -eq 0) { return $Output.GetAwaiter().GetResult().Trim() }
    } catch [ComponentModel.Win32Exception] {
        return ''
    } finally {
        if ($Process) { $Process.Dispose() }
    }
    return ''
}

function Format-Text([string]$Value) {
    $Builder = [Text.StringBuilder]::new('TEXT("')
    foreach ($Character in $Value.ToCharArray()) {
        [void]$Builder.Append(('\x{0:X4}' -f [int]$Character))
    }
    [void]$Builder.Append('")')
    return $Builder.ToString()
}

$Git = Get-Command git.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
$Commit = Read-Git @('rev-parse', '--verify', 'HEAD')
$Branch = ''
$ShortCommit = ''
$TrackedChanges = $false
if ($Commit -cmatch '^([0-9a-f]{40}|[0-9a-f]{64})$') {
    $Branch = Read-Git @('symbolic-ref', '--quiet', '--short', 'HEAD')
    $ShortCommit = $Commit.Substring(0, 12)
    $TrackedChanges = [bool](Read-Git @('--no-optional-locks', 'status', '--porcelain=v1', '--untracked-files=no'))
} else {
    $Commit = ''
}

$ProjectVersion = Get-ProjectVersion
[void][IO.Directory]::CreateDirectory($StampDirectory)
$Lock = $null
$Sequence = $null
try {
    if ([string]::IsNullOrWhiteSpace($env:FF_BUILD_NUMBER)) {
        [void][IO.Directory]::CreateDirectory($StateDirectory)
        $Sequence = Join-Path $StateDirectory 'sequence.txt'
        $LockFile = Join-Path $StateDirectory 'sequence.lock'
        for ($Attempt = 0; $Attempt -lt 200 -and -not $Lock; $Attempt++) {
            try {
                $Lock = [IO.File]::Open($LockFile, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
            } catch [IO.IOException] {
                Start-Sleep -Milliseconds 50
            }
        }
        if (-not $Lock) { throw 'Timed out waiting for the local build counter.' }
        $Previous = 0L
        if ([IO.File]::Exists($Sequence)) {
            $Previous = Read-BuildNumber ([IO.File]::ReadAllText($Sequence).Trim()) 'Local build counter'
        }
        if ($Previous -eq [long]::MaxValue) { throw 'The local build counter cannot be incremented.' }
        $Number = $Previous + 1L
    } else {
        $Number = Read-BuildNumber ($env:FF_BUILD_NUMBER.Trim()) 'FF_BUILD_NUMBER'
    }

    $NumberText = $Number.ToString($Invariant)
    $Timestamp = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ss.fffZ', $Invariant)
    $Fields = [ordered]@{
        ProjectVersion = $ProjectVersion
        Version = "$ProjectVersion+$NumberText"
        CommitHash = $Commit
        ShortCommitHash = $ShortCommit
        Branch = $Branch
        BuildTimestampUtc = $Timestamp
        TargetName = $TargetName
        Platform = $TargetPlatform
        Configuration = $TargetConfiguration
        TargetType = $TargetType
    }
    $Lines = @('#pragma once', '', 'namespace FreezyForceBuildStamp', '{')
    foreach ($Field in $Fields.GetEnumerator()) {
        $Lines += ('    inline constexpr const TCHAR* {0} = {1};' -f $Field.Key, (Format-Text $Field.Value))
    }
    $Lines += "    inline constexpr int64 BuildNumber = $($NumberText)LL;"
    $Lines += ('    inline constexpr bool HasGitMetadata = {0};' -f ([bool]$Commit).ToString().ToLowerInvariant())
    $Lines += ('    inline constexpr bool HasTrackedChanges = {0};' -f $TrackedChanges.ToString().ToLowerInvariant())
    $Lines += '}'
    Write-AtomicText (Join-Path $StampDirectory 'FreezyForceBuildStamp.h') (($Lines -join "`n") + "`n")
    if ($Sequence) { Write-AtomicText $Sequence ($NumberText + "`n") }
    Write-Verbose "Freezy Force Build Info: $ProjectVersion+$NumberText ($TargetName $TargetPlatform $TargetConfiguration)"
} finally {
    if ($Lock) { $Lock.Dispose() }
}
