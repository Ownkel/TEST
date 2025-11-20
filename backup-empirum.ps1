<#
.SYNOPSIS
    Backup the Empirum directory to a destination using robocopy.
.DESCRIPTION
    Copies the contents of C:\Empirum to D:\Backup by default. The script
    validates required paths, creates the destination and log directories
    when missing, and writes a dated robocopy log. Specify -Mirror to mirror
    the source (equivalent to robocopy /MIR). Otherwise, a non-destructive
    copy is performed using /E.
.PARAMETER Source
    Path to the source directory to back up.
.PARAMETER Destination
    Path to the destination directory for the backup.
.PARAMETER Mirror
    Switch to enable robocopy /MIR.
.PARAMETER LogDirectory
    Directory where robocopy logs will be written. Defaults to the
    destination path.
.EXAMPLE
    .\backup-empirum.ps1
    Runs the backup from C:\Empirum to D:\Backup and writes the log under D:\Backup.
.EXAMPLE
    .\backup-empirum.ps1 -Mirror -Destination 'E:\Backups'
    Mirrors C:\Empirum to E:\Backups and writes a timestamped log in E:\Backups.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$Source = 'C:\Empirum',

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$Destination = 'D:\Backup',

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$LogDirectory,

    [switch]$Mirror
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Ensure-DirectoryExists {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Host "Creating directory: $Path"
        New-Item -Path $Path -ItemType Directory -Force | Out-Null
    }
}

if (-not (Get-Command robocopy.exe -ErrorAction SilentlyContinue)) {
    throw 'robocopy.exe is required but was not found on this system.'
}

if (-not (Test-Path -LiteralPath $Source)) {
    throw "Source path '$Source' does not exist."
}

Ensure-DirectoryExists -Path $Destination
if (-not $LogDirectory) {
    $LogDirectory = $Destination
}
Ensure-DirectoryExists -Path $LogDirectory

$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$logPath = Join-Path -Path $LogDirectory -ChildPath "backup-empirum-$timestamp.log"

$options = @(
    '/COPY:DAT',
    '/DCOPY:DAT',
    '/R:2',
    '/W:5',
    '/NP',
    '/NDL',
    '/NFL',
    '/TEE',
    "/LOG:$logPath"
)

if ($Mirror) {
    $options += '/MIR'
} else {
    $options += '/E'
}

$robocopyCmd = @('robocopy', $Source, $Destination) + $options
Write-Host "Running: $($robocopyCmd -join ' ')"

$LASTEXITCODE = 0
& @robocopyCmd
$exitCode = $LASTEXITCODE

if ($exitCode -ge 8) {
    throw "Backup encountered errors. See log at $logPath. Robocopy exit code: $exitCode"
}

Write-Host "Backup completed. Log saved to $logPath. Robocopy exit code: $exitCode"
