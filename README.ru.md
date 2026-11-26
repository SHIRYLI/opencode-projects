# OpenCode Projects

[![Последний релиз](https://img.shields.io/github/v/release/SHIRYLI/opencode-projects?style=flat-square&label=release&labelColor=111111&color=555555)](https://github.com/SHIRYLI/opencode-projects/releases/latest)
[![Лицензия MIT](https://img.shields.io/github/license/SHIRYLI/opencode-projects?style=flat-square&label=license&labelColor=111111&color=555555)](LICENSE)
[![Windows x64](https://img.shields.io/badge/platform-Windows%20x64-555555?style=flat-square&labelColor=111111)](#требования)
[![OpenCode 2.4.2](https://img.shields.io/badge/OpenCode-2.4.2-555555?style=flat-square&labelColor=111111)](#совместимость)
[![Загрузки](https://img.shields.io/github/downloads/SHIRYLI/opencode-projects/total?style=flat-square&label=downloads&labelColor=111111&color=555555)](https://github.com/SHIRYLI/opencode-projects/releases)

Виртуальные папки сессий для **OpenCode Desktop 2.4.2** на Windows.

Позволяет разложить сессии из боковой панели по собственным папкам, не меняя реальные
идентификаторы проектов, рабочие каталоги, базу данных и историю сессий.

> **Это неофициальная модификация интерфейса OpenCode Desktop.**
> Это не официальный GUI-плагин OpenCode, проект не публикуется командой OpenCode
> и не связан с ней. Используйте на свой риск.

![Боковая панель OpenCode Projects](docs/screenshots/window-ru.png)

## Возможности

- **Раздел «Проекты»** в боковой панели режима Customize с пользовательскими папками.
- **Создание, переименование и удаление** папок прямо в боковой панели.
- **Перемещение сессий** между папками из контекстного меню сессии или вкладки.
- **Перемещение активной сессии** без её закрытия.
- **Сворачивание папок** штатным шевроном и счётчик сессий.
- **Раздел «Без проекта»** для сессий без папки.
- **Сохранение структуры**: папки и привязки переживают перезапуск.
- **Русский и английский** интерфейс.
- **Нативный вид**: штатные строки, иконки, меню и диалоги OpenCode.
- **Безопасная установка и откат**: заменяется один файл, оригинал сохраняется в backup.

Привязка к папкам — это состояние представления в хранилище рабочего стола
(`desktop/drafts.sqlite`, ключ `virtual-projects`). Реальные сессии и проекты не меняются.

**Скачать:** [v0.1.1 для Windows x64](https://github.com/SHIRYLI/opencode-projects/releases/download/v0.1.1/opencode-projects-v0.1.1-windows-x64.zip) ·
[контрольные суммы](https://github.com/SHIRYLI/opencode-projects/releases/download/v0.1.1/SHA256SUMS.txt)

v0.1.1 — техническое обслуживание. Его `app.asar` побайтно совпадает с v0.1.0,
поэтому уже установленную v0.1.0 переустанавливать не нужно.

## Требования

| Требование | Значение |
| --- | --- |
| Операционная система | Windows 10 или 11, x64 |
| OpenCode Desktop | **2.4.2** (точная версия) |
| PowerShell | 5.1 или новее |
| Режим боковой панели | Customize («Настроить») |

Установщик проверяет версию OpenCode и SHA-256 установленного `resources\app.asar`.
Другие версии отклоняются.

## Установка

1. Скачайте `opencode-projects-v0.1.1-windows-x64.zip` из
   [GitHub Releases](https://github.com/SHIRYLI/opencode-projects/releases).
2. Сверьте контрольную сумму архива с опубликованным `SHA256SUMS.txt`.
3. Распакуйте архив в любую папку. Внутри — `dist/`, `scripts/`, `patch/`, `docs/`
   и документация в корне.
4. Полностью закройте OpenCode штатным выходом, без принудительного завершения процессов.
5. Откройте отдельное окно PowerShell в папке архива и выполните:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install-after-exit.ps1
   ```

   Чтобы приложение запустилось сразу после установки, добавьте `-Launch`:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install-after-exit.ps1 -Launch
   ```

Скрипт дожидается выхода OpenCode, проверяет версию и контрольные суммы, создаёт
`resources\app.asar.backup-2.4.2-original`, устанавливает артефакт, проверяет результат
и записывает `install-state.json` и `INSTALL-STATUS.md` с данными установки.
Он никогда не завершает процессы и не трогает базу данных, настройки и историю сессий.

Минимальный вариант без ожидания — `scripts\apply.ps1`:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\apply.ps1
```

### Структура архива

```
opencode-projects-v0.1.1/
  dist/       app.asar, app.asar.sha256, app.asar.meta.json
  scripts/    apply, install-after-exit, restore, build, verify, package-release
  patch/      патч для upstream (git am)
  docs/       совместимость, регламент обновлений, воспроизводимость, статистика, скриншоты
  README.md, README.ru.md, CHANGELOG.md, LICENSE, THIRD-PARTY-NOTICES.md
  SHA256SUMS.txt   контрольные суммы всех распакованных файлов
```

`install-state.json`, `INSTALL-STATUS.md` и `logs/` создаются рядом с папкой скриптов,
в корне распакованного архива.

## Включение раздела «Проекты»

Модификация работает в режиме боковой панели **Customize**:

1. Откройте **Настройки** (`Ctrl+,`) → **Экспериментальные**.
2. Установите «Упорядочить вертикальную боковую панель» в **«Настроить»**.
3. В боковой панели откройте меню ползунков рядом с заголовком **«Сессии»**.
4. Установите **«Группировка»** → **«Проект»**.

После этого появляются разделы **«Сессии»** и **«Проекты»**. В режиме «Один список»
интерфейс остаётся штатным — так и задумано.

## Работа с папками

- **Создать**: нажмите **+** рядом с заголовком «Проекты».
- **Переименовать или удалить**: откройте контекстное меню папки (правой кнопкой или
  кнопкой меню). При удалении папки сессии сохраняются и возвращаются в «Без проекта».
- **Переместить сессию**: контекстное меню сессии (или вкладки) → **«Переместить в
  проект»** → выберите папку. Текущая папка отмечена галочкой.
- **Свернуть**: нажмите шеврон рядом с иконкой папки. Состояние запоминается.
- **Счётчик**: число справа показывает количество сессий в папке.

Привязки хранятся локально и не связаны с реальными метаданными проектов OpenCode.
Перемещение сессии между папками не перемещает файлы и не меняет рабочий каталог.

## Откат

Полностью закройте OpenCode и выполните:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\restore.ps1
```

Скрипт проверяет версию и контрольную сумму backup, возвращает оригинальный
`app.asar` и сохраняет backup. База данных, настройки, история и
`app.asar.unpacked` не изменяются.

Не восстанавливайте backup от 2.4.2 поверх другой версии OpenCode.

## Совместимость

| Модификация | OpenCode Desktop | Платформа | Статус |
| --- | --- | --- | --- |
| v0.1.1 | 2.4.2 | Windows 10/11, x64 | Поддерживается |
| v0.1.0 | 2.4.2 | Windows 10/11, x64 | Поддерживается (тот же `app.asar`) |
| — | любая другая версия | любая | Не поддерживается |

Поддерживаемая база upstream — коммит
[`fc31a48`](https://github.com/anomalyco/opencode/commit/fc31a485317970bcf6be7b431a9830aaef875731).
Установщик проверяет версию OpenCode и контрольную сумму оригинального `app.asar`.
Полная матрица и порядок проверки — в [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).

## Ограничения

- Модификация находится в renderer. Обновление OpenCode заменяет `app.asar`, поэтому
  после обновления изменённый интерфейс исчезает.
- Раздел «Проекты» требует режима **Customize** и группировки **«Проект»**.
- Это неофициальная модификация интерфейса, а не официальный GUI-плагин.
- Проект не связан с командой OpenCode и не одобрен ею.
- Проект не добавляет телеметрию, сетевые вызовы, API-ключи и не собирает данные.

## После обновления OpenCode

1. **Не запускайте** `restore.ps1` на новой версии: backup от 2.4.2 не подходит.
2. Обновите OpenCode обычным способом.
3. Дождитесь релиза с поддержкой новой версии либо пересоберите артефакт из нового
   оригинального `app.asar`:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build.ps1 -Repo C:\src\opencode
   ```

4. Установите новый артефакт через `scripts\apply.ps1` или
   `scripts\install-after-exit.ps1`.

База данных, настройки и история не входят в артефакт и сохраняются при обновлении.

## Сборка из исходников

Патч применяется к OpenCode Desktop **v2.4.2**, коммит
[`fc31a48`](https://github.com/anomalyco/opencode/commit/fc31a485317970bcf6be7b431a9830aaef875731).

```powershell
git clone https://github.com/anomalyco/opencode.git C:\src\opencode
git -C C:\src\opencode checkout v2.4.2
git -C C:\src\opencode am .\patch\0001-feat-app-add-virtual-project-folders-to-the-sidebar.patch

# Один раз установите зависимости (нужен Bun)
cd C:\src\opencode
bun install

# Соберите и проверьте production app.asar
cd C:\path\to\opencode-projects
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build.ps1 -Repo C:\src\opencode
```

`build.ps1` берёт оригинальный `app.asar` из установленного OpenCode 2.4.2, заменяет
только `out/renderer` на renderer из пропатченных исходников, упаковывает архив и
побайтово сверяет все файлы вне `out/renderer` с оригиналом. Результат пишется в `dist\`
вместе с `app.asar.sha256` и `app.asar.meta.json`. Установка только читается, в неё
ничего не записывается.

`scripts\verify.mjs` выполняет побайтовую проверку, которую использует сборка.

## Структура репозитория

```
.github/               формы issues
patch/                 патч для upstream (git am)
scripts/               сборка, установка, откат и проверка
src/                   четыре изменённых исходных файла (пути как в upstream)
docs/                  совместимость, обновления, воспроизводимость, статистика, скриншоты
README.md              документация на английском
README.ru.md           документация на русском
CHANGELOG.md           история релизов
CONTRIBUTING.md        правила участия
SECURITY.md            сообщение об уязвимостях
SUPPORT.md             маршрутизация поддержки
LICENSE                лицензия MIT (upstream и модификация)
THIRD-PARTY-NOTICES.md атрибуция upstream
```

Скомпилированный `app.asar` **не** хранится в Git. Он публикуется как релизный артефакт
вместе со скриптами установки и лицензионными уведомлениями.

## Контрольные суммы артефакта

| Объект | SHA-256 |
| --- | --- |
| Оригинальный `app.asar` OpenCode 2.4.2 | `A708A3E7DC2EA844E6ACF69E15E5EE683D99D8D3B7BB255A94551CE58F7D8E4B` |
| `app.asar` OpenCode Projects v0.1.1 | `1426ABF838FC154BE1FD5A58B5C55A30EA3EF6BBB127C8BDBDCBB82FC7D035F1` |
| `app.asar` OpenCode Projects v0.1.0 (тот же) | `1426ABF838FC154BE1FD5A58B5C55A30EA3EF6BBB127C8BDBDCBB82FC7D035F1` |
| `out/main/index.js` (без изменений) | `364565EC521C6087EDC22F110F596653E6DA8DC1F056977EDF44672973B2125A` |
| `out/preload/index.cjs` (без изменений) | `92E3D5378F4BB9C766FFA918E3F079860D949163BB4443D82DF7AD198660F223` |

## Документация и поддержка

- [Поддержка](SUPPORT.md) — куда обращаться и какие данные приложить.
- [Участие в проекте](CONTRIBUTING.md) — правила для issues и pull request.
- [Политика безопасности](SECURITY.md) — приватное сообщение об уязвимостях.
- [Матрица совместимости](docs/COMPATIBILITY.md) — поддерживаемые версии OpenCode.
- [Регламент обновлений](docs/UPSTREAM-UPDATES.md) — работа с новыми релизами OpenCode.
- [Статистика проекта](docs/PROJECT-STATS.md) — измерения без телеметрии.
- [Воспроизводимость](docs/REPRODUCIBILITY.md) — происхождение релиза и результаты пересборки.

## Лицензия

MIT. Оригинальная лицензия и копирайт OpenCode сохранены в [LICENSE](LICENSE).
Атрибуция upstream и условия распространения — в
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## Ссылки

- Оригинальный проект: <https://github.com/anomalyco/opencode>
- Тег upstream: <https://github.com/anomalyco/opencode/tree/v2.4.2>
- Базовый коммит: <https://github.com/anomalyco/opencode/commit/fc31a485317970bcf6be7b431a9830aaef875731>
- Релизы: <https://github.com/SHIRYLI/opencode-projects/releases>

---

© **CODELITH TECHNOLOGIES**
