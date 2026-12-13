$root=git -C $PSScriptRoot rev-parse --show-toplevel
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
Push-Location -LiteralPath $root
try {
$runDir=New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ('F06-closure-' + [guid]::NewGuid().ToString('N')))
$h='research/testing/F06-foundation-harness/f06'
$names=[regex]::Match((Get-Content -Raw "$h/run.sh"),'(?ms)^SOURCES=\(\s*(.*?)^\)').Groups[1].Value.Trim() -split '\s+'
$sources=@($names | ForEach-Object {Join-Path $root "ios/StudyForge/StudyForge/Core/Planning/$_"})
$main=Join-Path $runDir.FullName 'main.swift'
Copy-Item -LiteralPath "$h/F06Checks.swift" -Destination $main
$exe=Join-Path $runDir.FullName 'f06checks.exe'
swiftc -o $exe @sources (Join-Path $root "$h/AppErrorStub.swift") $main
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
& $exe | Tee-Object -FilePath (Join-Path $runDir.FullName 'result.txt') | Select-String 'FAIL|F06 CHECK RESULT'
$testExit=$LASTEXITCODE
"Harness exit $testExit
} finally { Pop-Location }"
"Scratch $($runDir.FullName)"
exit $testExit
