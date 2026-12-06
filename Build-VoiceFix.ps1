#requires -Version 7.4
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string] $GameRoot,

    [Parameter(Mandatory)]
    [string] $DreamVoiceArchive,

    [Parameter(Mandatory)]
    [string] $WolvenKitCli,

    [string] $OutputDirectory = (Join-Path $PWD 'dist')
)

$ErrorActionPreference = 'Stop'
$gamePath = (Resolve-Path -LiteralPath $GameRoot).ProviderPath
$dreamVoicePath = (Get-Item -LiteralPath $DreamVoiceArchive).FullName
$cliPath = (Get-Item -LiteralPath $WolvenKitCli).FullName
$gameExe = Get-Item -LiteralPath (Join-Path $gamePath 'bin/x64/Cyberpunk2077.exe')
$stockArchive = Get-Item -LiteralPath (Join-Path $gamePath 'archive/pc/content/lang_ru_voice.archive')
if ($gameExe.VersionInfo.ProductVersion -notmatch '^2\.50?(?:$|\s)') {
    throw "Скрипт рассчитан на Cyberpunk 2077 2.50. Найдена версия $($gameExe.VersionInfo.ProductVersion)."
}

$archiveName = '###_DreamVoice_Voice_Fix_2.50'
$zipName = 'DreamVoice_Voice_Fix_2.50.zip'
$outputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
$outputZip = Join-Path $outputPath $zipName
if (Test-Path -LiteralPath $outputZip) {
    throw "Файл уже существует: $outputZip. Укажите новую папку вывода."
}

function Invoke-WolvenKit {
    param([string[]] $Arguments)

    & $cliPath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "WolvenKit вернул код $LASTEXITCODE при выполнении команды $($Arguments[0])."
    }
}

$voiceMaps = [ordered]@{
    'voiceovermap_1.json' = 1362
    'voiceovermap_holocall.json' = 443
}
$resourcePattern = '(?i)^base\\localization\\(ru-ru\.lipmap|ru-ru\\voiceovermap(?:_1|_holocall)\.json)$'
$temporaryDirectory = [IO.Directory]::CreateTempSubdirectory('dreamvoice-voice-fix-')
$previousPath = $env:PATH
$env:PATH = (Join-Path $gamePath 'bin/x64') + [IO.Path]::PathSeparator + $previousPath
try {
    $buildRoot = $temporaryDirectory.FullName
    $stockJson = Join-Path $buildRoot 'stock-json'
    $dreamVoiceJson = Join-Path $buildRoot 'dreamvoice-json'
    $mapsJson = Join-Path $buildRoot 'voice-maps'
    $resourceRoot = Join-Path $buildRoot $archiveName
    $localization = Join-Path $resourceRoot 'base/localization'
    $voiceResources = Join-Path $localization 'ru-ru'
    $package = Join-Path $buildRoot 'package'
    foreach ($directory in $stockJson, $dreamVoiceJson, $mapsJson, $voiceResources, $package) {
        [IO.Directory]::CreateDirectory($directory) | Out-Null
    }

    foreach ($inputArchive in @(
        @{ Path = $stockArchive.FullName; Output = $stockJson }
        @{ Path = $dreamVoicePath; Output = $dreamVoiceJson }
    )) {
        $extracted = Join-Path $inputArchive.Output 'extracted'
        Invoke-WolvenKit -Arguments @('unbundle', $inputArchive.Path, '-r', $resourcePattern, '-o', $extracted, '-v', 'Minimal')
        Invoke-WolvenKit -Arguments @('cr2w', $extracted, '-s', '-o', $inputArchive.Output, '-v', 'Minimal')
    }

    foreach ($name in $voiceMaps.Keys) {
        $jsonName = "$name.json"
        $stock = Get-Content -LiteralPath (Join-Path $stockJson $jsonName) -Raw | ConvertFrom-Json -AsHashtable
        $dreamVoice = Get-Content -LiteralPath (Join-Path $dreamVoiceJson $jsonName) -Raw | ConvertFrom-Json -AsHashtable
        $stockMap = $stock.Data.RootChunk.root.Data
        $dreamVoiceMap = $dreamVoice.Data.RootChunk.root.Data
        $existingIds = [Collections.Generic.HashSet[string]]::new([string[]]$dreamVoiceMap.entries.stringId)
        $newEntries = @($stockMap.entries | Where-Object { !$existingIds.Contains($_.stringId) })
        if ($newEntries.Count -ne $voiceMaps[$name]) {
            throw "В $name найдено $($newEntries.Count) новых записей, ожидалось $($voiceMaps[$name]). Проверьте версии игры и DreamVoice."
        }

        $dreamVoiceMap.entries = @($dreamVoiceMap.entries) + $newEntries
        ConvertTo-Json -InputObject $dreamVoice -Depth 50 -Compress |
            Set-Content -LiteralPath (Join-Path $mapsJson $jsonName) -Encoding utf8NoBOM
        Write-Host "${name}: восстановлено $($newEntries.Count) записей."
    }

    $lipJson = 'ru-ru.lipmap.json'
    $stock = Get-Content -LiteralPath (Join-Path $stockJson $lipJson) -Raw | ConvertFrom-Json -AsHashtable
    $dreamVoice = Get-Content -LiteralPath (Join-Path $dreamVoiceJson $lipJson) -Raw | ConvertFrom-Json -AsHashtable
    $stockLip = $stock.Data.RootChunk
    $dreamVoiceLip = $dreamVoice.Data.RootChunk
    $scenes = [Collections.Generic.SortedDictionary[uint64, object]]::new()

    # Индекс сцены общий для путей, анимаций и данных предпросмотра.
    foreach ($map in $dreamVoiceLip, $stockLip) {
        if ($map.scenePaths.Count -ne $map.sceneEntries.Count -or
            $map.scenePaths.Count -ne $map.scenePreviewPaths.Count) {
            throw 'В карте анимации губ не совпадает количество путей и сцен.'
        }
    }
    for ($index = 0; $index -lt $dreamVoiceLip.scenePaths.Count; $index++) {
        $scenes.Add([uint64]$dreamVoiceLip.scenePaths[$index], @{
            Entry = $dreamVoiceLip.sceneEntries[$index]
            Preview = $dreamVoiceLip.scenePreviewPaths[$index]
        })
    }

    $restoredScenes = 0
    for ($index = 0; $index -lt $stockLip.scenePaths.Count; $index++) {
        $entry = $stockLip.sceneEntries[$index]
        $animationPaths = @($entry.animSets | ForEach-Object { $_.DepotPath.'$value' })
        if (!($animationPaths -match '\\mq061\\')) {
            continue
        }
        $scenes.Add([uint64]$stockLip.scenePaths[$index], @{
            Entry = $entry
            Preview = $stockLip.scenePreviewPaths[$index]
        })
        $restoredScenes++
    }
    if ($restoredScenes -ne 12) {
        throw "Найдено $restoredScenes сцен Welcome to Paradise, ожидалось 12."
    }

    $dreamVoiceLip.scenePaths = @($scenes.Keys | ForEach-Object { [string]$_ })
    $dreamVoiceLip.sceneEntries = @($scenes.Values | ForEach-Object { $_.Entry })
    $dreamVoiceLip.scenePreviewPaths = @($scenes.Values | ForEach-Object { $_.Preview })
    $mergedLip = Join-Path $buildRoot $lipJson
    ConvertTo-Json -InputObject $dreamVoice -Depth 50 -Compress |
        Set-Content -LiteralPath $mergedLip -Encoding utf8NoBOM
    Write-Host "Восстановлены привязки анимации губ для $restoredScenes сцен."

    Invoke-WolvenKit -Arguments @('cr2w', $mapsJson, '-d', '-o', $voiceResources, '-v', 'Minimal')
    Invoke-WolvenKit -Arguments @('cr2w', $mergedLip, '-d', '-o', $localization, '-v', 'Minimal')
    foreach ($name in $voiceMaps.Keys) {
        Get-Item -LiteralPath (Join-Path $voiceResources $name) | Out-Null
    }
    Get-Item -LiteralPath (Join-Path $localization 'ru-ru.lipmap') | Out-Null
    Invoke-WolvenKit -Arguments @('pack', $resourceRoot, '-o', $package, '-v', 'Minimal')

    $builtArchive = Join-Path $package "$archiveName.archive"
    $temporaryZip = Join-Path $buildRoot $zipName
    $zip = [IO.Compression.ZipFile]::Open($temporaryZip, [IO.Compression.ZipArchiveMode]::Create)
    try {
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $zip, $builtArchive, "archive/pc/mod/$archiveName.archive"
        ) | Out-Null
    } finally {
        $zip.Dispose()
    }
    [IO.Directory]::CreateDirectory($outputPath) | Out-Null
    [IO.File]::Copy($temporaryZip, $outputZip, $false)
    Get-Item -LiteralPath $outputZip
} finally {
    $env:PATH = $previousPath
    $temporaryDirectory.Delete($true)
}
