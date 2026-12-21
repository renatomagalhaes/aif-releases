#requires -Version 5.1
[CmdletBinding()]
param(
    [string]$Version,
    [string]$InstallDir,
    [switch]$NoModifyPath
)
$ErrorActionPreference = 'Stop'

function Add-AifPath([string]$Current, [string]$Directory) {
    foreach ($entry in $Current.Split(';')) {
        $expanded = [Environment]::ExpandEnvironmentVariables($entry.Trim().Trim('"'))
        if ($expanded.TrimEnd('\', '/') -ieq $Directory.TrimEnd('\', '/')) { return $Current }
    }
    if (!$Current) { return $Directory }
    return "$Directory;$Current"
}

function Install-AifPackage([string]$Tag, [string]$Directory) {
    if ($Tag -cnotmatch '^v[0-9]+\.[0-9]+\.[0-9]+$') { throw 'Versao invalida. Exemplo: v1.4.0' }
    $archive = "ai-framework_$($Tag.Substring(1))_windows_amd64.zip"
    $url = "https://github.com/renatomagalhaes/aif-releases/releases/download/$Tag"
    $stage = Join-Path $Directory ('.aif-' + [guid]::NewGuid().ToString('N'))
    $exe = Join-Path $Directory 'ai-framework.exe'
    $aliasFile = Join-Path $Directory 'aif.cmd'
    $wrapper = '@echo off' + "`r`n" + '"%~dp0ai-framework.exe" %*' + "`r`n"
    if ((Test-Path -LiteralPath (Join-Path $Directory 'aif.exe')) -or
        ((Test-Path -LiteralPath $aliasFile) -and [IO.File]::ReadAllText($aliasFile) -cne $wrapper)) {
        throw 'Atalho aif existente nao gerenciado. Escolha outra pasta com -InstallDir.'
    }
    [void][IO.Directory]::CreateDirectory($stage)
    try {
        $zip = Join-Path $stage $archive
        $checks = Join-Path $stage 'checksums.txt'
        Invoke-WebRequest -UseBasicParsing -Uri "$url/$archive" -OutFile $zip
        Invoke-WebRequest -UseBasicParsing -Uri "$url/checksums.txt" -OutFile $checks
        $pattern = '^([a-fA-F0-9]{64})\s+\*?' + [regex]::Escape($archive) + '$'
        $entries = @(Get-Content -LiteralPath $checks | Where-Object { $_ -cmatch $pattern })
        if ($entries.Count -ne 1 -or ($entries[0] -split '\s+')[0] -ine (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash) {
            throw 'SHA-256 ausente, duplicado ou incorreto.'
        }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $package = [IO.Compression.ZipFile]::OpenRead($zip)
        $next = Join-Path $stage 'ai-framework.exe'
        try {
            $files = @($package.Entries | Where-Object { $_.FullName -ceq 'ai-framework.exe' })
            if ($files.Count -ne 1 -or $files[0].Length -le 0) { throw 'Executavel ausente ou invalido.' }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($files[0], $next)
        } finally { $package.Dispose() }
        if ([IO.File]::Exists($exe)) {
            [IO.File]::Replace($next, $exe, (Join-Path $stage 'previous.exe'))
        } else {
            [IO.File]::Move($next, $exe)
        }
        if (![IO.File]::Exists($aliasFile)) {
            $newAlias = Join-Path $stage 'aif.cmd'
            [IO.File]::WriteAllText($newAlias, $wrapper, [Text.Encoding]::ASCII)
            [IO.File]::Move($newAlias, $aliasFile)
        }
    } finally {
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
}

if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { throw 'Use install.sh em Linux ou macOS.' }
if (![Environment]::Is64BitOperatingSystem) { throw 'Windows x64 necessario.' }
if (!$InstallDir) { $InstallDir = Join-Path $env:LOCALAPPDATA 'AI Framework\bin' }
$InstallDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($InstallDir)
if ($InstallDir -match '[;\r\n]') { throw 'Diretorio incompativel com PATH.' }
if (!$Version) {
    $Version = (Invoke-RestMethod -Uri 'https://api.github.com/repos/renatomagalhaes/aif-releases/releases/latest').tag_name
}
Install-AifPackage $Version $InstallDir
if (!$NoModifyPath -and $env:AIF_NO_MODIFY_PATH -ne '1' -and !$env:CI) {
    $current = [Environment]::GetEnvironmentVariable('Path', 'User')
    $updated = Add-AifPath $current $InstallDir
    if ($updated -cne $current) {
        [Environment]::SetEnvironmentVariable('Path', $updated, 'User')
    }
    $env:Path = Add-AifPath $env:Path $InstallDir
    Write-Host "AI Framework $Version instalado em $InstallDir. Confira com aif version."
    Write-Host 'Reabra outros terminais e o VS Code para carregar o PATH.'
} else {
    Write-Host "AI Framework $Version instalado em $InstallDir sem alterar o PATH."
}
