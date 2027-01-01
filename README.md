# Arc Deck

A start menu for Linux Mint Cinnamon that shows all your apps at once. Press the Windows key, type a few
letters, press Enter.

<picture>
  <source media="(prefers-color-scheme: light)" srcset="docs/calm-light.png">
  <img src="docs/calm.png" alt="Arc Deck in the Calm look with pinned apps on the left and all apps by category">
</picture>

*Sample apps, folders and person.*

## Install

You need Cinnamon, as it comes with Linux Mint. Arc Deck 1.6 was tested on Cinnamon 6.8 with X11, and 1.5 on 6.6. It needs no
special theme, icons or fonts.

```bash
git clone https://github.com/ravimahdan/arc-deck.git
cd arc-deck
./switch.sh on
```

This copies the applet to `~/.local/share/cinnamon/applets/` and puts it in the panel in place of the Mint
menu. No administrator password is needed. To go back at any time, run `./switch.sh off`: the Mint menu returns
with its settings.

If the Mint menu isn't in your panel, open **System Settings → Applets** and add **Arc Deck** there.

To update, run `git pull` and then `./switch.sh update`. Your settings stay.

## Looks

Two styles and three themes, in any combination. Change them in the menu itself with the sliders button.

| | Calm | Detailed |
|---|---|---|
| **Dark** | ![Calm, dark](docs/calm.png) | ![Detailed, dark, apps as a list](docs/detailed.png) |
| **Light** | ![Calm, light](docs/calm-light.png) | ![Detailed, light, apps as a grid](docs/detailed-light.png) |
| **Paper** | ![Calm, paper](docs/calm-paper.png) | ![Detailed, paper](docs/detailed-paper.png) |

### Accents

Arc, Ember, Fern, Cobalt, Iris and Rose.

![The six accents on the dark theme](docs/accents-dark.png)

![The six accents on the light theme](docs/accents-light.png)

### Search, icons and tint

| Search | Matching tiles |
|---|---|
| ![Search results on the dark theme](docs/search.png) | ![Every app on the same tile, dark](docs/tiles.png) |
| ![Search results on the light theme](docs/search-light.png) | ![Every app on the same tile, light](docs/tiles-light.png) |

The background can take on the accent, here Iris with the strong tint:

![Detailed look with a strong Iris tint](docs/tint.png)

### Full screen

![Full screen in the Detailed look, dark](docs/full.png)

![Full screen in the Calm look, light](docs/full-light.png)

## Keys

| Key | What it does |
|---|---|
| Windows key | Open and close |
| Type, then Enter | Find and open an app or folder |
| Alt + 1 to 9 | Open that pinned app, or that result while searching |
| Arrows, Tab | Move between apps, switch between Apps and System |
| Ctrl + and −, Ctrl 0, Ctrl + mouse wheel | Text size |
| Esc | Clear the search, then close |

Drag an app onto the pinned ones to pin it. A line shows where it goes, and Esc calls it off.

Right-click an app to pin or unpin it, add it to the panel or desktop, or uninstall it.

## Make it yours

Click the sliders button in the menu. All settings are in one panel, and everything changes at once.

<picture>
  <source media="(prefers-color-scheme: light)" srcset="docs/settings-light.png">
  <img src="docs/settings-dark.png" alt="The settings panel: pictures of the styles and themes, choices for look, window and apps, and sliders for sizes">
</picture>

- **Style:** Calm is plain and quiet. Detailed adds the clock, a dial and details of the chosen app.
  Each keeps its own settings, so a change in one never changes the other. Only the panel button and the shortcut are shared.
- **View:** a window or full screen. In full screen the taskbar can stay visible.
- **Apps:** as a grid, a list in columns, or a list with one app per line. By category, or from A to Z without categories. Category names stand beside or above the apps.
- **Size:** sliders for icons, spacing and text. Icon size changes the pinned apps too. Drag an edge or corner of the
  window to resize it, and double-click it for the automatic size.
- **Colours:** dark, light and paper themes, six accents and an optional background tint.
- **Icons:** Matching tiles puts every app on the same tile. Desktop uses your icon theme as it is.
- **Panel button:** right-click it and choose **Configure** to change its icon, size or text. An empty icon
  shows the Arc Deck one.
- **Movement:** how the menu opens, and an optional live background.

Your photo and name come from your user account. Change them in **System Settings → Account details**.

## Search

Matches appear as you type, best first. Small spelling slips are fine: "drwa" finds Drawing. Folders from your
bookmarks are searched too. The button at the end of the folder bar lists the ones that don't
fit in it.

## Older computers

The menu is built shortly after you log in, so opening it doesn't wait. It uses no processor time while it is
closed. If a computer can't show the opening animation smoothly, the menu leaves it out by itself. Long search
results show the best matches first and add the rest a moment later.

## Tests

The checks run in hidden desktops with made-up apps and folders. They never touch your own desktop or files.
You need `Xvfb`, `xdotool` and `python3-pil`.

```bash
TMP_ROOT=$(mktemp -d) tests/all.sh
```

`tests/desk.sh` runs a single check, and `tests/24-slow.sh` measures a simulated old computer. The first lines
of each file say how. `docs/pictures.sh` takes the pictures on this page.

## More for Cinnamon

- [Arclight](https://github.com/ravimahdan/arclight): a calm theme, dark or light, in six accent colours
- [System Dashboard](https://github.com/ravimahdan/system-dashboard): CPU, GPU, memory, network and drives on the desktop
- [TODO Plus](https://github.com/ravimahdan/todo-plus): a task list on the desktop, with reminders and undo
- [Per-monitor brightness](https://github.com/ravimahdan/per-monitor-brightness): a brightness slider for each monitor

## Licence

GPL-3.0, see [LICENSE](LICENSE). The app symbols in `arc-deck@ravimahdan/icons` were drawn for
[Arclight](https://github.com/ravimahdan/arclight) and are included here, so you don't need Arclight.
Names of apps belong to their owners. Arc Deck isn't affiliated with Linux Mint.
