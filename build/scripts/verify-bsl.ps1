# BSL check over the configuration dump with the bundled BSL Language Server.
# File based: metadata comes from SmartWareHouse\Configuration.xml, so it does not
# depend on the index held by the editor server.
# Exit code 0 - no errors, 1 - ERROR/BLOCKER/CRITICAL/MAJOR diagnostics found.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not (Test-Path (Join-Path $root 'SmartWareHouse\Configuration.xml'))) { $root = 'C:\repo\WMS' }

$java = 'C:\repo\DSH\.dsh-1c\home\profiles\node_modules\dsh-1c-bundle\vendor\java\bin\java.exe'
$jar = 'C:\repo\DSH\.dsh-1c\home\profiles\node_modules\dsh-1c-bundle\vendor\bsl-language-server\bsl-language-server-1.0.7-exec.jar'
$outDir = Join-Path $root 'build\bsl-report'
$reportPath = Join-Path $outDir 'bsl-json.json'

if (-not (Test-Path $java)) { Write-Error "java not found: $java"; exit 1 }
if (-not (Test-Path $jar)) { Write-Error "bsl-language-server not found: $jar"; exit 1 }

New-Item -ItemType Directory -Force $outDir | Out-Null
if (Test-Path $reportPath) { Remove-Item $reportPath -Force }

$previous = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
& $java -jar $jar analyze -s (Join-Path $root 'SmartWareHouse') -c (Join-Path $root '.bsl-language-server.json') -o $outDir -r json -q 2>$null | Out-Null
$ErrorActionPreference = $previous
if (-not (Test-Path $reportPath)) { Write-Error 'analyze report was not produced'; exit 1 }

$report = [System.IO.File]::ReadAllText($reportPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
$serious = @('ERROR', 'BLOCKER', 'CRITICAL', 'MAJOR')
$failed = New-Object System.Collections.ArrayList
$total = 0

foreach ($info in $report.fileinfos) {
    $total += $info.diagnostics.Count
    foreach ($d in $info.diagnostics) {
        if ($serious -contains $d.severity) {
            [void]$failed.Add(("{0}:{1} {2} {3}" -f $info.mdoRef, $d.range.start.line, $d.severity, $d.code))
        }
    }
}

if ($failed.Count -eq 0) {
    Write-Host "BSL OK: no errors, notes $total"
    exit 0
}

Write-Host "BSL FAIL: errors $($failed.Count), notes $total"
$failed | Select-Object -First 40 | ForEach-Object { Write-Host $_ }
exit 1
