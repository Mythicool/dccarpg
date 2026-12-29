param(
    [ValidateSet('source','studio','pack','poses','check','inspect','sheet','validate','render','export','encode')][string]$Step='studio',
    [ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Tag='review',
    [string]$Views='turn',[int]$Size=640,[int]$Samples=4,[int]$Threads=6,
    [ValidateRange(0,2)][float]$Density=1.0,
    [switch]$Original,[switch]$Save,[switch]$Bake,[switch]$Compare,[switch]$Preview,[switch]$Cuda,
    [string]$Test='models-check',[string]$Pose='beauty',[int]$Columns=3
)
$ErrorActionPreference='Stop'
Set-Location -LiteralPath (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
if($PWD.Drive.Name -ne 'F'){throw 'Run the Donut studio on the project drive F.'}
$blender='C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
$godot='C:\Users\USER\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe'
$out="$PWD\build\donut"
$work="$PWD\tools\temp\donut"
$env:USERPROFILE="$work\user"
$env:HOME=$env:USERPROFILE
$env:HOMEDRIVE='F:'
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
$env:OPTIX_CACHE_PATH="$work\optix"
$env:BLENDER_USER_CACHE="$work\cache\blender"
$env:__GL_SHADER_DISK_CACHE='0'
$env:PYTHONDONTWRITEBYTECODE='1'
$env:PYTHONPYCACHEPREFIX="$work\cache\py"
$env:UV_CACHE_DIR="$work\cache\uv"
New-Item -ItemType Directory -Force -Path $out,$env:TEMP,$env:USERPROFILE,$env:APPDATA,$env:LOCALAPPDATA,$env:XDG_CACHE_HOME,$env:BLENDER_USER_CONFIG,$env:BLENDER_USER_SCRIPTS,$env:CUDA_CACHE_PATH | Out-Null
if ($Step -eq 'encode') {
    $ffmpeg = (Get-Command ffmpeg.exe -ErrorAction Stop).Source
    & $ffmpeg -hide_banner -loglevel error -framerate 24 -start_number 0 -i "$out\$Tag-frames\%04d.png" -an -c:v libx264 -preset veryfast -threads 3 -crf 15 -pix_fmt yuv420p -movflags +faststart -y "$out\$Tag.mp4"
} elseif ($Step -in 'source','pack','poses','check') {
    $script="res://tools/donut/$Step.gd"
    if ($Step -eq 'check') { $script="res://tools/$Test.gd" }
    $log="$out\$Step-$Tag.log"
    $userArgs=@('--fresh')
    if ($Step -eq 'check' -and $Test -eq 'models-check') { $userArgs=@('donut_early','donut','carl_early') }
    $mode=@('--headless')
    if ($Preview){
        $userArgs+='--preview'
        if($Step -eq 'check' -and $Test -in 'donut/live','donut/orbit'){
            $dimensions = if ($Test -eq 'donut/live') { '1440x900' } else { '1280x960' }
            $mode=@('--rendering-method','gl_compatibility','--resolution',$dimensions)
            $userArgs+=$Tag
        }
    }
    & $godot @mode --path . --log-file $log --script $script -- @userArgs
    if (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:|Parse Error' -Quiet) {throw "Check $log for errors."}
} else {
    $argv=@('--background','--factory-startup','--disable-autoexec','--threads',"$Threads",'--python-exit-code','1')
    if ($Step -in 'render','validate','export') { $argv+="$PWD\models\Donut.blend" }
    $entry=if ($Step -in 'inspect','sheet') { $Step } else { 'studio' }
    $argv+=@('--python',"$PSScriptRoot\$entry.py",'--',$Tag,$Views,"$Size","$Samples",$Density.ToString([globalization.cultureinfo]::InvariantCulture),$Pose,$Step)
    if ($Original){$argv+='--original'}
    if ($Save){$argv+='--save'}
    if ($Bake){$argv+='--bake'}
    if ($Compare){$argv+='--compare'}
    if ($Preview){$argv+='--preview'}
    if ($Cuda){$argv+='--cuda'}
    if ($Step -eq 'sheet'){ $argv+="$Columns" }
    & $blender @argv
}
if($LASTEXITCODE -ne 0){throw "$Step failed ($LASTEXITCODE)"}
