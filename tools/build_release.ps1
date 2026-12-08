param(
    [Parameter(Mandatory)][string]$Notes,
    [string]$OutputDirectory = (Join-Path ([IO.Path]::GetTempPath()) 'target-strength-releases')
)
$ErrorActionPreference = 'Stop'
$source = Split-Path $PSScriptRoot -Parent
$code = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $source 'target_strength_app.m')
$match = [regex]::Match($code, "(?m)^versionTag = '(v[0-9]+(?:\.[0-9]+){1,2})';")
if (!$match.Success) { throw 'Cannot determine the App release version.' }
$version = $match.Groups[1].Value
$dest = Join-Path $OutputDirectory $version
New-Item -ItemType Directory -Path $dest -ErrorAction Stop | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = Join-Path $dest 'target-strength-app.zip'
$archive = [IO.Compression.ZipFile]::Open($zip,'Create',[Text.Encoding]::UTF8)
try {
    if ($code -notmatch '\Afunction target_strength_app\r?\n') { throw 'Unexpected App entry point.' }
    foreach ($file in @('target_strength_app.m','声学目标强度分析App使用指南.md','脉冲维高通滤波逐行讲解.md')) {
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $archive,(Join-Path $source $file),$file,'Optimal') | Out-Null
    }
} finally { $archive.Dispose() }
$manifest = [ordered]@{version=$version; notes=$Notes; sha256=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLowerInvariant()}
[IO.File]::WriteAllText((Join-Path $dest 'target-strength-update.json'),($manifest | ConvertTo-Json),[Text.UTF8Encoding]::new($false))
Get-ChildItem -LiteralPath $dest | Select-Object Name,Length,FullName
