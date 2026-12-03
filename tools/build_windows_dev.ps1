#requires -Version 7.2

param(
    [Parameter(Mandatory)][string]$GodotExe,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-f]{40}$')][string]$ExpectedCommit,
    [Parameter(Mandatory)][string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
$engineVersion = '4.7.2.stable.official.ed1daf0bf'
$engineErrors = '^\s*(SCRIPT ERROR|ERROR):'
$projectRoot = Split-Path -Parent $PSScriptRoot
$GodotExe = (Resolve-Path -LiteralPath $GodotExe).Path
$outputRoot = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
$projectPrefix = $projectRoot + [IO.Path]::DirectorySeparatorChar
if ($outputRoot.TrimEnd('\', '/') -eq $projectRoot -or
    $outputRoot.StartsWith($projectPrefix, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Choose an output directory outside the source worktree.'
}
$artifactName = "NoWaste-Dev-$($ExpectedCommit.Substring(0, 12))-Windows"
$artifactPath = Join-Path $outputRoot "$artifactName.zip"
if (Test-Path -LiteralPath $artifactPath) {
    throw "Output already exists at $artifactPath. Choose a fresh output directory."
}

$buildRoot = Join-Path ([IO.Path]::GetTempPath()) ("nowaste-dev-" + [guid]::NewGuid())
Push-Location $projectRoot
try {
    $head = git rev-parse HEAD
    if ($LASTEXITCODE -ne 0 -or $head -cne $ExpectedCommit) {
        throw "Expected source $ExpectedCommit, found $head."
    }
    $changes = git status --porcelain --untracked-files=all
    if ($LASTEXITCODE -ne 0 -or $changes -or (Test-Path -LiteralPath '.godot')) {
        throw 'Build from a pristine worktree with no Godot import cache.'
    }

    git lfs fsck --objects --pointers $ExpectedCommit
    if ($LASTEXITCODE -ne 0) { throw 'Git LFS integrity check failed.' }
    $lfsFiles = git lfs ls-files --long
    if ($LASTEXITCODE -ne 0 -or -not $lfsFiles) { throw 'Expected Git LFS assets.' }
    foreach ($entry in $lfsFiles) {
        if ($entry -cnotmatch '^(?<oid>[a-f0-9]{64}) \* (?<path>.+)$') {
            throw "Unhydrated or unexpected Git LFS entry: $entry"
        }
        $assetHash = (Get-FileHash -LiteralPath $Matches.path -Algorithm SHA256).Hash
        if ($assetHash -ne $Matches.oid) {
            throw "Git LFS asset content differs from the committed pointer: $($Matches.path)"
        }
    }
    Write-Host "Source: $head with $(@($lfsFiles).Count) verified LFS assets."

    $actualVersion = (& $GodotExe --version | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or $actualVersion -cne $engineVersion) {
        throw "Expected Godot Standard $engineVersion, found $actualVersion."
    }
    $debugTemplate = Join-Path $env:APPDATA 'Godot/export_templates/4.7.2.stable/windows_debug_x86_64.exe'
    if (-not (Test-Path -LiteralPath $debugTemplate -PathType Leaf)) {
        throw "Install the matching official export templates. Missing $debugTemplate."
    }

    & "$PSScriptRoot/validate.ps1" -GodotExe $GodotExe

    $payload = Join-Path $buildRoot 'payload'
    New-Item -ItemType Directory -Path $payload -Force | Out-Null
    $exe = Join-Path $payload 'NoWaste.exe'
    $exportLog = Join-Path $buildRoot 'export.log'
    & $GodotExe --headless --path $projectRoot --export-debug 'Windows Dev' $exe 2>&1 |
        Tee-Object -FilePath $exportLog
    if ($LASTEXITCODE -ne 0 -or (Select-String -Path $exportLog -Pattern $engineErrors -Quiet)) {
        throw 'Godot reported an error during Windows debug export.'
    }
    foreach ($file in @('NoWaste.exe', 'NoWaste.pck')) {
        $exported = Get-Item -LiteralPath (Join-Path $payload $file)
        if ($exported.Length -le 0) { throw "Empty export output: $file" }
        Write-Host "$file $($exported.Length) bytes"
    }
    git diff HEAD --exit-code
    if ($LASTEXITCODE -ne 0) { throw 'Godot validation or export changed tracked source files.' }

    $workflow = 'Local Windows build using tools/build_windows_dev.ps1'
    $run = 'Local Windows build'
    if ($env:GITHUB_ACTIONS -eq 'true') {
        $workflow = "$env:GITHUB_WORKFLOW / Windows Dev Preview (.github/workflows/dev-windows-preview.yml)"
        $run = "$env:GITHUB_SERVER_URL/$env:GITHUB_REPOSITORY/actions/runs/$env:GITHUB_RUN_ID (attempt $env:GITHUB_RUN_ATTEMPT)"
    }
    @(
        'No Waste II Windows Dev Preview'
        "SHA: $head"
        "Engine: Godot Standard $actualVersion"
        "Build UTC: $([DateTime]::UtcNow.ToString('yyyy-MM-dd HH:mm:ss'))"
        "Workflow: $workflow"
        "Run: $run"
        'Target: Windows x86_64, debug preview, Forward+ / Direct3D 12 by default'
        'Gate 1 scope: Industrial Street walkthrough, day/night, graphics options and recycler exterior.'
        'Known limitations: Unsigned development build. Gate 1 excludes the playable recycling/economy loop. Renderer support and frame rate depend on the test machine.'
        'Launch: Extract the full ZIP and run NoWaste.exe with NoWaste.pck and all companion files beside it.'
    ) | Set-Content -LiteralPath (Join-Path $payload 'BUILD_INFO.txt') -Encoding utf8

    $zip = Join-Path $buildRoot "$artifactName.zip"
    Compress-Archive -Path (Join-Path $payload '*') -DestinationPath $zip
    $extracted = Join-Path $buildRoot 'extracted'
    Expand-Archive -LiteralPath $zip -DestinationPath $extracted

    $runtimeLog = Join-Path $buildRoot 'packaged-smoke.log'
    $launch = [Diagnostics.ProcessStartInfo]::new()
    $launch.FileName = Join-Path $extracted 'NoWaste.exe'
    $launch.WorkingDirectory = $extracted
    $launch.UseShellExecute = $false
    $launch.CreateNoWindow = $true
    $launch.Environment['APPDATA'] = Join-Path $buildRoot 'profile'
    foreach ($argument in @('--headless', '--quit-after', '60', '--log-file', $runtimeLog)) {
        $launch.ArgumentList.Add($argument)
    }
    $process = [Diagnostics.Process]::Start($launch)
    try {
        if (-not $process.WaitForExit(60000)) {
            $process.Kill()
            $process.WaitForExit()
            throw 'The extracted Windows executable did not finish its smoke run.'
        }
        if (Test-Path -LiteralPath $runtimeLog) { Get-Content -LiteralPath $runtimeLog }
        if ($process.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $runtimeLog) -or
            -not (Select-String -LiteralPath $runtimeLog -SimpleMatch "Godot Engine v$engineVersion" -Quiet) -or
            (Select-String -LiteralPath $runtimeLog -Pattern $engineErrors -Quiet)) {
            throw "The extracted Windows executable failed its smoke run (exit $($process.ExitCode))."
        }
    } finally {
        $process.Dispose()
    }
    Write-Host 'PASS: Launched NoWaste.exe from the extracted ZIP for 60 headless frames.'

    New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null
    Move-Item -LiteralPath $zip -Destination $artifactPath
    Write-Host "DEV_PREVIEW_ZIP=$artifactPath"
    Write-Host "DEV_PREVIEW_SHA256=$((Get-FileHash -LiteralPath $artifactPath -Algorithm SHA256).Hash.ToLowerInvariant())"
} finally {
    Pop-Location
    if (Test-Path -LiteralPath $buildRoot) {
        $resolvedBuild = (Resolve-Path -LiteralPath $buildRoot).Path
        $resolvedTemp = (Resolve-Path -LiteralPath ([IO.Path]::GetTempPath())).Path.TrimEnd('\', '/')
        if ((Split-Path -Parent $resolvedBuild) -eq $resolvedTemp -and
            (Split-Path -Leaf $resolvedBuild) -like 'nowaste-dev-*') {
            Remove-Item -LiteralPath $resolvedBuild -Recurse -Force
        }
    }
}
