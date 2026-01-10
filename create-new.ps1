<#
.SYNOPSIS
    Copies the 'vue-app' project to a 'vue-app' subdirectory within the specified target path.

.DESCRIPTION
    This script is intended to be run from the parent directory of the source 'vue-app'.
    It uses `git ls-files` within the source 'vue-app' directory to identify tracked 
    and untracked files (excluding ignored ones) and copies them to `$TargetPath\vue-app`.

.PARAMETER TargetPath
    The parent directory where the 'vue-app' folder will be created.

.EXAMPLE
    .\create-new.ps1 F:\Projects\NewGroup
    # Result: Files are copied to F:\Projects\NewGroup\vue-app\
#>

param (
    [Parameter(Mandatory=$true, Position=0)]
    [string]$TargetPath
)

$ErrorActionPreference = "Stop"

# Define Source Directory (Hardcoded to 'vue-app' relative to script location)
$SourceDir = Join-Path $PSScriptRoot "vue-app"

# Resolve user input path
$UserInputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($TargetPath)

# Define actual Target Directory (append 'vue-app')
$TargetDir = Join-Path $UserInputPath "vue-app"

Write-Host "--------------------------------------------------"
Write-Host "Source: $SourceDir"
Write-Host "Target: $TargetDir"
Write-Host "--------------------------------------------------"

# 1. Validation: Check if SourceDir exists
if (-not (Test-Path $SourceDir)) {
    Write-Error "Source directory 'vue-app' not found at: $SourceDir"
    exit 1
}

# 2. Validation: Check for Git
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Error "Git is required to determine ignored files but was not found."
    exit 1
}

# 3. Prepare Target Directory
if (-not (Test-Path $TargetDir)) {
    Write-Host "Creating target directory: $TargetDir"
    New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
}

# 4. Get file list respecting .gitignore
Push-Location $SourceDir
try {
    Write-Host "Reading file list from 'vue-app' (git ls-files -c -o --exclude-standard)..."
    
    # -c: cached (tracked)
    # -o: others (untracked)
    # --exclude-standard: respect .gitignore
    $files = git ls-files -c -o --exclude-standard

    if (-not $files) {
        Write-Warning "No files found to copy."
        return
    }

    $count = 0
    $total = $files.Count

    Write-Host "Copying $total files..."

    foreach ($relativePath in $files) {
        # Normalize slashes for Windows path handling
        $normPath = $relativePath -replace '/', '\'
        
        $sourceFile = Join-Path $SourceDir $normPath
        $destFile = Join-Path $TargetDir $normPath
        $destParent = Split-Path $destFile -Parent

        # Create subdirectories as needed
        if (-not (Test-Path $destParent)) {
            New-Item -ItemType Directory -Path $destParent -Force | Out-Null
        }

        # Copy the file
        Copy-Item -Path $sourceFile -Destination $destFile -Force
        
        $count++
    }

    Write-Host "--------------------------------------------------"
    Write-Host "Success! Copied $count files to: $TargetDir"
    Write-Host "--------------------------------------------------"
}
catch {
    Write-Error "An error occurred during the copy process: $_"
}
finally {
    Pop-Location
}
