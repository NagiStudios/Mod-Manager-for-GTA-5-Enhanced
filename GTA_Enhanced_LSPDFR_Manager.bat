@echo off
setlocal DisableDelayedExpansion
title GTA V Enhanced - LSPDFR Manager - Made by Nagi Studios
set "GTA_MANAGER_SELF=%~f0"
powershell.exe -NoLogo -NoProfile -STA -Command "$s=[IO.File]::ReadAllText($env:GTA_MANAGER_SELF); $m='#--POWER'+'SHELL--#'; & ([scriptblock]::Create($s.Substring($s.IndexOf($m)+$m.Length)))"
if errorlevel 1 pause
exit /b
#--POWERSHELL--#
$ErrorActionPreference='Stop'
$Host.UI.RawUI.WindowTitle='GTA V Enhanced - LSPDFR Manager - Made by Nagi Studios'
$baseUrl='https://www.lcpdfr.com/downloads/gta5mods/g17media/52970-lspd-first-response-enhanced-preview/'
$videoUrl='https://www.youtube.com/watch?v=XHm05HlTEVw&t=632s'
$rebornUrl='https://www.lcpdfr.com/downloads/gta5mods/scripts/55742-lspdfr-enhanced-reborn/'
$exe='GTA5_Enhanced.exe'
$mutex=New-Object System.Threading.Mutex($false,'Local\GTAEnhancedLSPDFRManager')
if (-not $mutex.WaitOne(0)) { Write-Host 'Another manager is running.'; return }

function Confirm([string]$message,[string]$word='YES') {
    $answer=Read-Host "$message [type $word]"
    if ($word -eq 'YES') { return ($answer.Trim() -in @('YES','Y')) }
    return ($answer.Trim() -ceq $word)
}
function CleanPath([string]$p) {
    return [IO.Path]::GetFullPath($p.Trim().Trim('"')).TrimEnd('\')
}
function Inside([string]$child,[string]$parent) {
    return ($child.Equals($parent,[StringComparison]::OrdinalIgnoreCase) -or $child.StartsWith($parent+'\',[StringComparison]::OrdinalIgnoreCase))
}
function HasLink([string]$p) {
    return ((Get-Item -LiteralPath $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0
}
function AssertNoLinkPath([string]$p) {
    $x=$p
    while ($x) {
        if ((Test-Path -LiteralPath $x) -and (HasLink $x)) { throw "Reparse point not supported: $x" }
        $x=Split-Path -Parent $x
    }
}
function IsGame([string]$p) {
    if (-not $p) { return $false }
    try {
        return ((Test-Path -LiteralPath (Join-Path $p $exe) -PathType Leaf) -and
                (Test-Path -LiteralPath (Join-Path $p 'update') -PathType Container))
    } catch { return $false }
}
function FindGame {
    $c=@()
    foreach ($k in @('HKLM:\SOFTWARE\Rockstar Games\Grand Theft Auto V Enhanced','HKLM:\SOFTWARE\WOW6432Node\Rockstar Games\Grand Theft Auto V Enhanced','HKCU:\SOFTWARE\Rockstar Games\Grand Theft Auto V Enhanced')) {
        $r=Get-ItemProperty -LiteralPath $k -ErrorAction SilentlyContinue
        if ($r) { $c+=@($r.InstallFolder,$r.InstallLocation,$r.InstallPath) }
    }
    foreach ($key in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*')) {
        $c+=@(Get-ItemProperty $key -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like '*Grand Theft Auto V*Enhanced*' -and $_.InstallLocation } | ForEach-Object { $_.InstallLocation })
    }
    foreach ($d in (Get-PSDrive -PSProvider FileSystem)) {
        foreach ($sub in @('Program Files\Rockstar Games\Grand Theft Auto V Enhanced','Program Files (x86)\Rockstar Games\Grand Theft Auto V Enhanced','Rockstar Games\Grand Theft Auto V Enhanced','Games\Rockstar Games\Grand Theft Auto V Enhanced','Games\Grand Theft Auto V Enhanced','Grand Theft Auto V Enhanced','GTAV Enhanced')) {
            $c+=Join-Path $d.Root $sub
        }
    }
    $valid=@($c | Where-Object { $_ } | ForEach-Object { try { CleanPath $_ } catch {} } | Where-Object { IsGame $_ } | Select-Object -Unique)
    foreach ($v in $valid) {
        Write-Host "Detected: $v" -ForegroundColor Cyan
        if (Confirm 'Is this your Rockstar Games Launcher Enhanced installation?') { return $v }
    }
    while ($true) {
        $p=Read-Host 'Paste the GTA V Enhanced folder from Rockstar Launcher Settings (or Q to exit)'
        if ($p -eq 'Q') { return }
        try { $p=CleanPath $p; if (IsGame $p) { return $p } } catch {}
        Write-Host "Folder must contain $exe and the update directory." -ForegroundColor Yellow
    }
}
function AssertClosed {
    $running=@(Get-Process -Name 'GTA5*','PlayGTAV','GTAVLauncher','RAGEPluginHook*','Launcher','RockstarService','RockstarGamesLauncher' -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -ne 'RockstarService' })
    if ($running.Count) { throw 'Close GTA V, RAGE Plugin Hook and Rockstar Games Launcher (including its tray icon), then retry.' }
}
function AssertGame {
    if (-not (IsGame $game)) { throw 'Original game path is unavailable. Stop and inspect the backup and saved previous folder.' }
    AssertNoLinkPath $game
}
function GetTree([string]$root) {
    AssertNoLinkPath $root
    $todo=New-Object 'System.Collections.Generic.Stack[string]'
    $todo.Push($root)
    while ($todo.Count -gt 0) {
        $dir=$todo.Pop()
        foreach ($item in (Get-ChildItem -LiteralPath $dir -Force)) {
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw "Reparse point not supported: $($item.FullName)" }
            if ($item.PSIsContainer) { $todo.Push($item.FullName) } else { $item }
        }
    }
}
function Manifest([string]$root) {
    $files=@(GetTree $root)
    $i=0
    foreach ($f in $files) {
        $i++
        Write-Progress -Activity "SHA256 verification: $root" -Status "$i / $($files.Count) $($f.Name)" -PercentComplete (100*$i/[Math]::Max(1,$files.Count))
        [pscustomobject]@{Path=$f.FullName.Substring($root.Length+1);Length=$f.Length;Hash=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash}
    }
    Write-Progress -Activity "SHA256 verification: $root" -Completed
}
function CompareManifest($expected,$actual) {
    $a=@($expected); $b=@($actual)
    if ($a.Count -eq 0 -or $a.Count -ne $b.Count) { throw 'Verification failed: file count differs.' }
    $map=@{}
    foreach ($f in $a) {
        if ($map.ContainsKey($f.Path)) { throw 'Duplicate path in backup manifest.' }
        $map[$f.Path]=$f
    }
    foreach ($f in $b) {
        if (-not $map.ContainsKey($f.Path) -or [long]$map[$f.Path].Length -ne [long]$f.Length -or $map[$f.Path].Hash -ne $f.Hash) {
            throw "Verification failed: $($f.Path). No clean status granted."
        }
    }
}
function CopyTree([string]$src,[string]$dest) {
    AssertNoLinkPath $src
    AssertNoLinkPath $dest
    $null=GetTree $src
    if (Test-Path -LiteralPath $dest) { $null=GetTree $dest }
    & robocopy.exe $src $dest /E /COPY:DAT /DCOPY:DAT /R:2 /W:2 /XJ /IS /IT /NP /NFL /NDL | Out-Host
    $code=$LASTEXITCODE
    if ($code -ge 8) { throw "Robocopy failed with exit code $code." }
}
function CheckSpace($files,[string]$dest) {
    $bytes=($files | Measure-Object -Property Length -Sum).Sum
    $drive=New-Object IO.DriveInfo([IO.Path]::GetPathRoot($dest))
    $needed=$bytes+1GB
    Write-Host ('Copy requires about {0:N1} GiB; free space {1:N1} GiB.' -f ($needed/1GB),($drive.AvailableFreeSpace/1GB))
    if ($drive.AvailableFreeSpace -lt $needed) { throw 'Not enough free space on the game drive.' }
}
function CheckCleanMarkers([string]$folder) {
    foreach ($name in @('RAGEPluginHook.exe','LSPDFR','plugins','mods','scripts','dinput8.dll','ScriptHookV.dll','OpenIV.asi','OpenRPF.asi','vfs.dll','lml','ELS.asi','ReShade.ini','xinput1_4.dll')) {
        if (Test-Path -LiteralPath (Join-Path $folder $name)) { throw "Possible existing mod: $name. Start with a known clean game folder." }
    }
    if (@(Get-ChildItem -LiteralPath $folder -Filter '*.asi' -File -Force).Count) { throw 'Existing ASI mod detected. Start with a known clean installation.' }
}
function VerifyBackup {
    if (-not (Test-Path -LiteralPath $manifestFile -PathType Leaf) -or -not (IsGame $backupGame)) { throw 'No completed backup. Use option 1 first.' }
    AssertNoLinkPath $manifestFile
    $expected=@(Import-Csv -LiteralPath $manifestFile)
    Write-Host 'Verifying original backup. This can take several minutes.'
    CompareManifest $expected @(Manifest $backupGame)
    return $expected
}
function Backup {
    AssertClosed; AssertGame
    if (Test-Path -LiteralPath $backupRoot) { throw "Backup folder already exists (never overwritten): $backupRoot. If incomplete, inspect it and move it elsewhere before retrying." }
    CheckCleanMarkers $game
    Write-Host 'Use Rockstar Launcher Verify Integrity first. Verification alone may leave extra mods behind.'
    if (-not (Confirm 'Confirm this is an unmodded, verified and working GTA V Enhanced installation')) { return }
    $files=@(GetTree $game)
    CheckSpace $files $backupRoot
    Write-Host "Backing up into: $backupRoot"
    if (-not (Confirm 'Create full backup?')) { return }
    AssertClosed
    $null=New-Item -ItemType Directory -Path $backupRoot
    CopyTree $game $backupGame
    $expected=@(Manifest $game)
    CompareManifest $expected @(Manifest $backupGame)
    AssertClosed
    $expected | Export-Csv -LiteralPath $manifestFile -NoTypeInformation -Encoding UTF8
    Write-Host 'Backup complete and SHA256-verified. Keep it untouched.' -ForegroundColor Green
}
function AssertBuild($expected) {
    $old=@($expected | Where-Object { $_.Path -eq $exe })
    if ($old.Count -ne 1 -or (Get-FileHash -LiteralPath (Join-Path $game $exe) -Algorithm SHA256).Hash -ne $old[0].Hash) {
        throw 'GTA executable changed since backup. Do not install against this outdated backup. Restore or make a new clean backup after updating.'
    }
}
function HasCore([string]$p) {
    return ((Test-Path -LiteralPath (Join-Path $p 'RAGEPluginHook.exe') -PathType Leaf) -and
        (Test-Path -LiteralPath (Join-Path $p 'Plugins\LSPD First Response.dll') -PathType Leaf) -and
        (Test-Path -LiteralPath (Join-Path $p 'LSPDFR') -PathType Container))
}
function PickFolder([string]$question) {
    $p=Read-Host "$question (paste full folder path, or blank to cancel)"
    if (-not $p) { return }
    $p=CleanPath $p
    if (-not (Test-Path -LiteralPath $p -PathType Container)) { throw 'Folder not found. Extract the downloaded archive first.' }
    if (Inside $p $game) { throw 'Extract mods outside the live game directory.' }
    if (Inside $game $p) { throw 'Select the exact extracted mod folder, not a parent of GTA.' }
    if ((Inside $p $backupRoot) -or (Inside $backupRoot $p)) { throw 'Do not use the backup folder as a package.' }
    AssertNoLinkPath $p
    return $p
}
function InstallPackage([string]$src,[bool]$core) {
    AssertClosed; AssertGame
    $files=@(GetTree $src)
    if (-not $files.Count) { throw 'Selected package is empty.' }
    $blocked=@('GTA5_Enhanced.exe','GTA5.exe','GTA5_BE.exe','PlayGTAV.exe','GTAVLauncher.exe','uninstall.exe')
    foreach ($f in $files) {
        $rel=$f.FullName.Substring($src.Length+1)
        $dest=Join-Path $game $rel
        if ((Inside $dest $game) -eq $false) { throw 'Package path escaped the game folder.' }
        if ($blocked -contains $f.Name -or $f.Extension -in @('.rpf','.oiv','.rar','.zip','.7z','.msi','.bat','.cmd','.ps1') -or $rel -match '^(update|x64|BattlEye)\\') {
            throw "Package has unsupported game/archive/installer file: $rel. Use author instructions for special mods."
        }
        if (-not $core -and ($rel -eq 'RAGEPluginHook.exe' -or $rel -eq 'Plugins\LSPD First Response.dll')) { throw 'Optional packages must not replace the core LSPDFR/RPH binaries.' }
        if (-not $core -and ($f.Name -in @('ELS.asi','AdvancedHookV.dll') -or $rel -match '^(ELS|ELSV2)\\')) { throw 'Classic ELS and ELS V2 are not supported in GTA V Enhanced.' }
        AssertNoLinkPath $dest
    }
    Write-Host "Package: $src"
    Write-Host "Target:  $game"
    Write-Host "Files: $($files.Count)"
    $files | ForEach-Object { $_.FullName.Substring($src.Length+1) } | Select-Object -First 25 | ForEach-Object { Write-Host "  $_" }
    if ($files.Count -gt 25) { Write-Host '  ...' }
    $over=@($files | Where-Object { Test-Path -LiteralPath (Join-Path $game ($_.FullName.Substring($src.Length+1))) })
    if ($over.Count) { Write-Host "Overwrites $($over.Count) existing files. Clean backup remains unchanged." -ForegroundColor Yellow }
    CheckSpace $files $game
    if (-not (Confirm 'Copy this trusted package into GTA V?')) { return }
    AssertClosed
    CopyTree $src $game
    foreach ($f in $files) {
        $dest=Join-Path $game ($f.FullName.Substring($src.Length+1))
        if ((Get-FileHash -LiteralPath $f.FullName).Hash -ne (Get-FileHash -LiteralPath $dest).Hash) { throw "Package verification failed: $dest" }
    }
    Write-Host 'Package files copied and verified. Test in Story Mode before adding more.' -ForegroundColor Green
}
function SelectPackagePath {
    Write-Host '1 - Choose downloaded ZIP (opens Windows file picker)'
    Write-Host '2 - Choose an already extracted folder'
    Write-Host '3 - Paste the full path instead'
    Write-Host '0 - Cancel this installation'
    $mode=Read-Host 'Choose 1, 2, 3 or 0'
    if ($mode -eq '0') { return }
    if ($mode -in @('1','2')) {
        try {
            Add-Type -AssemblyName System.Windows.Forms
            if ($mode -eq '1') {
                $d=New-Object System.Windows.Forms.OpenFileDialog
                $d.Title='Choose the official ZIP you downloaded'
                $d.Filter='ZIP mod archive (*.zip)|*.zip'
                $d.InitialDirectory=Join-Path $env:USERPROFILE 'Downloads'
                $d.CheckFileExists=$true
                try { if ($d.ShowDialog() -eq [Windows.Forms.DialogResult]::OK) { return (CleanPath $d.FileName) } else { return } }
                finally { $d.Dispose() }
            } else {
                $d=New-Object System.Windows.Forms.FolderBrowserDialog
                $d.Description='Choose the extracted mod payload folder'
                $d.SelectedPath=Join-Path $env:USERPROFILE 'Downloads'
                try { if ($d.ShowDialog() -eq [Windows.Forms.DialogResult]::OK) { return (CleanPath $d.SelectedPath) } else { return } }
                finally { $d.Dispose() }
            }
        } catch { Write-Host 'Windows file picker unavailable; paste the path below.' -ForegroundColor Yellow }
    }
    $p=Read-Host 'Paste the downloaded ZIP or extracted folder path (blank cancels)'
    if ($p) { return (CleanPath $p) }
}
function ReadPackageSource {
    $p=SelectPackagePath
    if (-not $p) { return }
    if ((Inside $p $game) -or (Inside $p $backupRoot) -or (Inside $game $p) -or (Inside $backupRoot $p)) { throw 'Select package outside GTA and its backup.' }
    AssertNoLinkPath $p
    if (Test-Path -LiteralPath $p -PathType Container) { $null=GetTree $p; return $p }
    if (-not (Test-Path -LiteralPath $p -PathType Leaf) -or [IO.Path]::GetExtension($p) -ne '.zip') { throw 'Select a ZIP file or a folder. RAR and 7z files must be extracted first.' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $stage=Join-Path ([IO.Path]::GetTempPath()) ('LSPDFR-package-'+[guid]::NewGuid().ToString('N'))
    $zip=[IO.Compression.ZipFile]::OpenRead($p)
    try {
        foreach ($e in $zip.Entries) {
            $target=[IO.Path]::GetFullPath((Join-Path $stage $e.FullName))
            if (-not (Inside $target $stage) -or $e.FullName -match '[:*?<>|]' -or $e.FullName.StartsWith('/') -or $e.FullName.StartsWith('\')) { throw 'Unsafe relative path in archive.' }
            foreach ($seg in ($e.FullName -split '[/\\]')) {
                if ($seg -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)' -or $seg -eq '..' -or $seg.EndsWith('.') -or $seg.EndsWith(' ')) { throw 'Unsafe Windows filename in ZIP archive.' }
            }
        }
        CheckSpace @($zip.Entries) $stage
    } finally { $zip.Dispose() }
    [IO.Compression.ZipFile]::ExtractToDirectory($p,$stage)
    Write-Host "ZIP extracted into $stage; temporary extraction can be removed after installation."
    return $stage
}
function ReadCoreSource {
    $stage=ReadPackageSource
    if (-not $stage) { return }
    if (HasCore $stage) { return $stage }
    $roots=@(GetTree $stage | Where-Object { $_.Name -eq 'RAGEPluginHook.exe' } | ForEach-Object { $_.DirectoryName } | Where-Object { HasCore $_ } | Select-Object -Unique)
    if ($roots.Count -ne 1) { throw 'Cannot find one LSPDFR package root. Inspect the ZIP and choose the actual extracted folder.' }
    return $roots[0]
}
function ReadRootAddon {
    $stage=ReadPackageSource
    if (-not $stage) { return }
    # Find one actual game-root payload by identifying its Plugins or scripts subfolder.
    # Do not guess among multiple optional installs.
    $roots=@(Get-ChildItem -LiteralPath $stage -Directory -Recurse -Force |
       Where-Object { $_.Name -in @('Plugins','scripts') } |
       ForEach-Object { $_.Parent.FullName } | Select-Object -Unique)
    if ($roots.Count -eq 1) { return $roots[0] }
    if ($roots.Count -gt 1) {
        Write-Host 'Multiple optional payloads found. Use the extracted folder option to choose the one recommended by the author.'
        Write-Host "Extracted files: $stage"
        return
    }
    # If no recognizable root structure, request explicit confirmation.
    if (Confirm "Use this exact root-copy directory: $stage ?") { return $stage }
}
function InstallCore {
    AssertClosed; AssertGame
    $baseline=VerifyBackup
    AssertBuild $baseline
    CompareManifest $baseline @(Manifest $game)
    Write-Host ('Installed GTA executable version: '+(Get-Item -LiteralPath (Join-Path $game $exe)).VersionInfo.FileVersion)
    Start-Process $baseUrl
    Write-Host 'Download the MANUAL ZIP of LSPDFR Enhanced Preview (not Legacy). Save outside GTA.'
    Write-Host 'Check that the release supports the exact installed game version; RAGE Plugin Hook is bundled.'
    $src=ReadCoreSource
    if (-not $src) { return }
    if (-not (HasCore $src)) { throw 'Expected RAGEPluginHook.exe, Plugins\LSPD First Response.dll and LSPDFR folder at package root.' }
    if (-not (Confirm 'Confirm this is the official Enhanced preview and supports your game build')) { return }
    InstallPackage $src $true
}
function Addon([bool]$reborn=$false) {
    AssertClosed; AssertGame
    if (-not (HasCore $game)) { throw 'Install the core LSPDFR Enhanced package first.' }
    $baseline=VerifyBackup; AssertBuild $baseline
    if ($reborn) {
        Start-Process $rebornUrl
        Write-Host 'REBORN IS EXPERIMENTAL ON GTA V ENHANCED. Author officially supports Legacy only.' -ForegroundColor Yellow
        Write-Host 'Do not install alongside Enhanced Remastered. Read the full requirements, including WebView2 and renderer.'
        Write-Host 'Only choose the manual payload: Manual install\!DROP TO YOUR GTA V FOLDER.'
        if (-not (Confirm 'Accept unsupported compatibility risk and confirm you read the manual instructions' 'EXPERIMENTAL')) { return }
    } else {
        Write-Host 'Use an author-approved Enhanced-compatible root-copy package only.'
        Write-Host 'Follow dependencies and instructions. Extract ZIP/RAR/7z yourself; pick only the actual root payload.'
        Write-Host 'Vehicle, audio, EUP clothing, gameconfig, OIV and archive edits may need separate tools; do not use this copier for those.'
        if (-not (Confirm 'Confirm the mod supports your GTA Enhanced and LSPDFR builds')) { return }
    }
    if ($reborn) { $src=PickFolder 'Extracted Reborn manual payload' } else { $src=ReadRootAddon }
    if ($src) { InstallPackage $src $false }
}
function Restore {
    AssertClosed; AssertGame
    $baseline=VerifyBackup
    CheckSpace $baseline $game
    $suffix=(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,6)
    $stage=$game+'.LSPDFR-restore-'+$suffix
    $old=$game+'.LSPDFR-previous-'+$suffix
    Write-Host "Restore keeps the verified backup AND saves your current installation at:"
    Write-Host $old
    Write-Host 'This needs room for another full game copy; no installation will be deleted.'
    if (-not (Confirm 'Restore the exact backed-up game files (may be older than the current GTA version)?' 'RESTORE')) { return }
    CopyTree $backupGame $stage
    CompareManifest $baseline @(Manifest $stage)
    AssertClosed
    Write-Host "Recovery locations: PREVIOUS=$old ; STAGED=$stage"
    [IO.Directory]::Move($game,$old)
    try { [IO.Directory]::Move($stage,$game) }
    catch {
        if (-not (Test-Path -LiteralPath $game)) {
            try { [IO.Directory]::Move($old,$game) } catch { Write-Host "Automatic rollback failed. Move $old back to $game manually before launching." -ForegroundColor Red }
        }
        throw
    }
    Write-Host 'Restored verified backup to the original game path. Previous installation retained.' -ForegroundColor Green
    Write-Host 'Re-enable BattlEye in Rockstar Launcher, verify integrity and update GTA before playing Online. The backup is from the date you created it.'
}
function LaunchMod {
    AssertGame
    if (-not (HasCore $game)) { throw 'Core LSPDFR files not found.' }
    if (-not (Test-Path -LiteralPath $manifestFile)) { throw 'Create a clean backup first.' }
    AssertBuild @(Import-Csv -LiteralPath $manifestFile)
    Write-Host 'Story Mode ONLY. Do not enter GTA Online with mods.'
    Write-Host 'Use the official Rockstar Launcher BattlEye toggle for Story Mode as instructed by LSPDFR.'
    if (Confirm 'Confirm Story Mode only and that you checked Rockstar Launcher settings' 'STORY') {
        Start-Process -FilePath (Join-Path $game 'RAGEPluginHook.exe') -WorkingDirectory $game
    }
}
function CleanCheck {
    AssertClosed; AssertGame
    $baseline=VerifyBackup
    CompareManifest $baseline @(Manifest $game)
    CheckCleanMarkers $game
    Write-Host 'Game exactly matches the user-confirmed clean backup.' -ForegroundColor Green
    Write-Host 'Open Rockstar Launcher manually, re-enable BattlEye, verify integrity, and update before GTA Online.'
    Write-Host 'This script cannot certify Rockstar Online eligibility or launcher settings.'
}
function VehicleMenu {
    Clear-Host
    Write-Host 'Made by Nagi Studios' -ForegroundColor Cyan
    Write-Host 'POLICE VEHICLES / LIGHTING - GTA V ENHANCED' -ForegroundColor Cyan
    Write-Host 'Classic ELS is currently incompatible with Enhanced. Thero State Wide v2.0 requires ELS.'
    Write-Host 'DLS works on Enhanced according to LCPDFR community staff; verify the specific release.'
    Write-Host 'Vehicles must be native Gen9 or converted for Enhanced by an authorized author or user.'
    Write-Host 'DLSv2 requires compatible v2 configurations (not v1). ELS vehicles are NOT DLS-ready by default.'
    Write-Host ''
    Write-Host '[1] Thero ELS State Wide Services Pack 2.0 (Legacy reference only)'
    Write-Host '[2] Emergency Lighting System / ELS (Legacy reference only)'
    Write-Host '[3] Dynamic Lighting System / DLS official download'
    Write-Host '[4] San Andreas DLSv2 Starter Pack (Legacy tag; conversion required)'
    Write-Host '[5] Los Santos Police Pack - DLS (verify Gen9 conversion)'
    Write-Host '[6] Blaine County Sheriff Pack - Non-ELS/DLS (verify Gen9 conversion)'
    Write-Host '[7] Royal Canadian Mounted Police Pack - Non-ELS/DLS (verify Gen9 conversion and config version)'
    Write-Host '[8] Vinewood Police Pack - DLS (verify Gen9 conversion)'
    Write-Host '[9] Enhanced vehicle/EUP conversion and compatibility guide'
    Write-Host '[10] Lenny Mod Loader (LML) official page'
    Write-Host '[11] Install DLS from an extracted root-copy package'
    Write-Host '[12] Install a ready-made Gen9 LML vehicle package'
    Write-Host '[13] Enhanced-tagged emergency vehicle listings'
    Write-Host '[14] CHP-inspired San Andreas Highway Patrol (SAHP) DLS pack'
    Write-Host '[15] CHP-inspired SAHP fleet by Jacobmaate (non-ELS)'
    Write-Host '[16] Guided setup - BCSO, LSPD and SAHP fleets'
    Write-Host '[0] Back'
    switch (Read-Host 'Choose an option') {
        '1' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/vehiclemodels/45572-els-theros-state-wide-services-pack-leo-ems-fire-plus-more/' }
        '2' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/scripts/13865-emergency-lighting-system/' }
        '3' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/scripts/29261-dynamic-lighting-system/' }
        '4' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/vehiclemodels/52188-san-andreas-dlsv2-starter-pack/' }
        '5' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/vehiclemodels/55635-dlsreplaceadd-on-los-santos-police-pack/' }
        '6' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/vehiclemodels/44735-non-els-dls-blaine-county-sheriff-pack-bcsd/' }
        '7' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/vehiclemodels/35300-non-els-dls-rcmp-royal-canadian-mounted-police-pack/' }
        '8' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/vehiclemodels/53451-dlsadd-on-vinewood-police-pack/' }
        '9' { Start-Process 'https://www.lcpdfr.com/forums/topic/154702-guide-for-converting-eup-vehicles-to-enhanced-here/' }
        '10' { Start-Process 'https://www.lcpdfr.com/lml/index/' }
        '11' { InstallDLS }
        '12' { InstallLMLVehicle }
        '13' {
            Start-Process 'https://www.gta5-mods.com/vehicles/tags/emergency'
            Write-Host 'Look for an explicit Enhanced / Gen9 release; not every result is compatible.'
        }
        '14' { Start-Process 'https://www.gta5-mods.com/uk/vehicles/san-andreas-highway-patrol-pack-add-on-dls-lods' }
        '15' { Start-Process 'https://www.gta5-mods.com/vehicles/sahp' }
        '16' { FleetSetup }
    }
}
function InstallDLS {
    AssertClosed; AssertGame
    if (-not (HasCore $game)) { throw 'Install LSPDFR Enhanced and RAGE Plugin Hook first.' }
    if (Test-Path -LiteralPath (Join-Path $game 'ELS.asi')) { throw 'Legacy ELS is present. Restore clean GTA before using DLS on Enhanced.' }
    Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/scripts/29261-dynamic-lighting-system/'
    Write-Host 'Download a DLS release confirmed to support your Enhanced build. Read its documentation.'
    Write-Host 'If the author has a newer compatible build, use the author-linked release.'
    Write-Host 'Install the correct dependencies separately and use matching DLSv2 vehicle configurations.'
    Addon
}
function InstallLMLVehicle {
    AssertClosed; AssertGame
    if (-not (HasCore $game)) { throw 'Install LSPDFR Enhanced first.' }
    $lmlRoot=Join-Path $game 'lml'
    if (-not (Test-Path -LiteralPath $lmlRoot -PathType Container) -or -not (Test-Path -LiteralPath (Join-Path $game 'vfs.dll') -PathType Leaf)) {
        Start-Process 'https://www.lcpdfr.com/wiki/lml/lml-installation-guide-first-steps/'
        throw 'Install an Enhanced-compatible version of LML using the official guide first.'
    }
    AssertNoLinkPath $lmlRoot
    $baseline=VerifyBackup
    AssertBuild $baseline
    Write-Host 'Only accepts a ready-made author-approved Gen9 vehicle mod with its own install.xml.'
    Write-Host 'A Legacy DLC, ELS pack, loose YFT/YTD files, or OIV file needs manual conversion/packaging first.'
    Write-Host 'LML package goes into a NEW subfolder in lml; no original RPF files will be edited.'
    if (-not (Confirm 'Confirm this mod supports GTA V Enhanced, is LML-ready, and is NOT ELS-only' 'GEN9')) { return }
    $src=ReadPackageSource
    if (-not $src) { return }
    if (-not (Test-Path -LiteralPath (Join-Path $src 'install.xml') -PathType Leaf)) {
        $roots=@(GetTree $src | Where-Object { $_.Name -eq 'install.xml' } | ForEach-Object { $_.DirectoryName } | Select-Object -Unique)
        if ($roots.Count -ne 1) { throw 'No unique install.xml. Select the exact ready-made LML package folder.' }
        $src=$roots[0]
    }
    $name=Split-Path -Leaf $src
    if ($name -like 'LSPDFR-package-*') { $name=Read-Host 'Name this vehicle pack (example BCSO-Gen9)' }
    if ($name -notmatch '^[a-zA-Z0-9][a-zA-Z0-9 _.-]{0,78}[a-zA-Z0-9]$' -or $name -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)') { throw 'Rename the extracted folder to a simple unique vehicle pack name (letters, numbers, dashes).' }
    $dest=Join-Path $lmlRoot $name
    if (Test-Path -LiteralPath $dest) { throw 'An LML package with that name already exists. It will not be overwritten.' }
    $files=@(GetTree $src)
    if (-not $files.Count) { throw 'Selected package is empty.' }
    foreach ($f in $files) {
        if ($f.Extension -in @('.exe','.dll','.asi','.msi','.bat','.cmd','.ps1','.vbs','.js','.lnk','.url','.oiv','.zip','.rar','.7z') -or $f.Name -in @('GTA5.exe','GTA5_Enhanced.exe')) { throw "Unsupported executable or nested archive in vehicle package: $($f.Name)" }
    }
    CheckSpace $files $dest
    Write-Host "Installing $($files.Count) files into $dest"
    if (-not (Confirm 'Copy this trusted, Enhanced-compatible vehicle pack?')) { return }
    AssertClosed
    CopyTree $src $dest
    CompareManifest @(Manifest $src) @(Manifest $dest)
    Write-Host 'LML package copied and verified. Enable it in LML Mod Manager, then test in Story Mode.' -ForegroundColor Green
    Write-Host 'Follow the author instructions for spawning vehicles and add matching DLSv2 configurations using option 4 if required.'
}

function FleetSetup {
    Write-Host 'Choose your fleet: BCSO, LSPD, or CHP-style SAHP.' -ForegroundColor Cyan
    Write-Host 'The listed originals predate Enhanced or do not establish Gen9 support; only install a verified Enhanced conversion.'
    Write-Host '1 Blaine County Sheriff Pack (11john11)'
    Write-Host '2 Los Santos Police Pack (DLS)'
    Write-Host '3 San Andreas Highway Patrol / CHP-style DLS'
    Write-Host '4 CHP-style SAHP non-ELS (Jacobmaate)'
    Write-Host '0 Back'
    $selection=Read-Host 'Fleet'
    switch ($selection) {
        '1' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/vehiclemodels/44735-non-els-dls-blaine-county-sheriff-pack-bcsd/' }
        '2' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/vehiclemodels/55635-dlsreplaceadd-on-los-santos-police-pack/' }
        '3' { Start-Process 'https://www.gta5-mods.com/uk/vehicles/san-andreas-highway-patrol-pack-add-on-dls-lods' }
        '4' { Start-Process 'https://www.gta5-mods.com/vehicles/sahp' }
        default { return }
    }
    Write-Host 'Confirm the author provides an Enhanced/Gen9 package or you have permission and a verified conversion.'
    Write-Host '1 Open Enhanced conversion guide; 2 Install already prepared LML mod; 3 Install already prepared OpenRPF mods folder; 0 Stop'
    switch (Read-Host 'Next step') {
        '1' { Start-Process 'https://www.lcpdfr.com/forums/topic/154702-guide-for-converting-eup-vehicles-to-enhanced-here/' }
        '2' { InstallLMLVehicle }
        '3' { InstallArchivePayload }
    }
}
function VerifyModPrereqs {
    AssertClosed; AssertGame
    if (-not (HasCore $game)) { throw 'Install LSPDFR Enhanced first (Easy Setup or option 2).' }
    $baseline=VerifyBackup
    AssertBuild $baseline
}
function InstallOpenRPF {
    VerifyModPrereqs
    Start-Process 'https://www.gta5-mods.com/tools/openrpf-openiv-asi-for-gta-v-enhanced/'
    Write-Host 'Choose the compatible OpenRPF manual package. Read ASI loader and ScriptHookV requirements; do not mix legacy loaders.'
    Addon
}
function PrepareVisualVArchive {
    VerifyModPrereqs
    if (-not (Test-Path -LiteralPath (Join-Path $game 'OpenRPF.asi') -PathType Leaf)) { throw 'Install Enhanced-compatible OpenRPF first (visual menu option 5).' }
    $src=Join-Path $backupGame 'update\update.rpf'
    $dest=Join-Path $game 'mods\update\update.rpf'
    AssertNoLinkPath $src; AssertNoLinkPath $dest
    if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { throw 'Backed-up update.rpf not found. Read the current VisualV Enhanced guide.' }
    if (Test-Path -LiteralPath $dest) { throw 'A modded update.rpf already exists. It will not be overwritten. Follow the author manual to merge files.' }
    CheckSpace @((Get-Item -LiteralPath $src)) $game
    if (-not (Confirm 'Create a separate clean archive copy in mods/update (original game stays untouched)?')) { return }
    AssertClosed
    $null=New-Item -ItemType Directory -Path (Split-Path -Parent $dest) -Force
    Copy-Item -LiteralPath $src -Destination $dest
    if ((Get-FileHash -LiteralPath $src).Hash -ne (Get-FileHash -LiteralPath $dest).Hash) { throw 'Archive copy hash failed.' }
    Write-Host 'Prepared verified mods/update/update.rpf. In CodeWalker follow VisualV author instructions and edit ONLY that copy.' -ForegroundColor Green
    Start-Process 'https://www.gta5-mods.com/uk/tools/visualv'
}
function InstallArchivePayload {
    VerifyModPrereqs
    if (-not (Test-Path -LiteralPath (Join-Path $game 'OpenRPF.asi') -PathType Leaf)) { throw 'Install compatible OpenRPF first (visual menu option 5).' }
    Write-Host 'Only install an author-prepared Enhanced/Gen9 mods folder with ready-to-use RPF files.'
    Write-Host 'Do NOT select a Legacy archive, raw vehicle files, OIV, FiveM resource folder, or original game folder.'
    Write-Host 'The copy never overwrites an existing mods archive. Any DLC list or archive merging must follow author instructions.'
    if (-not (Confirm 'Confirm this is a trusted, complete Enhanced OpenRPF payload' 'GEN9')) { return }
    $src=ReadPackageSource
    if (-not $src) { return }
    $roots=@()
    if ((Split-Path -Leaf $src) -eq 'mods') { $roots+= $src }
    $roots+=@(Get-ChildItem -LiteralPath $src -Directory -Recurse -Force | Where-Object { $_.Name -eq 'mods' } | ForEach-Object { $_.FullName })
    if ($roots.Count -ne 1) { throw 'Select the exact ready-made mods folder, not an installer or multiple packages.' }
    $src=$roots[0]
    $destRoot=Join-Path $game 'mods'
    $files=@(GetTree $src)
    if (-not $files.Count) { throw 'No files found.' }
    foreach ($f in $files) {
        $rel=$f.FullName.Substring($src.Length+1)
        if ($f.Extension -ne '.rpf' -or $rel -notmatch '^(update\\|x64[a-z0-9]*(?:\.rpf$|\\)|common\.rpf$)') { throw "Unexpected file in archive-only payload: $rel. Follow the mod's preparation instructions." }
        $target=Join-Path $destRoot $rel
        AssertNoLinkPath $target
        if (Test-Path -LiteralPath $target) { throw "Existing mod archive would be overwritten: $rel. Merge manually using CodeWalker." }
    }
    CheckSpace $files $game
    if (-not (Confirm "Copy $($files.Count) archives into the separate mods directory?")) { return }
    AssertClosed
    CopyTree $src $destRoot
    foreach ($f in $files) {
        $target=Join-Path $destRoot ($f.FullName.Substring($src.Length+1))
        if ((Get-FileHash -LiteralPath $f.FullName).Hash -ne (Get-FileHash -LiteralPath $target).Hash) { throw "Archive copy verification failed: $target" }
    }
    Write-Host 'Gen9 archive files copied and verified. Complete any mod registration from the author guide and test separately.' -ForegroundColor Green
}
function VisualMenu {
    Clear-Host
    Write-Host 'Made by Nagi Studios' -ForegroundColor Cyan
    Write-Host 'VISUAL AND WORLD UPGRADES - choose ONE base graphics overhaul' -ForegroundColor Cyan
    Write-Host '1 NaturalVision Enhanced (Razed Mods): lighting, weather, roads, vegetation; author requires a clean base.'
    Write-Host '2 VisualV Enhanced: weather, color and lighting; manual CodeWalker/OpenRPF install.'
    Write-Host '3 GTA V Remastered: Enhanced - more world detail and vegetation; select the Enhanced Story Mode package.'
    Write-Host '4 Satellite Map Legacy/Enhanced - optional map texture pack; check compatibility with base graphics mods.'
    Write-Host '5 Install OpenRPF (required for some manual archive mods)'
    Write-Host '6 Prepare clean mods/update/update.rpf for manual VisualV installation'
    Write-Host '7 Install already prepared Gen9 OpenRPF archive-only folder'
    Write-Host '8 NaturalVision Enhanced official single-player installation guide'
    Write-Host '9 CodeWalker official project (use required Gen9-capable build)'
    Write-Host '10 Vegetation reflection (Enhanced SP)'
    Write-Host '11 Realistic light reflections / night patrol settings'
    Write-Host '12 Emergency light reflection mod reference (legacy/unverified - DO NOT install blindly)'
    Write-Host '0 Back'
    switch (Read-Host 'Choose an option') {
        '1' { Start-Process 'https://razedmods.com/gtavenhanced'; Write-Host 'Follow the clean-game author guide; combining NVE with LSPDFR is not verified here. Do not stack NVE with VisualV.' }
        '2' { Start-Process 'https://www.gta5-mods.com/uk/tools/visualv'; Write-Host 'Follow the Enhanced manual instructions, not Legacy OIV. Option 6 prepares a clean archive copy.' }
        '3' { Start-Process 'https://www.gta5-mods.com/maps/gta-v-remastered-enhanced?TIlgR7SycsY=V4ujMgB'; Write-Host 'Use the Enhanced SINGLEPLAYER/SP release. Follow archive instructions; test world mods before adding more.' }
        '4' { Start-Process 'https://www.nexusmods.com/gta5enhanced/mods/801'; Write-Host 'Do not stack minimap texture mods; check the exact Enhanced release and requirements.' }
        '5' { InstallOpenRPF }
        '6' { PrepareVisualVArchive }
        '7' { InstallArchivePayload }
        '8' { Start-Process 'https://content.razedmods.com/readme/enhanced' }
        '9' { Start-Process 'https://github.com/dexyfex/CodeWalker' }
        '10' { Start-Process 'https://www.gta5-mods.com/misc/vegetation-reflection'; Write-Host 'Select the Enhanced Story Mode release v3 or compatible newer release. Follow author archive instructions.' }
        '11' { ReflectionGuide }
        '12' { Start-Process 'https://www.gta5-mods.com/misc/enhanced-emergency-lighting-reflections-and-coronas'; Write-Host 'This old visual mod is not verified on GTA V Enhanced. Use native RT and matching Gen9 DLS configs instead.' }
    }
}
function InstallGuidedPlugin([string]$url,[string]$name) {
    VerifyModPrereqs
    Write-Host "STEP: $name" -ForegroundColor Cyan
    Start-Process $url
    Write-Host 'Download the supported Enhanced release, and follow its requirements. Return here when the download finishes.'
    Write-Host 'This manager will open a file picker, extract your ZIP, and copy the actual mod files.'
    if (-not (Confirm 'Ready to select the official package?')) { return }
    $src=ReadRootAddon
    if (-not $src) { return }
    if (-not (Test-Path -LiteralPath (Join-Path $src 'Plugins') -PathType Container)) { throw 'Expected a game-root plugin payload with Plugins folder. Follow the author manual layout.' }
    if (-not (Confirm "Confirm $name is the intended mod and compatible with this Enhanced build")) { return }
    InstallPackage $src $false
}
function InstallScriptPayload([string]$url,[string]$name) {
    VerifyModPrereqs
    Start-Process $url
    Write-Host "$name - download the Enhanced-compatible ZIP."
    if (-not (Test-Path -LiteralPath (Join-Path $game 'ScriptHookV.dll') -PathType Leaf) -or -not (Test-Path -LiteralPath (Join-Path $game 'ScriptHookVDotNet3.dll') -PathType Leaf)) {
        Write-Host 'This mod needs Enhanced-compatible ScriptHookV AND ScriptHookVDotNet. Install the correct versions through Roleplay menu options 8 and 9 first.'
        return
    }
    Write-Host 'Do not combine multiple fuel, persistence, survival or vehicle-control mods with overlapping functions.'
    if (-not (Confirm 'Download complete, requirements installed and no conflicting mod present?')) { return }
    $src=ReadPackageSource
    if (-not $src) { return }
    $roots=@(Get-ChildItem -LiteralPath $src -Directory -Recurse -Force | Where-Object { $_.Name -eq 'scripts' } | ForEach-Object { $_.FullName })
    if ((Split-Path -Leaf $src) -eq 'scripts') { $roots+= $src }
    if ($roots.Count -gt 1) { throw 'Multiple script folders; choose the exact author-recommended scripts payload.' }
    if ($roots.Count -eq 1) { $src=$roots[0] }
    elseif (-not (Confirm "Confirm this folder only contains files intended for GTA scripts: $src")) { return }
    $files=@(GetTree $src)
    if (-not @($files | Where-Object { $_.Extension -in @('.dll','.cs','.vb') }).Count) { throw 'No .NET scripts found in selected folder.' }
    $dest=Join-Path $game 'scripts'
    AssertNoLinkPath $dest
    foreach ($f in $files) {
        if ($f.Extension -in @('.exe','.asi','.msi','.bat','.cmd','.ps1','.vbs','.lnk','.url','.rpf','.oiv','.zip','.rar','.7z')) { throw "Unexpected installer/archive: $($f.Name)" }
        $target=Join-Path $dest ($f.FullName.Substring($src.Length+1))
        AssertNoLinkPath $target
        if (Test-Path -LiteralPath $target) { throw "Existing script file would be overwritten: $target. Keep existing configs; follow update instructions manually." }
    }
    CheckSpace $files $game
    if (-not (Confirm "Copy $name files into GTA scripts?")) { return }
    AssertClosed
    CopyTree $src $dest
    foreach ($f in $files) {
        $target=Join-Path $dest ($f.FullName.Substring($src.Length+1))
        if ((Get-FileHash -LiteralPath $f.FullName).Hash -ne (Get-FileHash -LiteralPath $target).Hash) { throw "Script copy verification failed: $target" }
    }
    Write-Host "$name copied and verified. Test separately in Story Mode." -ForegroundColor Green
}
function ReflectionGuide {
    Write-Host 'NIGHT PATROL - REFLECTIONS' -ForegroundColor Cyan
    Write-Host 'For reflections on wet pavement, vehicles and windows:'
    Write-Host '1. In GTA Enhanced open Settings > Graphics.'
    Write-Host '2. Enable Ray Tracing and Ray Traced Reflections if your GPU supports them.'
    Write-Host '3. Set Reflection Quality high or very high; enable RT Global Illumination if performance allows.'
    Write-Host '4. Try the High Resolution RT Reflections option if available in your build and if FPS is comfortable.'
    Write-Host '5. Test at night in rain in Story Mode with a Gen9 non-ELS / DLS police vehicle.'
    Write-Host '6. For richer lighting/weather consider NaturalVision Enhanced OR VisualV Enhanced, not both.'
    Write-Host 'Emergency light bounce depends on the vehicle lighting/emissive setup and DLS configuration.'
    Write-Host 'Do not install old Legacy visualsettings.dat, carcols.ymt or ELS files blindly.'
    Write-Host 'No graphics settings are changed automatically because your GPU and preferred FPS are unknown.'
}
function RoleplayMenu {
    Clear-Host
    Write-Host 'Made by Nagi Studios' -ForegroundColor Cyan
    Write-Host 'FIVEM-STYLE SINGLEPLAYER POLICE ROLEPLAY (not an online server)' -ForegroundColor Cyan
    Write-Host '1 Policing Redefined - stops, searches, backup; replace STP/UB, do not stack'
    Write-Host '2 pdComp - in-game CAD/MDT, plates, records, reports and courts (community-tested; verify Enhanced)'
    Write-Host '3 SuperCallouts - Enhanced release, police incidents'
    Write-Host '4 Fumes - animated fuel and persistent tank (Enhanced)'
    Write-Host '5 Vehicle Functions - seatbelt, cruise control and vehicle controls (Enhanced)'
    Write-Host '6 Persistence Pro - save vehicles/garages (Enhanced; test conflict with LSPDFR)'
    Write-Host '7 PSRP Revamped - optional broad lifestyle and vehicle systems, separate profile recommended; LSPDFR compatibility unverified'
    Write-Host '8 ScriptHookV official page (Enhanced build)'
    Write-Host '9 Script Hook V .NET Enhanced release'
    Write-Host '10 EUP 9.10 San Andreas Mega Pack Enhanced (requires compatible EUP conversion)'
    Write-Host '11 ReportsPlus external MDT - reference; Legacy tag, do not install blindly'
    Write-Host '0 Back'
    switch (Read-Host 'Choose a mod') {
        '1' {
            Write-Host 'Policing Redefined replaces Stop The Ped and Ultimate Backup. Do not install together.'
            if (Confirm 'Confirm STP and Ultimate Backup are not installed') { InstallGuidedPlugin 'https://www.lcpdfr.com/downloads/gta5mods/scripts/52191-policing-redefined/' 'Policing Redefined' }
        }
        '2' {
            Write-Host 'Requires working Policing Redefined on Enhanced. Current download has a Legacy tag; community reports suggest it can run on Enhanced, but verify current release.'
            if (Confirm 'Policing Redefined is installed and tested; accept possible compatibility issues' 'TEST') { InstallGuidedPlugin 'https://www.lcpdfr.com/downloads/gta5mods/scripts/54106-pdcomp-police-computer/' 'pdComp' }
        }
        '3' { InstallGuidedPlugin 'https://www.lcpdfr.com/downloads/gta5mods/scripts/23995-supercallouts/' 'SuperCallouts' }
        '4' { InstallScriptPayload 'https://www.gta5-mods.com/uk/scripts/fumes-animated-fuel-mod' 'Fumes' }
        '5' { InstallScriptPayload 'https://www.gta5-mods.com/scripts/vehicle-functions-cruise-control-seatbelt-and-more' 'Vehicle Functions' }
        '6' { InstallScriptPayload 'https://www.gta5-mods.com/scripts/persistence-save-vehicles-enchanced' 'Persistence Pro' }
        '7' { Start-Process 'https://www.gta5-mods.com/es/scripts/psrp-revamped'; Write-Host 'Use separately; do not stack overlapping traffic, fuel, vehicle persistence or police systems.' }
        '8' { Start-Process 'https://www.dev-c.com/gtav/scripthookv/'; Write-Host 'Use the Enhanced release for your build. Follow the author documentation; do not overwrite RPH ASI loader without checking compatibility.' }
        '9' { Start-Process 'https://www.gta5-mods.com/tools/script-hook-v-net-enhanced'; Write-Host 'Use the Enhanced build; follow requirements and verify the correct folder. Use option 4 for a root-copy package if appropriate.' }
        '10' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/character/52437-eup-910-mf-san-andreas-mega-pack/'; Write-Host 'Requires an Enhanced-compatible EUP 9.10 base; use vehicle menu conversion guide.' }
        '11' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/scripts/46968-reportsplus-external-mdt-new-custom-reports/' }
    }
}
function EasySetup {
    Clear-Host
    Write-Host 'Made by Nagi Studios' -ForegroundColor Cyan
    Write-Host 'EASY SETUP - one step at a time' -ForegroundColor Green
    Write-Host 'We will back up your game, install LSPDFR, then offer one recommended plugin at a time.'
    Write-Host 'You download from official author pages; the manager extracts/copies and checks the files.'
    Write-Host 'Close GTA, RAGE and Rockstar Launcher before continuing. Story Mode only.'
    AssertClosed; AssertGame
    if (-not (Test-Path -LiteralPath $manifestFile)) {
        Backup
        if (-not (Test-Path -LiteralPath $manifestFile)) { Write-Host 'Backup not completed; setup stopped without modding.'; return }
    } else {
        Write-Host 'Existing clean backup found. It will be reused and not overwritten.'
        $baseline=VerifyBackup
        AssertBuild $baseline
    }
    if (-not (HasCore $game)) {
        Write-Host 'NEXT: Install LSPDFR Enhanced and bundled RAGE Plugin Hook.'
        InstallCore
        if (-not (HasCore $game)) { Write-Host 'Core installation not complete. Choose Easy Setup again when ready.'; return }
    } else { Write-Host 'Core LSPDFR files detected. Installation skipped.' }
    Write-Host 'Core setup complete. First test GTA in Story Mode with option 6.' -ForegroundColor Green
    Write-Host 'After testing, close GTA and the launcher. Return to Easy Setup to add more.'
    if (-not (Confirm 'Core has already been tested and works; continue adding optional plugins now?')) { return }
    $installedPlugins=@(GetTree (Join-Path $game 'Plugins') | Where-Object { $_.Extension -eq '.dll' } | ForEach-Object { $_.Name })
    if (-not ($installedPlugins -match 'policing.?redefined') -and (Confirm 'Install Policing Redefined (realistic stops and backup, not alongside STP/UB)?')) {
        if (Confirm 'Confirm Stop The Ped and Ultimate Backup are not installed') { InstallGuidedPlugin 'https://www.lcpdfr.com/downloads/gta5mods/scripts/52191-policing-redefined/' 'Policing Redefined' }
        Write-Host 'Test in Story Mode before the next plugin.'
        return
    }
    if (-not ($installedPlugins -match 'super.?callouts') -and (Confirm 'Install SuperCallouts (Enhanced police incidents)?')) {
        InstallGuidedPlugin 'https://www.lcpdfr.com/downloads/gta5mods/scripts/23995-supercallouts/' 'SuperCallouts'
        Write-Host 'Test in Story Mode before the next plugin.'
        return
    }
    Write-Host 'Next, use option 9 for BCSO/LSPD/SAHP; option 10 for visuals; option 11 for FiveM-style roleplay; option 12 for Christmas and weather; option 13 for custom photos.'
}
function WeatherRuntimeReady {
    foreach ($f in @('ScriptHookV.dll','ScriptHookVDotNet.asi','ScriptHookVDotNet3.dll')) {
        if (-not (Test-Path -LiteralPath (Join-Path $game $f) -PathType Leaf)) { return $false }
    }
    return $true
}
function CopyWeatherDependencies([string]$source,[string[]]$required,[string[]]$optional) {
    AssertClosed; AssertGame
    $files=@(GetTree $source)
    $list=@()
    foreach ($name in ($required+$optional)) {
        $matches=@($files | Where-Object { $_.Name -eq $name })
        if ($matches.Count -gt 1) { throw "Multiple copies of $name. Choose the precise Enhanced binary folder." }
        if ($matches.Count -eq 0) {
            if ($required -contains $name) { throw "Required runtime file not found: $name. Choose the official correct package." }
            continue
        }
        $target=Join-Path $game $name
        AssertNoLinkPath $target
        if (Test-Path -LiteralPath $target) {
            if ((Get-FileHash -LiteralPath $matches[0].FullName).Hash -ne (Get-FileHash -LiteralPath $target).Hash) { throw "Existing runtime differs: $name. Manager will not mix or overwrite runtime versions. Follow official update/loader instructions." }
        } else { $list+=$matches[0] }
    }
    if (-not $list.Count) { Write-Host 'The selected runtime files are already present.'; return }
    CheckSpace $list $game
    Write-Host 'The following new runtime files will be copied:'
    $list | ForEach-Object { Write-Host "  $($_.Name)" }
    if (-not (Confirm 'Install these official Enhanced-compatible runtime files?')) { return }
    AssertClosed
    foreach ($file in $list) {
        $target=Join-Path $game $file.Name
        if (Test-Path -LiteralPath $target) { throw "Unexpected existing file: $target" }
        Copy-Item -LiteralPath $file.FullName -Destination $target
        if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $target).Hash) { throw "Runtime verification failed: $target" }
    }
    Write-Host 'Runtime files copied and verified.' -ForegroundColor Green
}
function WeatherRuntimeSetup {
    VerifyModPrereqs
    if (-not (Test-Path -LiteralPath (Join-Path $game 'ScriptHookV.dll') -PathType Leaf)) {
        Start-Process 'https://www.dev-c.com/gtav/scripthookv/'
        Write-Host 'Download Script Hook V for your installed GTA Enhanced build, then choose its ZIP.'
        Write-Host 'The manager will copy ScriptHookV.dll. Do not mix or overwrite existing RAGE/ASI loaders.'
        if (-not (Confirm 'Official Enhanced Script Hook V download ready?')) { return }
        $payload=ReadPackageSource
        if (-not $payload) { return }
        CopyWeatherDependencies $payload @('ScriptHookV.dll') @()
        if (-not (Test-Path -LiteralPath (Join-Path $game 'ScriptHookV.dll') -PathType Leaf)) { return }
        Write-Host 'Confirm the ASI loader already installed for your Enhanced version with the ScriptHookV/RPH guide.'
        Write-Host 'If you need an ASI loader, install the author-recommended Enhanced loader manually. Do not install duplicate loaders.'
    }
    if (-not (WeatherRuntimeReady)) {
        Start-Process 'https://www.gta5-mods.com/uk/tools/script-hook-v-net-enhanced'
        Write-Host 'Download the Enhanced .NET release (not the Legacy Community build).'
        Write-Host 'Install the developer requirements such as .NET Framework 4.8 and Visual C++ x64 first.'
        if (-not (Confirm 'Official Script Hook V .NET Enhanced ZIP downloaded?')) { return }
        $payload=ReadPackageSource
        if (-not $payload) { return }
        CopyWeatherDependencies $payload @('ScriptHookVDotNet.asi','ScriptHookVDotNet2.dll','ScriptHookVDotNet3.dll','ScriptHookVDotNet.ini','MinHook.x64.dll') @()
    }
    if (WeatherRuntimeReady) {
        Write-Host 'Required runtime files detected. You must confirm their Enhanced build and ASI loader compatibility.' -ForegroundColor Green
    } else { Write-Host 'Runtime installation is incomplete. No weather controller has been installed.' -ForegroundColor Yellow }
}
function SetWeatherPreset([string]$preset,[bool]$evening=$false) {
    VerifyModPrereqs
    if ($preset -notin @('XMAS','SNOWLIGHT','BLIZZARD','RAIN','THUNDER','FOGGY','CLEAR','OVERCAST')) { throw 'Unknown weather preset.' }
    if (-not (WeatherRuntimeReady)) {
        Write-Host 'Weather controller requires Script Hook V and Script Hook V .NET Enhanced.'
        if (Confirm 'Let the manager guide you through installing the two required runtimes now?') { WeatherRuntimeSetup }
        if (-not (WeatherRuntimeReady)) { Write-Host 'Weather controller not installed; finish runtime setup first.'; return }
    }
    Write-Host 'This manager creates a small original Story Mode weather script. It does not change any base game files.'
    Write-Host 'Use only one weather controller at a time. Disable other trainer/weather lock features before enabling this preset.'
    Write-Host 'The script applies the weather at Story Mode start. Ctrl+Shift+F11 releases the weather lock during play.'
    if (-not (Confirm "Enable $preset weather (confirm compatible Enhanced runtimes and no conflicting weather controller)?")) { return }
    AssertClosed
    $scripts=Join-Path $game 'scripts'
    $target=Join-Path $scripts 'LSPDFRManagerWeather.3.cs'
    AssertNoLinkPath $target
    $marker='// GTA Enhanced LSPDFR Manager managed weather script v1'
    if (Test-Path -LiteralPath $target) {
        if ((Get-Content -LiteralPath $target -TotalCount 1) -ne $marker) { throw 'A file with the same name is not owned by the manager; it will not be overwritten.' }
    }
    $null=New-Item -ItemType Directory -Path $scripts -Force
    $code=@'
// GTA Enhanced LSPDFR Manager managed weather script v1
using System;
using System.Windows.Forms;
using GTA;
using GTA.Native;

public sealed class LSPDFRManagerWeather : Script
{
    private const string Preset = "__WEATHER__";
    private const bool Evening = __EVENING__;
    private bool applied = false;
    private bool released = false;
    public LSPDFRManagerWeather()
    {
        Interval = 3000;
        Tick += OnTick;
        KeyDown += OnKey;
        Aborted += OnAbort;
    }
    private bool IsOfflinePlayerReady()
    {
        return !Function.Call<bool>(Hash.NETWORK_IS_SESSION_ACTIVE)
            && Function.Call<bool>(Hash.IS_PLAYER_PLAYING, Function.Call<int>(Hash.PLAYER_ID));
    }
    private void OnTick(object sender, EventArgs e)
    {
        if (applied || released || !IsOfflinePlayerReady()) return;
        Function.Call(Hash.SET_WEATHER_TYPE_NOW_PERSIST, Preset);
        if (Evening) Function.Call(Hash.SET_CLOCK_TIME, 20, 30, 0);
        applied = true;
    }
    private void ReleaseWeather()
    {
        if (!applied || released || !IsOfflinePlayerReady()) return;
        Function.Call(Hash.CLEAR_OVERRIDE_WEATHER);
        Function.Call(Hash.CLEAR_WEATHER_TYPE_PERSIST);
        Function.Call(Hash.SET_WEATHER_TYPE_NOW, "CLEAR");
        released = true;
    }
    private void OnKey(object sender, KeyEventArgs e)
    {
        if (e.Control && e.Shift && e.KeyCode == Keys.F11) ReleaseWeather();
    }
    private void OnAbort(object sender, EventArgs e)
    {
        ReleaseWeather();
    }
}
'@
    $code=$code.Replace('__WEATHER__',$preset).Replace('__EVENING__',$(if ($evening) { 'true' } else { 'false' }))
    Set-Content -LiteralPath $target -Value $code -Encoding ASCII
    if ((Get-Content -LiteralPath $target -TotalCount 1) -ne $marker -or (Get-Content -LiteralPath $target -Raw) -notmatch ([regex]::Escape('"' + $preset + '"'))) { throw 'Weather script write verification failed.' }
    Write-Host "Weather controller installed: $preset" -ForegroundColor Green
    if ($evening) { Write-Host 'Starts at 20:30 for a festive night patrol; the clock continues normally.' }
    Write-Host 'Launch Story Mode using main menu 6. Actual snow coverage depends on the game and graphics mods.'
    Write-Host 'To remove it next time, close GTA and use Weather menu option 9.'
}
function DisableWeatherPreset {
    AssertClosed; AssertGame
    $target=Join-Path $game 'scripts\LSPDFRManagerWeather.3.cs'
    if (-not (Test-Path -LiteralPath $target -PathType Leaf)) { Write-Host 'Manager weather controller is already disabled.'; return }
    AssertNoLinkPath $target
    if ((Get-Content -LiteralPath $target -TotalCount 1) -ne '// GTA Enhanced LSPDFR Manager managed weather script v1') { throw 'Not a manager-owned weather script. No files changed.' }
    if (-not (Confirm 'Disable the manager weather preset and return to normal game weather after restart?')) { return }
    AssertClosed
    $disabled=$target+'.disabled-'+[guid]::NewGuid().ToString('N').Substring(0,8)
    [IO.File]::Move($target,$disabled)
    Write-Host 'Weather controller disabled. Restart Story Mode for normal weather; other weather mods may still control it.' -ForegroundColor Green
}
function WeatherMenu {
    Clear-Host
    Write-Host 'Made by Nagi Studios' -ForegroundColor Cyan
    Write-Host '====================================================' -ForegroundColor Green
    Write-Host '  CHRISTMAS / WEATHER - STORY MODE ONLY' -ForegroundColor Green
    Write-Host '====================================================' -ForegroundColor Green
    $weatherFile=Join-Path $game 'scripts\LSPDFRManagerWeather.3.cs'
    if (Test-Path -LiteralPath $weatherFile -PathType Leaf) { Write-Host 'Manager weather script: installed' -ForegroundColor Cyan } else { Write-Host 'Manager weather script: not installed' }
    Write-Host '[1] CHRISTMAS NIGHT - XMAS snow and evening start (recommended)' -ForegroundColor Green
    Write-Host '[2] Christmas snow - XMAS, normal clock'
    Write-Host '[3] Light snow'
    Write-Host '[4] Blizzard'
    Write-Host '[5] Rain (wet roads and reflection patrols)'
    Write-Host '[6] Thunderstorm'
    Write-Host '[7] Fog'
    Write-Host '[8] Clear weather'
    Write-Host '[9] Disable manager weather script / return to normal'
    Write-Host '[10] Guided install of weather runtimes'
    Write-Host '[11] Simple Trainer (Enhanced-compatible release, alternative weather control)'
    Write-Host '[12] Realistic Weather Effects Unleashed (Enhanced, manual graphics add-on)'
    Write-Host '[13] Random Weather Progression (Enhanced, alternative to this controller)'
    Write-Host '[14] Christmas decorations reference (older maps, Enhanced compatibility unverified)'
    Write-Host '[15] Christmas night reflections / graphics settings'
    Write-Host '[0] Back'
    switch (Read-Host 'Choose a weather option') {
        '1' { SetWeatherPreset 'XMAS' $true }
        '2' { SetWeatherPreset 'XMAS' }
        '3' { SetWeatherPreset 'SNOWLIGHT' }
        '4' { SetWeatherPreset 'BLIZZARD' }
        '5' { SetWeatherPreset 'RAIN' }
        '6' { SetWeatherPreset 'THUNDER' }
        '7' { SetWeatherPreset 'FOGGY' }
        '8' { SetWeatherPreset 'CLEAR' }
        '9' { DisableWeatherPreset }
        '10' { WeatherRuntimeSetup }
        '11' { Start-Process 'https://www.gta5-mods.com/id/tools/simple-trainer-for-gtav'; Write-Host 'Use the Enhanced release and the weather menu. Disable the manager weather script before locking trainer weather.' }
        '12' { Start-Process 'https://www.gta5-mods.com/misc/realistic-effects-unleashed-beta-oiv'; Write-Host 'Select Enhanced edition and follow its manual instructions. Do not blindly stack weather/lighting files with NVE or VisualV.' }
        '13' { Start-Process 'https://www.nexusmods.com/gta5enhanced/mods/2147'; Write-Host 'Author tested on Enhanced Story Mode. Disable manager weather before using this alternative; install confirmed ASI via option 4 if appropriate.' }
        '14' { Start-Process 'https://www.gta5-mods.com/maps/gta-v-christmas-decoration-menyoo'; Write-Host 'Older decoration map, NOT verified for Enhanced. Only install a verified Gen9-compatible conversion with the authors required tools.' }
        '15' { ReflectionGuide }
    }
}
function PhotoRuntimeReady {
    return ((Test-Path -LiteralPath (Join-Path $game 'ScriptHookV.dll') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $game 'dinput8.dll') -PathType Leaf))
}
function PhotoRuntimeSetup {
    VerifyModPrereqs
    if (-not (Test-Path -LiteralPath (Join-Path $game 'ScriptHookV.dll') -PathType Leaf)) {
        Start-Process 'https://www.dev-c.com/gtav/scripthookv/'
        Write-Host 'Download the official Script Hook V release for your exact GTA Enhanced build.'
        if (-not (Confirm 'Official ZIP ready?')) { return }
        $src=ReadPackageSource
        if (-not $src) { return }
        CopyWeatherDependencies $src @('ScriptHookV.dll') @()
    }
    if (-not (Test-Path -LiteralPath (Join-Path $game 'dinput8.dll') -PathType Leaf)) {
        Start-Process 'https://www.gta5-mods.com/tools/openrpf-openiv-asi-for-gta-v-enhanced/'
        Write-Host 'Read the current Enhanced ASI loader instructions. Do not install duplicate or Legacy ASI loaders.'
        Write-Host 'Install the compatible loader per the author before returning to Photography.'
    }
    if (PhotoRuntimeReady) {
        Write-Host 'Script Hook V and dinput8.dll found. Confirm their build compatibility before use.' -ForegroundColor Green
    } else { Write-Host 'Required runtime files are missing.' -ForegroundColor Yellow }
}
function InstallPhotoAddon([bool]$menyoo=$false) {
    VerifyModPrereqs
    if (-not (PhotoRuntimeReady)) {
        Write-Host 'Photo add-ons require a compatible Script Hook V and Enhanced ASI loader.'
        if (Confirm 'Guide me through the runtime setup now?') { PhotoRuntimeSetup }
        if (-not (PhotoRuntimeReady)) { return }
    }
    if ($menyoo) {
        Start-Process 'https://www.gta5-mods.com/scripts/menyoo-2-0'
        Write-Host 'Download Menyoo 2.0 for Enhanced. Read its OpenRPF ASI loader and Windows 11 DirectStorage fix requirements.'
        Write-Host 'Do not mix old Menyoo builds or use a second trainer with conflicting keys.'
        Write-Host 'Use Object Spooner to position characters, vehicles and props. F8 opens Menyoo.'
    } else {
        Start-Process 'https://www.nexusmods.com/gta5enhanced/mods/1491'
        Write-Host 'Download Photo Mode Enhanced by Infrash from Nexus Mods; sign in if required.'
        Write-Host 'Free camera and slow motion for custom screenshots. Use the controls in the author readme.'
        Write-Host 'Do not run two free camera / slow motion mods together.'
    }
    Write-Host 'If the download is RAR or 7z, extract it outside GTA first, then select the extracted folder.'
    if (-not (Confirm 'I downloaded the Enhanced package, read the author instructions and verified compatibility with my GTA build')) { return }
    $src=ReadPackageSource
    if (-not $src) { return }
    $asis=@(GetTree $src | Where-Object {
        if ($menyoo) { $_.Name -eq 'Menyoo.asi' }
        else { $_.Extension -eq '.asi' -and $_.BaseName -match 'photo|freecam' }
    })
    if ($asis.Count -ne 1) { throw 'Cannot identify one expected photo/scene ASI. Pick the precise author-approved root-copy folder, or follow the manual instructions instead.' }
    $root=$asis[0].DirectoryName
    if ($menyoo -and -not (Test-Path -LiteralPath (Join-Path $root 'menyooStuff') -PathType Container)) { throw 'Menyoo data folder not found alongside Menyoo.asi. Choose the complete Enhanced package.' }
    # These are optional add-ons. Never let a bundled runtime overwrite another loader.
    $runtimeNames=@('ScriptHookV.dll','dinput8.dll','ScriptHookVDotNet.asi','ScriptHookVDotNet2.dll','ScriptHookVDotNet3.dll','OpenRPF.asi','version.dll','dsound.dll','dxgi.dll','d3d11.dll','d3d12.dll')
    $payloadFiles=@(GetTree $root)
    $bundled=@($payloadFiles | Where-Object { $_.Name -in $runtimeNames -or $_.Extension -eq '.exe' -or ($_.Extension -eq '.asi' -and $_.FullName -ne $asis[0].FullName) })
    if ($bundled.Count) { throw 'The payload includes extra executables, loaders or ASIs. Do not overwrite working runtimes; select only the author-approved mod files or follow manual instructions.' }
    InstallPackage $root $false
    Write-Host 'Test in Story Mode, preferably off duty and outside callouts. Return here for photo controls and screenshot folder.'
}
function PhotoGuide {
    Write-Host 'CUSTOM PATROL PHOTO GUIDE' -ForegroundColor Cyan
    Write-Host '1. Launch modded Story Mode through option 6; finish any active police callout first.'
    Write-Host '2. Optional: use Menyoo (F8) and Object Spooner to place patrol cars, officers and props.'
    Write-Host '3. Open Photo Mode Enhanced using its author-documented controls; frame your picture with free camera / slow motion.'
    Write-Host '4. If necessary, hide the HUD/radar via GTA display settings. Restore them before resuming patrol.'
    Write-Host '5. Take a screenshot with Windows + Print Screen (usual location: Pictures\Screenshots).'
    Write-Host '   If that does not work, use Windows + Shift + S or Xbox Game Bar (Windows + Alt + Print Screen).'
    Write-Host '6. Try Christmas Night (weather option 1), blue/red lights, or rainy roads (weather option 5).'
    Write-Host '   Enable ray-traced reflections only if supported. Avoid overlapping time/weather locks and active callouts.'
    Write-Host 'Exit camera mode and restore normal game speed before resuming police duties.'
}
function PhotoMenu {
    Clear-Host
    Write-Host 'Made by Nagi Studios' -ForegroundColor Cyan
    Write-Host 'CUSTOM PHOTOS / CINEMATIC PATROL SHOTS - STORY MODE ONLY' -ForegroundColor Cyan
    Write-Host '[1] Photo Mode Enhanced - free camera and slow motion (recommended)'
    Write-Host '[2] Menyoo 2.0 Enhanced - custom cars, officers, props and poses'
    Write-Host '[3] Guided Script Hook V / ASI loader setup'
    Write-Host '[4] How to create and save custom police photos'
    Write-Host '[5] Open Windows screenshot folder'
    Write-Host '[6] Christmas, snow, rain and nighttime photo weather'
    Write-Host '[7] Ray-traced light reflections / graphics guide'
    Write-Host '[0] Back'
    switch (Read-Host 'Choose an option') {
        '1' { InstallPhotoAddon }
        '2' { InstallPhotoAddon $true }
        '3' { PhotoRuntimeSetup }
        '4' { PhotoGuide }
        '5' {
            $folder=Join-Path ([Environment]::GetFolderPath('MyPictures')) 'Screenshots'
            if (Test-Path -LiteralPath $folder -PathType Container) { Invoke-Item -LiteralPath $folder }
            else {
                Write-Host "Screenshots folder not found yet: $folder"
                Write-Host 'Take your first screenshot. Xbox Game Bar captures may be under Videos\Captures.'
            }
        }
        '6' { WeatherMenu }
        '7' { ReflectionGuide }
    }
}
function Catalog {
    Clear-Host
    Write-Host 'Made by Nagi Studios' -ForegroundColor Cyan
    Write-Host 'VIDEO MOD CHECKLIST - verify each Enhanced-compatible release' -ForegroundColor Cyan
    Write-Host 'Vehicles/world: Thero ELS State Wide Services Pack v2.0 (Legacy only), DLS and Gen9 vehicle packs (option 9); Sky FHP/SHP Pack; NPCAI; Realistic Road Grip; Real Vehicles and Logos; Lively World Expansion; Dispatch and Scanner.'
    Write-Host 'Equipment: Whelen CenCom Sapphire Howler; Gun Sounds; ELS (Legacy only); DLS; EUP Menu; EUP Law & Order; EUP Serve & Rescue (S&R); EUP to UB; EUPFR Ultimate Edition; SUP (confirm exact title); Spotlight; ClearthewayV; KTFDO; Auto siren cutout.'
    Write-Host 'Plugins: Callout Interface; CommonDataFramework; MTFO; RadioRealismFR; Riskier Traffic Stops; GrammarPolice; Simple HUD; Persistent Wheels; Simple Trainer.'
    Write-Host 'Callouts: 686; Deryll; BLK Highway; Kuchera; Qwaned; Super; TAGs; United; Yobbin.'
    Write-Host 'BejoIjo: ALPR Lite; Ultimate Backup; Stop the Ped; Speed Radar Lite; CompuLite.'
    Write-Host 'Tools: Gameconfig; HeapAdjuster; ResourceAdjuster; Packfile Limit Adjuster.'
    Write-Host 'Extra requested: LSPDFR Enhanced REBORN (unsupported on Enhanced).'
    Write-Host ''
    Write-Host '1 Original video and author links'
    Write-Host '2 LCPDFR mod downloads (EUP, callouts and plugins)'
    Write-Host '3 HeapAdjuster Enhanced'
    Write-Host '4 Packfile Limit Adjuster Enhanced'
    Write-Host '5 Reborn developer download (experimental)'
    Write-Host '6 Enhanced preview / DirectStorage instructions'
    Write-Host '7 Script Hook V official site (only if required)'
    Write-Host '8 EUP Menu / Law & Order / EUPFR official pages'
    Write-Host '0 Back'
    switch (Read-Host 'Open link') {
        '1' { Start-Process $videoUrl }
        '2' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/' }
        '3' { Start-Process 'https://www.gta5-mods.com/tools/heapadjuster-enhanced' }
        '4' { Start-Process 'https://www.gta5-mods.com/scripts/packfile-limit-adjuster-enhanced' }
        '5' { Start-Process $rebornUrl }
        '6' { Start-Process $baseUrl }
        '7' { Start-Process 'https://www.dev-c.com/gtav/scripthookv/' }
        '8' {
            Write-Host 'These published EUP versions may target Legacy. Check the author for an Enhanced-compatible version before using.'
            Write-Host '1 EUP Menu; 2 EUP Law & Order; 3 EUPFR Ultimate Edition; 4 Serve & Rescue / SUP search'
            switch (Read-Host 'Choose EUP link') {
                '1' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/scripts/13245-eup-menu' }
                '2' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/character/8151-emergency-uniforms-pack-law-order/' }
                '3' { Start-Process 'https://www.lcpdfr.com/downloads/gta5mods/datafile/32429-eupfr-ultimate-edition/' }
                '4' { Start-Process 'https://www.lcpdfr.com/search/?q=EUP' }
            }
        }
    }
    Write-Host 'Never install a Legacy-only package in Enhanced. Do not install all limit adjusters without a specific need.'
}
try {
    Write-Host 'Made by Nagi Studios' -ForegroundColor Cyan
    $game=FindGame
    if (-not $game) { return }
    AssertGame
    if (Inside (CleanPath $env:GTA_MANAGER_SELF) $game) { throw 'Move this BAT outside the GTA game folder before running.' }
    $backupRoot=$game+'.LSPDFR-clean-backup'
    $backupGame=Join-Path $backupRoot 'game'
    $manifestFile=Join-Path $backupRoot 'SHA256.csv'
    Set-Location -LiteralPath $env:USERPROFILE
    while ($true) {
        Clear-Host
        Write-Host 'Made by Nagi Studios' -ForegroundColor Cyan
        Write-Host '====================================================' -ForegroundColor Green
        Write-Host '  GTA V ENHANCED / ROCKSTAR - LSPDFR MOD MANAGER' -ForegroundColor Green
        Write-Host '====================================================' -ForegroundColor Green
        Write-Host "Game:   $game"
        Write-Host "Backup: $backupRoot"
        Write-Host ''
        Write-Host '[S] EASY SETUP (recommended - guides you one step at a time)' -ForegroundColor Green
        Write-Host '[1] Create verified full clean backup'
        Write-Host '[2] Install official LSPDFR Enhanced + RAGE Plugin Hook'
        Write-Host '[3] Video mods / EUP / SUP / add-on checklist and links'
        Write-Host '[4] Install compatible add-on (ZIP or folder)'
        Write-Host '[5] Install Reborn manually (EXPERIMENTAL)'
        Write-Host '[6] Launch modded Story Mode with RAGE Plugin Hook'
        Write-Host '[7] Restore original GTA (keeps old installation)'
        Write-Host '[8] Verify clean GTA before opening Rockstar Launcher'
        Write-Host '[9] ELS / DLS vehicle packs, BCSO, LSPD and CHP / SAHP'
        Write-Host '[10] Graphics, map and world upgrades'
        Write-Host '[11] FiveM-style singleplayer roleplay mods'
        Write-Host '[12] Christmas / Snow / Weather (automatic controller)' -ForegroundColor Green
        Write-Host '[13] Custom photos / cinematic patrol photography' -ForegroundColor Green
        Write-Host '[0] Exit'
        Write-Host ''
        $choice=Read-Host 'Select option'
        if ($choice -eq '0') { break }
        try {
            switch ($choice) {
                'S' { EasySetup }
                '1' { Backup }
                '2' { InstallCore }
                '3' { Catalog }
                '4' { Addon }
                '5' { Addon $true }
                '6' { LaunchMod }
                '7' { Restore }
                '8' { CleanCheck }
                '9' { VehicleMenu }
                '10' { VisualMenu }
                '11' { RoleplayMenu }
                '12' { WeatherMenu }
                '13' { PhotoMenu }
                default { Write-Host 'Unknown option.' }
            }
        } catch {
            Write-Host ('STOPPED: '+$_.Exception.Message) -ForegroundColor Red
            Write-Host 'If files were partly copied, do not launch. Keep the backup and use Restore if needed.'
            Write-Host 'If access was denied, close the game/launcher and run the BAT as administrator from outside GTA.'
        }
        $null=Read-Host 'Press Enter to return to the menu'
    }
} catch { Write-Host $_.Exception.Message -ForegroundColor Red; $null=Read-Host 'Press Enter to exit' }
finally { $mutex.ReleaseMutex(); $mutex.Dispose() }
