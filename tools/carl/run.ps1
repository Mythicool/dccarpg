param(
    [ValidateSet('source','studio','pack','check','poses')][string]$Step='studio',
    [string]$Tag='draft', [string]$Views='front', [int]$Size=720, [int]$Samples=6,
    [switch]$Original, [switch]$Save, [switch]$Bake, [switch]$Compare,
    [string]$Test='models-check'
)
$ErrorActionPreference='Stop'
Set-Location -LiteralPath (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
if ($PWD.Drive.Name -eq 'C') { throw 'Use a non-system work drive.' }
$blender='C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
$godot='C:\Users\USER\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe'
$out="$PWD\build\carl"
$work="$PWD\tools\temp\carl"
$env:USERPROFILE="$work\user"
$env:HOME=$env:USERPROFILE
$env:HOMEDRIVE=$PWD.Drive.Name+':'
$env:HOMEPATH=$env:USERPROFILE.Substring(2)
$env:TEMP="$work\tmp"
$env:TMP=$env:TEMP
$env:TMPDIR=$env:TEMP
$env:APPDATA="$work\roaming"
$env:LOCALAPPDATA="$work\local"
$env:XDG_CACHE_HOME="$work\cache"
$env:BLENDER_USER_RESOURCES="$work\blender"
$env:BLENDER_USER_CONFIG="$work\blender\config"
$env:BLENDER_USER_SCRIPTS="$work\blender\scripts"
$env:CUDA_CACHE_PATH="$work\cuda"
$env:__GL_SHADER_DISK_CACHE='0'
$env:PYTHONDONTWRITEBYTECODE='1'
$env:PYTHONPYCACHEPREFIX="$work\cache\py"
$env:UV_CACHE_DIR="$work\cache\uv"
New-Item -ItemType Directory -Force -Path $out,$env:TEMP,$env:USERPROFILE,$env:APPDATA,$env:LOCALAPPDATA,$env:XDG_CACHE_HOME,$env:BLENDER_USER_CONFIG,$env:BLENDER_USER_SCRIPTS,$env:CUDA_CACHE_PATH | Out-Null
if ($Step -eq 'studio') {
    $argv=@('--background','--factory-startup','--disable-autoexec','--threads','6','--python-exit-code','1','--python',"$PSScriptRoot\studio.py",'--',$Tag,$Views,"$Size","$Samples")
    if($Original){$argv+='--original'}
    if($Compare){$argv+='--compare'}
    if($Save){$argv+='--save'}
    if($Bake){$argv+='--bake'}
    & $blender @argv
} else {
    $script="res://tools/carl/$Step.gd"
    if ($Step -eq 'check') { $script="res://tools/$Test.gd" }
    $log="$out\$Step-$Tag.log"
    $userArgs=@('--fresh')
    if ($Step -eq 'check' -and $Test -eq 'models-check') { $userArgs=@('carl_early','hero') }
    & $godot --headless --path . --log-file $log --script $script -- @userArgs
    if (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:|Parse Error' -Quiet) {throw "Check $log for errors."}
}
if ($LASTEXITCODE -ne 0) {throw "$Step failed ($LASTEXITCODE)"}
