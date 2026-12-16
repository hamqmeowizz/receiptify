# Optional Windows-only workaround for Flutter's plugin symlink restriction.
# Run flutter pub get once to generate metadata, run this script, then rerun
# flutter pub get. Only ignored project-local junctions are created.
$ErrorActionPreference = 'Stop'
$phase10Project = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$phase10Metadata = Join-Path $phase10Project '.flutter-plugins-dependencies'
if (-not (Test-Path -LiteralPath $phase10Metadata)) {
    throw 'Run flutter pub get first to generate plugin metadata.'
}
$phase10Plugins = (Get-Content -LiteralPath $phase10Metadata -Raw | ConvertFrom-Json).plugins
foreach ($phase10Platform in @('windows', 'linux')) {
    $phase10Links = Join-Path $phase10Project "$phase10Platform\flutter\ephemeral\.plugin_symlinks"
    if (-not [System.IO.Path]::GetFullPath($phase10Links).StartsWith($phase10Project + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
        throw 'Plugin link directory escaped the project.'
    }
    New-Item -ItemType Directory -Path $phase10Links -Force | Out-Null
    foreach ($phase10Plugin in $phase10Plugins.$phase10Platform) {
        if ($phase10Plugin.name -notmatch '^[a-zA-Z0-9_]+$') { throw 'Invalid plugin name.' }
        $phase10Link = Join-Path $phase10Links $phase10Plugin.name
        $phase10Target = [System.IO.Path]::GetFullPath($phase10Plugin.path)
        if (-not (Test-Path -LiteralPath $phase10Target -PathType Container)) { throw 'Plugin cache directory is missing.' }
        if (Test-Path -LiteralPath $phase10Link) {
            $phase10Existing = Get-Item -LiteralPath $phase10Link -Force
            if ($phase10Existing.LinkType -notin @('Junction', 'SymbolicLink')) { throw 'Refusing to replace an ordinary directory.' }
            $phase10ExistingTarget = [System.IO.Path]::GetFullPath($phase10Existing.Target[0])
            if ($phase10ExistingTarget.TrimEnd('\') -ne $phase10Target.TrimEnd('\')) { throw 'Existing plugin link points elsewhere; inspect manually.' }
        } else {
            New-Item -ItemType Junction -Path $phase10Link -Target $phase10Target | Out-Null
        }
    }
}
Write-Output 'Project-local plugin junctions are ready. Run flutter pub get again.'
