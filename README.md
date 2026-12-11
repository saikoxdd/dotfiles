<h1 align="center">✦ 夜 · night</h1>
<p align="center">dotfiles для macOS · ночное небо, лаванда и луна · <code>夜はまだ長い</code></p>

<p align="center"><img src="docs/wallpaper.jpg" width="100%"></p>

### ✦ что внутри

| | |
|---|---|
| **ghostty/** | общий конфиг Ghostty |
| **starship/** | powerline-промпт с палитрой от розового к лавандовому |
| **zsh/** | `.zshrc`: autosuggestions, syntax highlighting, zoxide, atuin, eza, bat |
| **icons/** | иконки TypeSpeed и Files |
| **macos/** | системные настройки через `defaults` |
| **themes/night/** | ночь: лаванда `#c4b5fd` и акцент `#ff4d6d`, обои, виджеты стола, тема Ghostty, курсор `night-68` |
| **themes/calm/** | тихая тема: обои, виджеты, тема Ghostty |
| **themes/mono/** | чёрно-белая: обои, виджеты, тема Ghostty, курсор `mono-68` |
| **themes/shared/** | общие виджеты для всех тем: пиксельный питомец, клик открывает Claude |
| **bin/theme** | переключатель тем `theme night \| calm \| mono \| toggle \| status` |
| **ios/** | `night.js` - виджеты Scriptable для айфона (reminders, calendar, status, terminal) |

<p align="center"><img src="docs/widgets.png" width="48%"> <img src="docs/cursors.png" width="48%"></p>

### ✦ темы

Три темы: **night** (по умолчанию, ночное небо и лаванда), **calm** (чернильный фон, один тёплый янтарный акцент `#e8b76a`, виджеты без карточек) и **mono** (чёрно-белая: прозрачные иконки Clear, виджеты reminders / spotify / batteries / next event, чёрный курсор `mono-68`).

```bash
theme night | calm | mono | toggle | status
```

Переключатель меняет обои, набор виджетов Übersicht (трогает только файлы с `// saiko` в первой строке), тему Ghostty, цвета Starship, зазоры AeroSpace (14px в calm и mono), системный акцент и цвет папок. В mono ещё меняются стиль иконок на Clear и курсор. Состояние хранится в `~/.config/theme`. Для обоев может понадобиться System Settings → Privacy & Security → Automation → System Events.

### ✦ установка

```bash
git clone https://github.com/saikoxdd/dotfiles ~/dotfiles
cd ~/dotfiles && bash install.sh          # или: bash install.sh mono
```

Курсор требует Mousecape (см. ниже).

Конфиги ставятся симлинками, так что правки в `~/.config` сразу попадают в репо. Старые файлы сохраняются рядом как `*.bak.<время>`.

### ✦ руками

- **курсор**: [Mousecape (Tahoe fork)](https://github.com/AdamWawrzynkowskiGF/Mousecape-TahoeSupport/releases) → File → Import Cape → `themes/night/night-68.cape` → Apply → Install Helper Tool
- **автозапуск**: System Settings → General → Login Items → Übersicht, Raycast
- **иконки**: System Settings → Appearance → Icon & widget style
- **Ghostty в App Management** нужен только для смены иконок через `fileicon`

### ✦ обновить репо

```bash
bash collect.sh && git add -A && git commit -m "update" && git push
```

`collect.sh` сам переключается на night на время сбора (и возвращает тему обратно), копирует `ios/night.js` из iCloud Scriptable и актуальные конфиги с мака, делает `Brewfile` и проверяет файлы на токены и пароли.
