$ErrorActionPreference='Stop';$ProgressPreference='SilentlyContinue'
$source='\\Mac\Home\Desktop\git\jfk-solutions\tortoise-git-mac\docs\qa\metafile-high-quality-reference-2026-11-23\biased-affine-calibration'
$work=Join-Path $env:TEMP ('TurtleGitBiasedKernel-'+[guid]::NewGuid().ToString())
$destination=Join-Path $source 'windows-capture'
if(Test-Path $destination){throw 'Refuse existing affine calibration capture'}
New-Item -ItemType Directory -Path $work|Out-Null
$transferred=$false
try{
 Copy-Item (Join-Path $source 'BiasedKernelReference.cpp'),(Join-Path $source 'capture-biased-kernel.ps1') $work
 Copy-Item (Join-Path (Split-Path $source) 'HighQualityReference.cpp') $work
 Set-Location $work
 $build='call "C:\Program Files\Microsoft Visual Studio\18\Professional\VC\Auxiliary\Build\vcvarsall.bat" arm64 && cl /nologo /std:c++17 /EHsc /W4 BiasedKernelReference.cpp /Fe:BiasedKernelReference.exe /link gdiplus.lib user32.lib gdi32.lib'
 & cmd.exe /d /c $build 2>&1|Out-File -Encoding utf8 compiler.txt
 if($LASTEXITCODE -ne 0){throw "Calibration compile exited $LASTEXITCODE"}
 & .\BiasedKernelReference.exe output 2>&1|Out-File -Encoding utf8 execution.txt
 if($LASTEXITCODE -ne 0){throw "Calibration capture exited $LASTEXITCODE"}
 $report=Get-Content -Raw output/biased-calibration-observations.json|ConvertFrom-Json
 if($report.requestedCaseCount -ne 48 -or $report.completedCaseCount -ne 48 -or $report.cases.Count -ne 48){throw 'Incomplete affine calibration cohort'}
 if(@($report.cases|Where-Object {$_.kind -eq 'api'}).Count -ne 24 -or @($report.cases|Where-Object {$_.kind -eq 'raw'}).Count -ne 24){throw 'Calibration API/raw inventory changed'}
 foreach($case in $report.cases){
  foreach($suffix in @('-natural.rgba','-picture.rgba')){if((Get-Item ('output/'+$case.name+$suffix)).Length -ne 64*64*4){throw 'Calibration RGBA byte count'}}
  if($case.kind -eq 'api' -and (Get-Item ('output/'+$case.name+'-direct.rgba')).Length -ne 64*64*4){throw 'Calibration direct byte count'}
  if($case.kind -eq 'raw' -and ($case.propertyCount -ne 1 -or $case.changedBytes -ne 1)){throw 'Calibration raw property mutation count'}
 }
 [pscustomobject]@{architecture=$env:PROCESSOR_ARCHITECTURE;version=[Environment]::OSVersion.VersionString;executionIdentity=[Security.Principal.WindowsIdentity]::GetCurrent().Name;build=$build;guestDirectory=$work;count=$report.completedCaseCount;startupVersion=2;scope='48 additive biased affine/axis observations; original captures not rerendered'}|ConvertTo-Json|Set-Content -Encoding utf8 environment.json
 $runtimes=Get-Item "$env:WINDIR\System32\gdiplus.dll","$env:WINDIR\System32\gdi32.dll","$env:WINDIR\System32\win32u.dll"
 $runtimes|ForEach-Object{$_.VersionInfo|Select-Object FileName,FileVersion,ProductVersion}|ConvertTo-Json|Set-Content -Encoding utf8 runtime-versions.json
 $files=@(Get-ChildItem output -File)+@(Get-Item BiasedKernelReference.cpp,HighQualityReference.cpp,capture-biased-kernel.ps1,BiasedKernelReference.exe,BiasedKernelReference.obj,compiler.txt,execution.txt,environment.json,runtime-versions.json)+@($runtimes)
 $files|Get-FileHash -Algorithm SHA256|Select-Object Path,Hash|ConvertTo-Json -Depth 3|Set-Content -Encoding utf8 sha256.json
 if((Get-ChildItem output -File|Measure-Object Length -Sum).Sum -gt 8MB){throw 'Calibration output budget exceeded'}
}catch{
 ($_|Out-String)|Set-Content -Encoding utf8 (Join-Path $work 'failure.txt')
}finally{
 # Synchronous compiler/observer; preserve failure receipts before owned cleanup.
 New-Item -ItemType Directory -Path $destination|Out-Null
 Get-ChildItem $work|Where-Object {$_.Extension -notin @('.exe','.obj')}|Copy-Item -Recurse -Destination $destination
 foreach($file in Get-ChildItem $work -Recurse -File|Where-Object {$_.Extension -notin @('.exe','.obj')}){
  $relative=$file.FullName.Substring($work.Length+1);$target=Join-Path $destination $relative
  if((Get-FileHash $file.FullName -Algorithm SHA256).Hash -ne (Get-FileHash $target -Algorithm SHA256).Hash){throw ('Calibration transfer mismatch '+$relative)}
 }
 $transferred=$true
 Set-Location $env:TEMP
 if($transferred){Remove-Item -Recurse -Force $work}
}
if(Test-Path (Join-Path $destination 'failure.txt')){throw (Get-Content -Raw (Join-Path $destination 'failure.txt'))}
Write-Output ('BIASED CALIBRATION: '+$destination+'; exactly48 observations; verified transfer; owned guest scratch removed')
