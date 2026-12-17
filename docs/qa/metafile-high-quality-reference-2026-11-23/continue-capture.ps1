$ErrorActionPreference='Stop';$ProgressPreference='SilentlyContinue'
$source='\\Mac\Home\Desktop\git\jfk-solutions\tortoise-git-mac\docs\qa\metafile-high-quality-reference-2026-11-23'
$inputs='\\Mac\Home\Desktop\git\jfk-solutions\tortoise-git-mac\Tests\TurtleGitCoreTests\Fixtures\Metafile\Interpolation'
$work=Join-Path $env:TEMP ('TurtleGitHighQuality-'+[guid]::NewGuid().ToString())
$destination=Join-Path $source 'windows-capture'
if(Test-Path $destination){throw 'Refuse existing capture'}
New-Item -ItemType Directory -Path $work|Out-Null
$transferred=$false
try{
 Copy-Item (Join-Path $source 'HighQualityReference.cpp'),(Join-Path $source 'ContinueReference.cpp') $work
 Copy-Item -Recurse (Join-Path $source 'windows-capture-initial-original-failure\output') $work
 Copy-Item (Join-Path $source 'recovered-observations.json') (Join-Path $work 'output\observations.json')
 New-Item -ItemType Directory -Path (Join-Path $work 'original-inputs')|Out-Null
 foreach($mode in @(2,4,6,7)){Copy-Item (Join-Path $inputs ('refused-mode-'+$mode+'.emf')) (Join-Path $work 'original-inputs')}
 Set-Location $work
 $build='call "C:\Program Files\Microsoft Visual Studio\18\Professional\VC\Auxiliary\Build\vcvarsall.bat" arm64 && cl /nologo /std:c++17 /EHsc /W4 ContinueReference.cpp /Fe:ContinueReference.exe /link gdiplus.lib user32.lib gdi32.lib'
 & cmd.exe /d /c $build 2>&1|Out-File -Encoding utf8 compiler.txt
 if($LASTEXITCODE -ne 0){throw "Compile exited $LASTEXITCODE"}
 & .\ContinueReference.exe output original-inputs 2>&1|Out-File -Encoding utf8 execution.txt
 if($LASTEXITCODE -ne 0){throw "Capture exited $LASTEXITCODE"}
 $originals=Get-Content -Raw output/original-observations.json|ConvertFrom-Json
 if($originals.completedCaseCount -ne 8 -or $originals.cases.Count -ne 8){throw 'Incomplete original statuses'}
 $report=Get-Content -Raw output/observations.json|ConvertFrom-Json
 if($report.completedCaseCount -ne 480 -or $report.cases.Count -ne 480){throw 'Incomplete capture'}
 foreach($case in $report.cases){
  $width=32;$height=24;if($case.width){$width=$case.width;$height=$case.height}
  foreach($suffix in @('-natural.rgba','-picture.rgba')){if((Get-Item ('output/'+$case.name+$suffix)).Length -ne $width*$height*4){throw 'RGBA byte count'}}
  if($case.kind -eq 'api' -and (Get-Item ('output/'+$case.name+'-direct.rgba')).Length -ne 32*24*4){throw 'Direct byte count'}
 }
 [pscustomobject]@{architecture=$env:PROCESSOR_ARCHITECTURE;version=[Environment]::OSVersion.VersionString;build=$build;guestDirectory=$work;count=$report.completedCaseCount;originalStatuses=8;provenance="Continuation compiler/runtime observations are later than original480 pixel capture; original final runtime/exe ledger absent. Existing480 bytes copied without rerender.";startupVersion=2}|ConvertTo-Json|Set-Content -Encoding utf8 environment.json
 'Continuation compiler/exe/runtime hashes are new later observations. Original480 final ledger was absent; their transferred bytes are reused unchanged with original incomplete report retained.' | Set-Content -Encoding utf8 continuation-provenance.txt
 $runtimes=Get-Item "$env:WINDIR\System32\gdiplus.dll","$env:WINDIR\System32\gdi32.dll","$env:WINDIR\System32\win32u.dll"
 $runtimes|ForEach-Object{$_.VersionInfo|Select-Object FileName,FileVersion,ProductVersion}|ConvertTo-Json|Set-Content -Encoding utf8 runtime-versions.json
 $files=@(Get-ChildItem output -File)+@(Get-ChildItem original-inputs -File)+@(Get-Item HighQualityReference.cpp,ContinueReference.cpp,ContinueReference.exe,ContinueReference.obj,compiler.txt,execution.txt,environment.json,runtime-versions.json,continuation-provenance.txt)+@($runtimes)
 $files|Get-FileHash -Algorithm SHA256|Select-Object Path,Hash|ConvertTo-Json -Depth 3|Set-Content -Encoding utf8 sha256.json
 if((Get-ChildItem output -File|Measure-Object Length -Sum).Sum -gt 32MB){throw 'Output budget exceeded'}
}catch{
 ($_|Out-String)|Set-Content -Encoding utf8 (Join-Path $work 'failure.txt')
}finally{
 # All compiler/executable invocations above are synchronous; no launched GUI apps.
 New-Item -ItemType Directory -Path $destination|Out-Null
 Get-ChildItem $work|Where-Object {$_.Extension -notin @('.exe','.obj')}|Copy-Item -Recurse -Destination $destination
 foreach($file in Get-ChildItem $work -Recurse -File|Where-Object {$_.Extension -notin @('.exe','.obj')}){
  $relative=$file.FullName.Substring($work.Length+1);$target=Join-Path $destination $relative
  if((Get-FileHash $file.FullName -Algorithm SHA256).Hash -ne (Get-FileHash $target -Algorithm SHA256).Hash){throw ('Transfer mismatch '+$relative)}
 }
 $transferred=$true
 Set-Location $env:TEMP
 if($transferred){Remove-Item -Recurse -Force $work}
}
if(Test-Path (Join-Path $destination 'failure.txt')){throw (Get-Content -Raw (Join-Path $destination 'failure.txt'))}
Write-Output ('CAPTURE: '+$destination+'; verified transfer; guest scratch removed')
