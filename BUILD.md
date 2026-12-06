# Сборка аудиофикса

Для обычной установки скачайте ZIP из [релизов](https://github.com/denis-savelev/cyberpunk-dreamvoice-voice-fix-2.50/releases). Сборка нужна, если вы хотите проверить или изменить код исправления.

## Что потребуется

- Windows и PowerShell 7.4 или новее. Запускайте команды в `pwsh`.
- Локальная установка Cyberpunk 2077 2.50 с русской озвучкой.
- Архив `Rus_Dub_by_DreamVoice_v5.3.1.archive` из [релиза DreamVoice](https://boosty.to/dreamvoice/posts/7715b074-3ec4-46f9-981e-6921f8010f21).
- [WolvenKit Console 10.0.0-beta.1](https://github.com/WolvenKit/WolvenKit/releases/tag/10.0.0-beta.1) и [.NET 10 Runtime](https://dotnet.microsoft.com/download/dotnet/10.0). Укажите путь к `WolvenKit.CLI.exe` из распакованного архива Console.

## Запуск

Откройте PowerShell 7 в папке репозитория и подставьте свои пути. Для проверки версии игры скрипт читает свойства файла `bin\x64\Cyberpunk2077.exe`.

```powershell
.\Build-VoiceFix.ps1 `
    -GameRoot "X:\Games\Cyberpunk 2077" `
    -DreamVoiceArchive "X:\Mods\Rus_Dub_by_DreamVoice_v5.3.1.archive" `
    -WolvenKitCli "X:\Tools\WolvenKit.Console\WolvenKit.CLI.exe" `
    -OutputDirectory ".\dist"
```

Скрипт создаст `dist\DreamVoice_Voice_Fix_2.50.zip`. Если ZIP с таким именем уже существует, укажите другую папку вывода. Распакуйте ZIP в корень игры.

## Что попадает в сборку

1. WolvenKit извлекает две голосовые карты и русскую карту анимации губ из локальной игры и архива DreamVoice.
2. Скрипт добавляет в карты DreamVoice 1 805 недостающих записей по `stringId` и переносит штатные привязки анимации губ для 12 сцен `mq061` (*Welcome to Paradise*).
3. WolvenKit упаковывает три карты в `###_DreamVoice_Voice_Fix_2.50.archive`. В установочном ZIP архив находится в `archive/pc/mod/`.

Сборка читает исходные архивы и записывает результат в указанную папку вывода. Для проверки соответствия релизу можно распаковать оба `.archive` командой `WolvenKit.CLI.exe unbundle` и сравнить три извлечённых файла. Внешние архивы могут отличаться из-за метаданных упаковки.
