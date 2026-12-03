param(
    [string]$GodotExe = $(if ($env:GODOT_EXE) { $env:GODOT_EXE } else { 'godot' })
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot

if (-not (Test-Path (Join-Path $projectRoot 'project.godot'))) {
    throw "project.godot not found at $projectRoot. Run this from the real Godot repository."
}

Write-Host "Validating NoWaste at $projectRoot"
Write-Host "Godot executable: $GodotExe"

Push-Location $projectRoot
try {
    $versionOutput = (& $GodotExe --version | Out-String).Trim()
    if ($LASTEXITCODE -ne 0) { throw 'Godot version check failed.' }
    Write-Host "Godot version: $versionOutput"
    if (-not $versionOutput.StartsWith('4.7.2')) {
        throw "Expected Godot 4.7.2, got: $versionOutput"
    }

    & $GodotExe --headless --path . --import 2>&1 | Tee-Object -FilePath 'godot-import.log'
    if ($LASTEXITCODE -ne 0) { throw 'Godot import returned nonzero exit code.' }
    if (Select-String -Path 'godot-import.log' -Pattern 'SCRIPT ERROR:', '^ERROR:' -Quiet) {
        throw 'Godot import reported script or engine errors; inspect godot-import.log.'
    }

    & $GodotExe --headless --path . --script 'res://tests/smoke.gd' 2>&1 | Tee-Object -FilePath 'godot-smoke.log'
    if ($LASTEXITCODE -ne 0) { throw 'Godot smoke test returned nonzero exit code.' }
    if (Select-String -Path 'godot-smoke.log' -Pattern 'SCRIPT ERROR:', '^ERROR:', 'NOWASTE_SMOKE_FAIL:' -Quiet) {
        throw 'Godot smoke test reported errors; inspect godot-smoke.log.'
    }
    if (-not (Select-String -Path 'godot-smoke.log' -Pattern 'NOWASTE_SMOKE_OK:' -Quiet)) {
        throw 'Godot smoke test did not report its success marker.'
    }


    & $GodotExe --headless --path . --script 'res://tests/blockout_routes.gd' 2>&1 | Tee-Object -FilePath 'godot-blockout.log'
    if ($LASTEXITCODE -ne 0) { throw 'Blockout route validation returned nonzero exit code.' }
    if (Select-String -Path 'godot-blockout.log' -Pattern 'SCRIPT ERROR:', '^ERROR:', 'NOWASTE_BLOCKOUT_FAIL:' -Quiet) {
        throw 'Blockout validation reported engine errors; inspect godot-blockout.log.'
    }
    if (-not (Select-String -Path 'godot-blockout.log' -Pattern 'NOWASTE_BLOCKOUT_OK:' -Quiet)) {
        throw 'Blockout validation did not report its success marker.'
    }

    & $GodotExe --headless --path . --script 'res://tests/graphics_settings.gd' 2>&1 | Tee-Object -FilePath 'godot-graphics.log'
    if ($LASTEXITCODE -ne 0) { throw 'Graphics settings regression tests returned nonzero exit code.' }
    if (Select-String -Path 'godot-graphics.log' -Pattern 'SCRIPT ERROR:', '^ERROR:', 'NOWASTE_GRAPHICS_FAIL:' -Quiet) {
        throw 'Graphics settings tests reported errors; inspect godot-graphics.log.'
    }
    if (-not (Select-String -Path 'godot-graphics.log' -Pattern 'NOWASTE_GRAPHICS_OK:' -Quiet)) {
        throw 'Graphics settings tests did not report their success marker.'
    }

    Write-Host 'PASS: Fresh import, main-scene smoke test, blockout routes and graphics settings.' -ForegroundColor Green
} finally {
    Pop-Location
}
