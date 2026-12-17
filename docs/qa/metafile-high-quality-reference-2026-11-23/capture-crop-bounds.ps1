$ErrorActionPreference='Stop';$ProgressPreference='SilentlyContinue'
$source='\\Mac\Home\Desktop\git\jfk-solutions\tortoise-git-mac\docs\qa\metafile-high-quality-reference-2026-11-23'
$destination=Join-Path $source 'crop-bounds-capture'
if(Test-Path $destination){throw 'Refuse existing crop-bound capture'}
$work=Join-Path $env:TEMP ('TurtleGitCropBounds-'+[guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $work|Out-Null
$transferred=$false
try{
 Copy-Item (Join-Path $source 'HighQualityReference.cpp'),(Join-Path $source 'CropBoundsReference.cpp'),(Join-Path $source 'capture-crop-bounds.ps1') $work
 Set-Location $work
 $build='call "C:\Program Files\Microsoft Visual Studio\18\Professional\VC\Auxiliary\Build\vcvarsall.bat" arm64 && cl /nologo /std:c++17 /EHsc /W4 CropBoundsReference.cpp /Fe:CropBoundsReference.exe /link gdiplus.lib user32.lib gdi32.lib'
 & cmd.exe /d /c $build 2>&1|Out-File -Encoding utf8 compiler.txt
 if($LASTEXITCODE -ne 0){throw "Crop compile exited $LASTEXITCODE"}
 & .\CropBoundsReference.exe output 2>&1|Out-File -Encoding utf8 execution.txt
 if($LASTEXITCODE -ne 0){throw "Crop capture exited $LASTEXITCODE"}
 $report=Get-Content -Raw output/crop-observations.json|ConvertFrom-Json
 if($report.requestedCaseCount -ne 36 -or $report.completedCaseCount -ne 36 -or $report.cases.Count -ne 36){throw 'Incomplete crop-bound capture'}
 foreach($case in $report.cases){
  foreach($suffix in @('-natural.rgba','-picture.rgba')){if((Get-Item ('output/'+$case.name+$suffix)).Length -ne 32*24*4){throw 'Crop RGBA byte count'}}
  if($case.kind -eq 'api' -and (Get-Item ('output/'+$case.name+'-direct.rgba')).Length -ne 32*24*4){throw 'Crop direct byte count'}
  if($case.kind -eq 'raw' -and ($case.propertyCount -ne 1 -or $case.changedBytes -ne $(if($case.mode -eq 7){0}else{1}))){throw 'Crop raw property mutation count'}
 }
 [pscustomobject]@{architecture=$env:PROCESSOR_ARCHITECTURE;version=[Environment]::OSVersion.VersionString;build=$build;guestDirectory=$work;count=$report.completedCaseCount;startupVersion=2;scope='Additive crop-bound witness; original480 never rerendered'}|ConvertTo-Json|Set-Content -Encoding utf8 environment.json
 $runtimes=Get-Item "$env:WINDIR\System32\gdiplus.dll","$env:WINDIR\System32\gdi32.dll","$env:WINDIR\System32\win32u.dll"
 $runtimes|ForEach-Object{$_.VersionInfo|Select-Object FileName,FileVersion,ProductVersion}|ConvertTo-Json|Set-Content -Encoding utf8 runtime-versions.json
 $files=@(Get-ChildItem output -File)+@(Get-Item HighQualityReference.cpp,CropBoundsReference.cpp,capture-crop-bounds.ps1,CropBoundsReference.exe,CropBoundsReference.obj,compiler.txt,execution.txt,environment.json,runtime-versions.json)+@($runtimes)
 $files|Get-FileHash -Algorithm SHA256|Select-Object Path,Hash|ConvertTo-Json -Depth 3|Set-Content -Encoding utf8 sha256.json
 if((Get-ChildItem output -File|Measure-Object Length -Sum).Sum -gt 4MB){throw 'Crop output budget exceeded'}
}catch{
 ($_|Out-String)|Set-Content -Encoding utf8 (Join-Path $work 'failure.txt')
}finally{
 # All launched compiler/observer processes are synchronous and own no GUI.
 New-Item -ItemType Directory -Path $destination|Out-Null
 Get-ChildItem $work|Where-Object {$_.Extension -notin @('.exe','.obj')}|Copy-Item -Recurse -Destination $destination
 foreach($file in Get-ChildItem $work -Recurse -File|Where-Object {$_.Extension -notin @('.exe','.obj')}){
  $relative=$file.FullName.Substring($work.Length+1);$target=Join-Path $destination $relative
  if((Get-FileHash $file.FullName -Algorithm SHA256).Hash -ne (Get-FileHash $target -Algorithm SHA256).Hash){throw ('Crop transfer mismatch '+$relative)}
 }
 $transferred=$true
 Set-Location $env:TEMP
 if($transferred){Remove-Item -Recurse -Force $work}
}
if(Test-Path (Join-Path $destination 'failure.txt')){throw (Get-Content -Raw (Join-Path $destination 'failure.txt'))}
Write-Output ('CROP CAPTURE: '+$destination+'; exactly36 observations; verified transfer; owned guest scratch removed')
