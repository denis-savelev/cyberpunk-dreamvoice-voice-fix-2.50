# Фикс озвучки DreamVoice для Cyberpunk 2077 2.50

Возвращает штатные реплики патча 2.50, которые могли пропадать при использовании DreamVoice 5.3.1. Среди них реплики в заданиях *Clampdown* и *Welcome to Paradise*. Также восстановлены привязки анимации губ для 12 сцен *Welcome to Paradise*. Новые квесты могут звучать на английском при выбранной русской озвучке.

## Установка

1. Установите [DreamVoice 5.3.1 для Phantom Liberty](https://boosty.to/dreamvoice/posts/7715b074-3ec4-46f9-981e-6921f8010f21). Для исправления меню и субтитров установите [оригинальный текстовый фикс от nickan](https://github.com/nickan/cyberpunk-dreamvoice-text-fix-2.50/releases).
2. Скачайте `DreamVoice_Voice_Fix_2.50.zip` в разделе [Releases](https://github.com/denis-savelev/cyberpunk-dreamvoice-voice-fix-2.50/releases/latest).
3. Распакуйте ZIP в корень Cyberpunk 2077, где лежат папки `archive` и `bin`. Итоговый путь — `archive/pc/mod/###_DreamVoice_Voice_Fix_2.50.archive`. Сохраните имя файла. При обновлении замените предыдущую версию.
4. Запустите игру с русской озвучкой.

Для удаления уберите `###_DreamVoice_Voice_Fix_2.50.archive` из `archive/pc/mod`.

## Что проверено

В двух картах озвучки восстановлены 1 805 записей. Проверено, что пути к звуку и анимациям ведут к ресурсам игры 2.50. В игре подтверждено воспроизведение записи Ричарда Найта после подключения чипа Хейз. Остальные сцены и анимация губ проверены по файлам.

Проблема с пропавшими репликами описана в [обсуждении исходного текстового фикса](https://github.com/nickan/cyberpunk-dreamvoice-text-fix-2.50/issues/1). Спасибо DreamVoice за дубляж Phantom Liberty и nickan за исправление текста.

## Сборка из исходников

Чтобы пересобрать установочный ZIP из локальных файлов игры и DreamVoice, воспользуйтесь [инструкцией по сборке](BUILD.md).
