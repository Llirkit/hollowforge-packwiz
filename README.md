# Hollowforge — дополнения сервера Llirkit

Обновления через packwiz для **Hollowforge 0.9.0 Beta**, Minecraft **1.21.1**, NeoForge **21.1.267**.
Репозиторий управляет дополнениями поверх установленного Hollowforge. Исходные моды, настройки игрока, сохранения, шейдеры и ресурсы остаются в профиле.

| Дополнение | Версия |
| --- | --- |
| Polymorph | 1.2.0+1.21.1 |
| Polymorphic Energistics | 0.4.1 |
| ExtendedAE | 1.21-2.2.35-neoforge |
| Glodium | 1.21-2.2-neoforge |
| AEInfinityBooster | 2.1.2+neoforge-1.21.1 |
| GraveStone Mod | 1.21.1-1.0.40 |
| SimpleSorter (только клиент) | 1.4.0 |
| Distant Horizons (только клиент) | 3.3.3-1.21.1 |
| Sophisticated Storage | 1.6.22.2244 |
| Storage Drawers | 13.11.4 |

Моды скачиваются с официального CDN Modrinth и проверяются по SHA-512. Их JAR-файлы не хранятся в Git. AutoModpack не используется.

## Freesm Launcher: один раз

1. Установите Hollowforge 0.9.0 Beta обычным способом, если профиль ещё не создан.
2. Закройте Minecraft и Freesm Launcher.
3. Скачайте `Install-Freesm.ps1` из папки `client` и запустите через PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Install-Freesm.ps1
```

По умолчанию используется профиль `%APPDATA%\FreesmLauncher\instances\Hollowforge-0.9.0-beta`.
Для другого расположения:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Install-Freesm.ps1 -InstancePath 'D:\Games\Freesm\instances\Hollowforge'
```

Скрипт сохраняет копию настроек профиля, возвращает моды из хранилища AutoModpack в обычные папки, убирает AutoModpack из профиля и устанавливает официальный packwiz-installer-bootstrap. Настройка проверяет версию Minecraft и NeoForge и не завершает работающие процессы.

4. Откройте Freesm и запустите Hollowforge. Дополнения проверяются и обновляются **до запуска игры**.
5. Подключитесь к `mine.llirkit.ru:25565`.

Архив прежнего хранилища AutoModpack и копия `instance.cfg` сохраняются вне профиля в `%APPDATA%\FreesmLauncher\packwiz-backups`. В игре больше не будет запроса сертификата AutoModpack.

Если загрузка обновления завершилась ошибкой, исправьте подключение и повторите запуск. При ошибке обновления игра не запускается с неполным набором модов.

## Настройка вручную / Linux / macOS

Поместите [официальный packwiz-installer-bootstrap.jar](https://github.com/packwiz/packwiz-installer-bootstrap/releases/download/v0.0.3/packwiz-installer-bootstrap.jar) в папку Minecraft профиля, рядом с `options.txt`.
В Freesm: **Изменить сборку → Настройки → Пользовательские команды → Команда перед запуском**:

```text
"$INST_JAVA" -jar "$INST_MC_DIR/packwiz-installer-bootstrap.jar" https://raw.githubusercontent.com/Llirkit/hollowforge-packwiz/refs/heads/main/pack.toml
```

Если раньше использовали AutoModpack, сначала верните файлы из `automodpack/client/active/` в папку Minecraft, сохранив изменённые локальные конфиги. Затем уберите JAR AutoModpack и его папку `automodpack` за пределы профиля. Windows-скрипт делает это автоматически.

## Изменения сборки

Источник дополнений — этот репозиторий. Добавление JAR только на сервер не публикует обновление для клиентов.

```powershell
packwiz modrinth install <slug>
packwiz refresh
python tools/validate.py
git add mods pack.toml index.toml
git commit -m 'Add server addon'
git push origin main
```

Перед публикацией проверьте совместимость с текущими версиями Minecraft, NeoForge и AE2. Обновляйте сервер без игроков. Серверный скрипт запуска применяет этот же packwiz-пак с `-s server`; базовая сборка и Chunky остаются установленными отдельно.

## Что дают дополнения

Storage Drawers добавляет ящики для массового хранения отдельных видов предметов, контроллеры и улучшения вместимости.

Sophisticated Storage добавляет сундуки, бочки, шалкеры и улучшения для них. Версия 1.6.22 совместима с Sophisticated Core 1.5.39.2489 из Hollowforge; существующие Sophisticated Backpacks 3.26.22.2257 остаются без изменений.

Distant Horizons показывает удалённый ландшафт упрощёнными LOD-моделями. В этом паке он установлен только на клиент: LOD-кэш заполняется при посещении местности. Прогрузка Chunky на сервере сама по себе не передаёт удалённый ландшафт клиенту.

GraveStone Mod сохраняет выпавшие при смерти вещи в могиле. Разбейте могилу, чтобы вернуть их в инвентарь. Некролог указывает измерение и координаты смерти. Если игра не может разместить могилу, например выше предела строительства без свободного места, возможен обычный дроп — это ограничение мода.

SimpleSorter сортирует инвентарь и содержимое контейнера клавишей `R`: наведите указатель на слот в нужной области и нажмите `R`. Клавишу можно поменять в настройках управления. Мод работает только на клиенте и не добавляет профилей, автозамены инструментов или дополнительных библиотек. Packwiz удаляет прежние Inventory Profiles Next и libIPN при обновлении.

ExtendedAE добавляет ME Wireless Connector и ME Wireless Hub. Соединители связываются ME Wireless Setup Kit; стандартная дальность — 1000 блоков в одном измерении, с питанием сети. Hub поддерживает до 8 соединений.

AEInfinityBooster добавляет Infinity Range Booster и Dimension Card для беспроводной точки доступа AE2. Первая карта убирает ограничение дальности в измерении, вторая даёт доступ из других измерений. Сеть должна работать и быть загружена.

Исходный Hollowforge: https://www.curseforge.com/minecraft/modpacks/hollowforge/files/9758464

packwiz: https://packwiz.infra.link/tutorials/installing/packwiz-installer/
