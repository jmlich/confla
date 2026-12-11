# Confla

Conference schedule app for Sailfish OS, Ubuntu Touch and Linux desktop (Kirigami).

It lists the conferences from the [Giggity](https://github.com/Wilm0r/giggity) menu
(https://ggt.gaa.st/menu.json) and shows their schedule, talks, speakers, favorites and a map of the
rooms. The schedule is read from the frab XML export. For pretalx events, speaker avatars and bios are
added from the public pretalx API. Schedules are cached, so the app also works offline.

## Screenshots

<img src="screenshots/kirigami/01-conference-list.png" width="200" alt="conference list"> <img src="screenshots/kirigami/02-openalt-conference.png" width="200" alt="openalt conference"> <img src="screenshots/kirigami/03-openalt-schedule-grid.png" width="200" alt="openalt schedule grid"> <img src="screenshots/kirigami/04-openalt-favorites.png" width="200" alt="openalt favorites">
<img src="screenshots/kirigami/05-openalt-talk.png" width="200" alt="openalt talk"> <img src="screenshots/kirigami/06-openalt-map.png" width="200" alt="openalt map"> <img src="screenshots/kirigami/07-openalt-floor-plan.png" width="200" alt="openalt floor plan"> <img src="screenshots/kirigami/08-openalt-search.png" width="200" alt="openalt search">

The `ui_screenshots` test takes them on Kirigami; see `tests/screenshots.steps`.

## Build

Choose the platform with `FLAVOR`: `kirigami`, `uuitk` (Ubuntu Touch), `silica` (Sailfish OS) or
`qtcontrols`. The `kirigami` flavor builds with Qt 6 and Kirigami 6; the other flavors build with Qt 5.

```
cmake .. -G Ninja -DFLAVOR=kirigami -DCMAKE_BUILD_TYPE=Debug -DBUILD_TESTING=ON
cmake --build .
ctest --output-on-failure
```

For Ubuntu Touch, run `clickable build`.

The code must stay compatible with Qt 5.6 used by Sailfish OS, so QML JavaScript is limited to ES5.

## Translations

Texts use id-based translations (`qsTrId`). After changing texts, run `./update-translations.sh`.
