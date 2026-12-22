#Requires -Version 5.1
# No OS-mutating entry point is called. Standalone copies have no modules,
# and the workflow functions run in fresh child processes with stubs only.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$exe = (Get-Process -Id $PID).Path
$scratch = Join-Path ([IO.Path]::GetTempPath()) "merlin-synthetic-$([guid]::NewGuid())"
$null = New-Item -ItemType Directory -Path $scratch
function Assert-True($ok, [string]$message) {
    if (-not $ok) { throw $message }
    Write-Host "PASS $message"
}
function Get-AuditFunction([string]$path, [string]$name) {
    $tokens = $null
    $errors = $null
    $ast = [Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
    if ($errors) { throw "$path : $errors" }
    $f = $ast.Find({
            param($node)
            $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name
        }, $true)
    if (-not $f) { throw "Missing $name in $path" }
    return $f.Extent.Text
}
function Invoke-Child([string]$path, [string[]]$arguments) {
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $messages = @(& $exe -NoProfile -File $path @arguments 2>&1 | ForEach-Object { "$_" })
        $code = $LASTEXITCODE
        return @{ Code = $code; Text = ($messages -join "`n") }
    }
    finally { $ErrorActionPreference = $previous }
}
try {
    $source = Join-Path $root 'scripts/source-capture.ps1'
    $destination = Join-Path $root 'scripts/destination-setup.ps1'
    $sourceCopy = Join-Path $scratch 'source.ps1'
    $destinationCopy = Join-Path $scratch 'destination.ps1'
    Copy-Item -LiteralPath $source -Destination $sourceCopy
    Copy-Item -LiteralPath $destination -Destination $destinationCopy
    $oldTemp = $env:TEMP
    $env:TEMP = $scratch

    $seed = Join-Path $scratch 'keep.txt'
    Set-Content -LiteralPath $seed -Value 'preserve this synthetic file'
    $before = Get-FileHash -LiteralPath $seed
    foreach ($preview in @('-DryRun', '-WhatIf')) {
        $r = Invoke-Child $sourceCopy @($preview, '-DestinationShare', '\\fixture.invalid\store', '-USMTPath', 'deliberately-missing', '-ExtraData')
        Assert-True ($r.Code -eq 0 -and $r.Text -match 'No migration or validation was run') "$preview exits before loading modules or validating USMTPath"
        Assert-True (@(Get-ChildItem -LiteralPath $scratch -Force).Count -eq 3) "$preview creates no files or directories"
    }

    $location = if ($env:SystemDrive) { Join-Path $env:SystemDrive 'MerlinForeignSynthetic' } else { 'C:\MerlinForeignSynthetic' }
    foreach ($argsForCleanup in @(@('-Cleanup'), @('-Cleanup', '-NonInteractive'), @('-Cleanup', '-WhatIf'))) {
        $r = Invoke-Child $destinationCopy ($argsForCleanup + @('-MigrationFolder', $location))
        Assert-True ($r.Code -eq 2 -and $r.Text -match 'Automatic cleanup is disabled') "cleanup fails closed for $($argsForCleanup -join ' ') before importing modules"
    }
    Assert-True ((Get-FileHash -LiteralPath $seed).Hash -eq $before.Hash) 'synthetic data unchanged'
    $r = Invoke-Child $sourceCopy @('-EncryptStore', '-NonInteractive')
    Assert-True ($r.Code -eq 1 -and $r.Text -match 'Encrypted capture is unavailable') `
        "unsupported encrypted capture refuses before importing modules or prompting (exit $($r.Code); output: $($r.Text))"
    Assert-True (@(Get-ChildItem -LiteralPath $scratch -Force).Count -eq 3) 'encryption refusal creates no files or directories'

    $sourceStub = @'
param([int]$Code, [switch]$Existing)
$ErrorActionPreference='Stop'
function Add-Type {}
function Show-Banner {}
function Test-Prerequisites {}
function Initialize-USMT { $true }
function Connect-DestinationShare {}
function Get-MigrationProfiles { 'synthetic' }
function Export-PreScanData {}
function Backup-ExtraData {}
function Invoke-USMTCapture { $Code }
function Set-CaptureComplete { Write-Host 'SYNTHETIC MARKER' }
function Show-Status {}
function Write-Log {}
function Disconnect-Share { Write-Host 'SYNTHETIC DISCONNECT' }
function Safe-Exit { param($Code,$Reason) Write-Host $Reason; exit $Code }
function Test-Path { param($LiteralPath) $Existing -and $LiteralPath -like "*capture-complete.flag" }
function Join-Path { param($Path,$ChildPath) "$Path/$ChildPath" }
$script:State = @{MappedDrive='fixture:';StartTime=Get-Date;TotalSteps=8}
$MigrationConstants = @{ UI=@{ ProgressBarWidth=2 } }
$LogFile = 'fixture'
'@
    $restoreStub = @'
param([int]$Code)
$ErrorActionPreference='Stop'
function Add-Type {}
function Show-Banner {}
function Test-Path { $true }
function Invoke-USMTRestore { $Code }
function Show-Status { param($Message,$Kind) Write-Host $Message }
$RestoreOnly = $true
$MigrationFolder = 'fixture'
'@
    foreach ($flow in @(
            @{ Name = 'capture'; Path = $source; Stub = $sourceStub; Success = 'SYNTHETIC MARKER' },
            @{ Name = 'restore'; Path = $destination; Stub = $restoreStub; Success = 'Restore finished' }
        )) {
        $test = Join-Path $scratch "$($flow.Name)-flow.ps1"
        Write-Output $flow.Stub (Get-AuditFunction $flow.Path 'Main') 'Main' | Set-Content -LiteralPath $test -Encoding UTF8
        if ($flow.Name -eq 'capture') {
            $r = Invoke-Child $test @('0', '-Existing')
            Assert-True ($r.Code -eq 1 -and $r.Text -match 'already contains migration data' -and
                $r.Text -notmatch 'SYNTHETIC MARKER') 'capture refuses a store with a prior completion marker'
        }
        foreach ($code in @(0, 3, 26, 61, 71)) {
            $r = Invoke-Child $test @($code.ToString())
            Assert-True ($r.Code -eq $code) "$($flow.Name) propagates synthetic exit $code exactly"
            Assert-True (($r.Text -match $flow.Success) -eq ($code -eq 0)) "$($flow.Name) success status only on exit zero (tested $code)"
            if ($flow.Name -eq 'capture') {
                Assert-True ($r.Text -match 'SYNTHETIC DISCONNECT') "capture detaches mapped share on exit $code (stub)"
            }
        }
    }
}
finally {
    if (Test-Path variable:oldTemp) { $env:TEMP = $oldTemp }
    Remove-Item -LiteralPath $scratch -Recurse -Force
}

# The last synthetic child intentionally fails; do not return its exit code.
exit 0
