param([switch]$Preview,[switch]$Export,[string]$ResumeAt='')
$ErrorActionPreference='Stop'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$engine = 'C:\Users\USER\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe'
$env:TEMP="$PWD\tools\temp"
$env:TMP=$env:TEMP
$env:APPDATA="$PWD\tools\user"
$env:LOCALAPPDATA="$PWD\tools\user\local"
$env:XDG_CACHE_HOME=$env:TEMP
$env:__GL_SHADER_DISK_CACHE='0'
New-Item -ItemType Directory -Path $env:TEMP,$env:APPDATA,$env:LOCALAPPDATA,"$PWD\build" -Force | Out-Null
function Invoke-GameCheck([string]$label,[string[]]$arguments) {
    if ($script:ResumeAt) {
        if ($script:ResumeAt -ne $label) { return }
        $script:ResumeAt=''
    }
    $log="$PWD\build\$label.log"
    & $engine --path . --log-file $log @arguments
    if ($LASTEXITCODE -ne 0) { throw "$label returned exit code $LASTEXITCODE" }
    if (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:|Parse Error' -Quiet) { throw "Check $log for errors." }
}
Invoke-GameCheck 'import' @('--headless','--import')
Invoke-GameCheck 'idle' @('--headless','--quit-after','300','--','--fresh')
Invoke-GameCheck 'playtest' @('--headless','--script','res://tools/playtest.gd','--','--fresh')
Invoke-GameCheck 'from-23' @('--headless','--script','res://tools/playtest.gd','--','--fresh','--from-23')
Invoke-GameCheck 'regression' @('--headless','--script','res://tools/regression.gd','--','--fresh')
Invoke-GameCheck 'east-test' @('--headless','--script','res://tools/east-test.gd','--','--fresh')
Invoke-GameCheck 'training-test' @('--headless','--script','res://tools/training-test.gd','--','--fresh')
Invoke-GameCheck 'borough-test' @('--headless','--script','res://tools/borough-test.gd','--','--fresh')
Invoke-GameCheck 'second-test' @('--headless','--script','res://tools/second-test.gd','--','--fresh')
Invoke-GameCheck 'revup-test' @('--headless','--script','res://tools/revup-test.gd','--','--fresh')
Invoke-GameCheck 'piper-test' @('--headless','--script','res://tools/piper-test.gd','--','--fresh')
Invoke-GameCheck 'raid-input' @('--headless','--script','res://tools/raid-input.gd','--','--fresh')
Invoke-GameCheck 'flight-input' @('--headless','--script','res://tools/flight-input.gd','--','--fresh')
Invoke-GameCheck 'flight-paths' @('--headless','--script','res://tools/flight-paths.gd','--','--fresh')
Invoke-GameCheck 'flight-test' @('--headless','--script','res://tools/flight-test.gd','--','--fresh')
Invoke-GameCheck 'tow-check' @('--headless','--script','res://tools/tow-check.gd','--','--fresh')
Invoke-GameCheck 'gravity-check' @('--headless','--script','res://tools/gravity-check.gd','--','--fresh')
Invoke-GameCheck 'sink-check' @('--headless','--script','res://tools/sink-check.gd','--','--fresh')
Invoke-GameCheck 'escape-test' @('--headless','--script','res://tools/escape-test.gd','--','--fresh')
Invoke-GameCheck 'v11-migrate' @('--headless','--script','res://tools/v11-migrate.gd','--','--fresh')
Invoke-GameCheck 'galley-check' @('--headless','--script','res://tools/galley-check.gd','--','--fresh')
Invoke-GameCheck 'outrider-check' @('--headless','--script','res://tools/outrider-check.gd','--','--fresh')
Invoke-GameCheck 'column-check' @('--headless','--script','res://tools/column-check.gd','--','--fresh')
Invoke-GameCheck 'farewell-test' @('--headless','--script','res://tools/farewell-test.gd','--','--fresh')
Invoke-GameCheck 'farewell-mouse' @('--headless','--script','res://tools/farewell-mouse.gd','--','--fresh')
if ($Preview) {
    Invoke-GameCheck 'front-test' @('--resolution','1440x810','--script','res://tools/front-test.gd','--','--fresh')
    Invoke-GameCheck 'screenshots' @('--resolution','1440x810','--script','res://tools/preview.gd','--','--fresh')
    Invoke-GameCheck 'east-preview' @('--resolution','1440x810','--script','res://tools/east-preview.gd','--','--fresh')
    Invoke-GameCheck 'training-preview' @('--resolution','1440x810','--script','res://tools/training-test.gd','--','--fresh')
    Invoke-GameCheck 'borough-preview' @('--resolution','1440x810','--script','res://tools/borough-test.gd','--','--fresh')
    Invoke-GameCheck 'second-preview' @('--resolution','1440x810','--script','res://tools/second-test.gd','--','--fresh')
    Invoke-GameCheck 'revup-preview' @('--resolution','1440x810','--script','res://tools/revup-test.gd','--','--fresh')
    Invoke-GameCheck 'piper-preview' @('--resolution','1440x810','--script','res://tools/piper-test.gd','--','--fresh')
    Invoke-GameCheck 'flight-preview' @('--resolution','1440x810','--script','res://tools/flight-test.gd','--','--fresh')
    Invoke-GameCheck 'escape-preview' @('--resolution','1440x810','--script','res://tools/escape-test.gd','--','--fresh')
    Invoke-GameCheck 'farewell-preview' @('--resolution','1440x810','--script','res://tools/farewell-test.gd','--','--fresh')
}
if ($ResumeAt) { throw "Unknown or disabled test: $ResumeAt" }
if ($Export) {
    $target = "$env:APPDATA\Godot\export_templates\4.7.2.stable"
    if (-not (Test-Path -LiteralPath "$target\windows_release_x86_64.exe")) {
        New-Item -ItemType Directory -Force -Path $target | Out-Null
        $installed = "$HOME\AppData\Roaming\Godot\export_templates\4.7.2.stable"
        Copy-Item -LiteralPath "$installed\windows_release_x86_64.exe","$installed\version.txt" -Destination $target
    }
    Invoke-GameCheck 'export' @('--headless','--export-release','Windows Desktop','build/DungeonCrawlerCarl-v11.exe')
    $release = Resolve-Path -LiteralPath 'build\DungeonCrawlerCarl-v11.exe'
    $check = Start-Process -FilePath $release.Path -WindowStyle Hidden -Wait -PassThru -ArgumentList '--headless --log-file release-test.log --quit-after 90 -- --fresh' -WorkingDirectory "$PWD\build"
    if ($check.ExitCode -ne 0 -or (Select-String -LiteralPath build/release-test.log -Pattern 'SCRIPT ERROR|^ERROR:|Parse Error' -Quiet)) { throw 'Release smoke check failed.' }
    # Test the embedded scripts with a real save. The portable release uses its own folder.
    $probe = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ("release-"+[guid]::NewGuid().ToString("N")))
    $probeExe = Join-Path $probe.FullName 'restore.exe'
    try {
        Copy-Item -LiteralPath $release.Path -Destination $probeExe
        Copy-Item -LiteralPath "$env:TEMP\farewell-test-checks.json" -Destination (Join-Path $probe.FullName 'first_floor_v11.json')
        $resume = Start-Process -FilePath $probeExe -WindowStyle Hidden -Wait -PassThru -ArgumentList '--headless --log-file resume.log --quit-after 60 -- --check-restore' -WorkingDirectory $probe.FullName
        Copy-Item -LiteralPath (Join-Path $probe.FullName 'resume.log') -Destination 'build/release-restore.log'
        if ($resume.ExitCode -ne 0 -or (Select-String -LiteralPath build/release-restore.log -Pattern 'SCRIPT ERROR|^ERROR:|Parse Error' -Quiet) -or
            -not (Select-String -LiteralPath build/release-restore.log -Pattern 'RESTORED stage=9 panel=cold_open level=11' -Quiet)) { throw 'Release restore check failed.' }
    } finally {
        if (Test-Path -LiteralPath $probeExe) { Remove-Item -LiteralPath $probeExe }
    }
    Get-Item -LiteralPath $release.Path | Select-Object FullName,Length
}
