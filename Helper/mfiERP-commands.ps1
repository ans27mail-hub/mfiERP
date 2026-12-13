# mfiERP commands - canonical spelling: mfiERP everywhere
# Parent : D:\mfiERP
# App    : D:\mfiERP\mfiERP
# Helper : D:\mfiERP\Helper
# Backup : D:\mfiERP\Backup
# Usage  : update mfiERP

function update {
    param([string]$Name)
    if ($Name -ne 'mfiERP') { Write-Host "Usage: update mfiERP"; return }

    $parent  = 'D:\mfiERP'
    $app     = 'D:\mfiERP\mfiERP'
    $helper  = 'D:\mfiERP\Helper'
    $backup  = 'D:\mfiERP\Backup'
    $downloads = 'D:\Users\AnsarMalik\Downloads'

    New-Item -ItemType Directory -Force -Path $app, $helper, $backup | Out-Null

    # Find newest mfiERP zip in Downloads
    $zip = Get-ChildItem -Path $downloads -Filter 'mfiERP*.zip' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $zip) {
        Write-Host "No mfiERP*.zip found in $downloads"
        Write-Host "Download the new version zip there first, then run: update mfiERP"
        return
    }
    Write-Host "Found zip: $($zip.FullName)"

    # Version from version.txt inside app, or zip name
    $version = 'v1'
    $vf = Join-Path $app 'version.txt'
    if (Test-Path $vf) { $version = (Get-Content $vf -TotalCount 1).Trim() }

    # Backup current app before update
    $stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
    $bakZip = Join-Path $backup "mfiERP_backup_${version}_$stamp.zip"
    if (Test-Path $app) {
        Compress-Archive -Path "$app\*" -DestinationPath $bakZip -Force
        Write-Host "Backup done: $bakZip"
    }

    # Unzip to temp, then copy over (so a bad zip never wipes the app)
    $tmp = Join-Path $env:TEMP "mfiERP_update_$stamp"
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    try {
        Expand-Archive -Path $zip.FullName -DestinationPath $tmp -Force
        # If zip contains a single top folder, use it
        $items = Get-ChildItem -Path $tmp
        $src = $tmp
        if ($items.Count -eq 1 -and $items[0].PSIsContainer) { $src = $items[0].FullName }
        Copy-Item -Path "$src\*" -Destination $app -Recurse -Force
        Write-Host "Local update done -> $app"
    } catch {
        Write-Host "UNZIP FAILED, app untouched. Error: $($_.Exception.Message)"
        return
    } finally {
        Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
    }

    # Delete zip only after successful unzip + copy
    Remove-Item -Force $zip.FullName
    Write-Host "Zip deleted after success."

    # GitHub push
    $ans = Read-Host "Push version [$version] to GitHub? [Y/N]"
    if ($ans -match '^[Yy]') {
        Set-Location $parent
        if (-not (Test-Path "$parent\.git")) { git init; git remote add origin https://github.com/ans27mail-hub/mfiERP.git }
        git add -A
        git commit -m "mfiERP $version update $stamp"
        git branch -M main
        git push -u origin main
        if ($LASTEXITCODE -eq 0) { Write-Host "Pushed to GitHub." } else { Write-Host "Push FAILED - see git error above. Local files are still updated." }
    } else {
        Write-Host "Skipped GitHub push. Local update is done."
    }
    Set-Location $app
}
