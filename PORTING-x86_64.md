# План работ: CactLibpng x86_64 (порт libpng — ступень к gdk-pixbuf)

Порт libpng для userspace CactOS. Дерево апстрима лежит в этом же репозитории
(см. `UPSTREAM.md`), Cact-добавки — коммиты поверх пина `v1.6.59` на ветке
`cact`.

Файл-план, а не обещание. Инвентарь снят сборкой.

## Роль в стеке

libpng — предпоследний лист Фазы D стека sway
(`CactWlroots-x86_64/PORTING-x86_64.md`: … → cairo → pango → **libpng** →
gdk-pixbuf). Он нужен, потому что `gdk-pixbuf` без загрузчиков бесполезен, а
единственный «внешний» загрузчик, который реально требуется `swaybar` (иконки
трея, фон), — PNG. Сам PNG-загрузчик gdk-pixbuf'а собран внутри
`libgdk_pixbuf-2.0.so` (builtin), опираясь на libpng.

Единственная зависимость libpng — **zlib**, порт которого (`CactZlib-x86_64`,
`libz.so` база `0x20000000`) уже в дереве.

## Решения

1. **Версия — `v1.6.59`** (последний выпуск ветки 1.6.x; совпадает с версией
   libpng на хосте сборки, но это совпадение).
2. **Своя сборка (Meson).** У libpng нет Meson-сборки, поэтому порт следует
   шаблону zlib/libdrm: свой `meson.build` компилирует пятнадцать core-объектов
   апстрима против CactLibc + zlib и линкует `ld -shared` по скрипту с базой.
3. **Только shared + static** — `libpng.so` (unversioned) и `libpng.a`
   (PIC-объекты для тех же исходников).
4. **`pnglibconf.h` из `scripts/pnglibconf.h.prebuilt`.** Апстримный
   `configure`/CMake переписывает `scripts/pnglibconf.dfa` в `pnglibconf.h`;
   порт кладёт готовый prebuilt на include-путь. `<config.h>` не используется
   (`HAVE_CONFIG_H` не задан).
5. **База `0x76800000`** — слот libpng в font/text slab реестра CactLibc
   `ldso/ldso.h` (соседний libpangocairo — `0x76000000`). `libpng.ld` принуждает
   базу и `-soname=libpng.so`.
6. **Только `clibc.so` + `libz.so` в NEEDED.** Их имена стоят на строке
   линковки (`ld` берёт SONAME), так что образ записывает ровно те зависимости,
   через которые разрешаются его символы.
7. **SIMD выключен** — prebuilt `pnglibconf.h` держит все `PNG_*_OPT` в `0`,
   компилируются только переносимые C-пути (`pngrutil.c`, `pngrtran.c`).
8. **`-w`** на сторонний код, как для zlib/zstd.

## Что сделано

- **Кросс-конфигурация:** `meson setup build-meson --cross-file
  cross/x86_64-cact-clang.ini` проходит.
- **Сборка:** `build-meson/libpng.so` — ELF64/DYN, `SONAME=libpng.so`, первый
  LOAD по `0x76800000`, `NEEDED=clibc.so,libz.so`, **417** экспортируемых
  функций, версионных тегов нет.
- **Стейдж:** `LocalRepoCactOS-x86_64/lib/libpng.so` и
  `lib/include/{png.h,pngconf.h,pnglibconf.h}`.
- **Пакет:** `repo/libpng-1.6.59.cpkg` (4 файла).

## Проверки

- `meson setup` + `ninja -C build-meson` — 17 целей, `build-meson/libpng.so`.
- `readelf -h/-d/-l/-V` — ELF64/DYN, SONAME `libpng.so`, база `0x76800000`,
  без версионных тегов.
- `ninja -C build-meson stage` — файлы в LocalRepo.
- `ninja -C build-meson pkg` — `.cpkg` собран.

## Открытые вопросы

- **Слот базы в реестре.** Запись `0x76800000  libpng.so` добавлена в
  `CactLibc/ldso/ldso.h` (вместе со слотом gdk-pixbuf).
- **cairo PNG-бэкенд по-прежнему выключен.** Теперь, когда libpng в дереве,
  `CactCairo-x86_64` может включить `-Dpng=enabled` — отдельным заходом, он не
  нужен ни pango, ни gdk-pixbuf.
- Дальше: `gdk-pixbuf`, затем сам `sway`.
