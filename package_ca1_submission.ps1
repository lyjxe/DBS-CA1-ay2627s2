param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[\p{L}\p{N}_-]+$')]
    [string]$ModuleClass,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[\p{L}\p{N}_-]+$')]
    [string]$StudentId,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[\p{L}\p{N}_-]+$')]
    [string]$StudentName,

    [Parameter(Mandatory = $true)]
    [string]$ReportPdf,

    [Parameter(Mandatory = $true)]
    [string]$DeclarationForm,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path -LiteralPath $PSScriptRoot).Path
$report = Get-Item -LiteralPath $ReportPdf
$declaration = Get-Item -LiteralPath $DeclarationForm
$databaseBackup = Join-Path $repoRoot 'ecommerce/ecommerce_db_backup.sql'

if ($report.Extension -ine '.pdf') {
    throw 'ReportPdf must point to the completed report PDF.'
}
if ($declaration.Extension -notin @('.doc', '.docx')) {
    throw 'DeclarationForm must point to the Word declaration form.'
}
if (!(Test-Path -LiteralPath $databaseBackup -PathType Leaf)) {
    throw "Database backup not found: $databaseBackup"
}

$gitStatus = & git -C $repoRoot status --porcelain
if ($LASTEXITCODE -ne 0) {
    throw 'Could not read Git status.'
}
if ($gitStatus) {
    throw 'Commit or discard repository changes before packaging so the source ZIP matches the pushed code.'
}
$upstreamRef = & git -C $repoRoot rev-parse --abbrev-ref --symbolic-full-name '@{upstream}'
if ($LASTEXITCODE -ne 0 -or !$upstreamRef) {
    throw 'The current branch needs an upstream tracking branch before packaging.'
}
$branchDistance = & git -C $repoRoot rev-list --left-right --count "$upstreamRef...HEAD"
if ($LASTEXITCODE -ne 0) {
    throw 'Could not compare the current branch with its upstream.'
}
$distanceParts = @($branchDistance.Trim() -split '\s+')
if ($distanceParts.Count -ne 2 -or $distanceParts[0] -ne '0' -or $distanceParts[1] -ne '0') {
    throw "Push and synchronize the current branch with $upstreamRef before packaging."
}

$outputRoot = [System.IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null
$codeZip = Join-Path $outputRoot "${StudentName}_Code.zip"
$databaseZip = Join-Path $outputRoot "${StudentName}_Db.zip"
$combinedZip = Join-Path $outputRoot "${ModuleClass}-${StudentId}-${StudentName}_CA1.zip"
$reportZipName = "${StudentName}_CA1Report.pdf"

foreach ($path in @($codeZip, $databaseZip, $combinedZip)) {
    if (Test-Path -LiteralPath $path) {
        throw "Output already exists; choose a new output directory or move the existing file: $path"
    }
}

$stagingRoot = Join-Path ([System.IO.Path]::GetTempPath()) "ca1_submission_$([guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Path $stagingRoot | Out-Null

try {
    $databaseStage = Join-Path $stagingRoot 'database'
    $finalStage = Join-Path $stagingRoot 'final'
    $stagedCodeZip = Join-Path $stagingRoot "${StudentName}_Code.zip"
    $stagedDatabaseZip = Join-Path $stagingRoot "${StudentName}_Db.zip"
    $stagedCombinedZip = Join-Path $stagingRoot "${ModuleClass}-${StudentId}-${StudentName}_CA1.zip"
    New-Item -ItemType Directory -Path $databaseStage, $finalStage | Out-Null
    Copy-Item -LiteralPath $databaseBackup -Destination (Join-Path $databaseStage 'ecommerce_db_backup.sql')
    Copy-Item -LiteralPath $report.FullName -Destination (Join-Path $finalStage $reportZipName)
    Copy-Item -LiteralPath $declaration.FullName -Destination $finalStage

    & git -C $repoRoot archive --format=zip "--output=$stagedCodeZip" HEAD
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not create the source code ZIP from the committed repository.'
    }
    Compress-Archive -Path (Join-Path $databaseStage '*') -DestinationPath $stagedDatabaseZip -CompressionLevel Optimal
    Copy-Item -LiteralPath $stagedCodeZip -Destination $finalStage
    Copy-Item -LiteralPath $stagedDatabaseZip -Destination $finalStage
    Compress-Archive -Path (Join-Path $finalStage '*') -DestinationPath $stagedCombinedZip -CompressionLevel Optimal

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $sourceArchive = [System.IO.Compression.ZipFile]::OpenRead($stagedCodeZip)
    try {
        $hasNodeModules = $sourceArchive.Entries | Where-Object {
            $_.FullName -match '(^|/)node_modules/'
        } | Select-Object -First 1
        if ($hasNodeModules) {
            throw 'The source ZIP unexpectedly contains node_modules.'
        }
    }
    finally {
        $sourceArchive.Dispose()
    }

    Move-Item -LiteralPath $stagedCodeZip -Destination $codeZip
    Move-Item -LiteralPath $stagedDatabaseZip -Destination $databaseZip
    Move-Item -LiteralPath $stagedCombinedZip -Destination $combinedZip
    Write-Output "Created $codeZip"
    Write-Output "Created $databaseZip"
    Write-Output "Created $combinedZip"
}
finally {
    $tempRoot = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath()).TrimEnd([System.IO.Path]::DirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar
    $stagingFullPath = [System.IO.Path]::GetFullPath($stagingRoot)
    if ($stagingFullPath.StartsWith($tempRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        Remove-Item -LiteralPath $stagingFullPath -Recurse -Force
    }
}
