# theme

One command to retheme everything from a single [base16](https://github.com/tinted-theming/home)
scheme. Stow package, Python 3 standard library only.

```sh
theme list                 # schemes, * = current
theme set gruvbox-dark-hard   # substring is fine: `theme set mocha`
theme toggle               # dark <-> light (pairs live in schemes/pairs)
theme pick                 # fzf picker with a palette preview
theme apply                # re-render after editing a template
theme init                 # ONE-TIME: wires GTK + Zen (files outside this repo)
theme doctor               # what is wired, what is not
```

## How it works

`schemes/*.yaml` (tinted-theming format) + `templates/*` → generated files → each app is told
to reload. Any scheme from <https://github.com/tinted-theming/schemes> (`base16/`) works by
dropping the file into `~/.config/theme/schemes/`.

A scheme file may also define derived colors (`ansi1`..`ansi15`, `fg`, `accent`, ...) to
override the base16 defaults. The gruvbox schemes use this to keep the classic gruvbox
terminal palette (darker "normal" colors) and to select `gruvbox.nvim`.

| App | How it is themed | When it takes effect |
|---|---|---|
| kitty | `~/.config/kitty/current-theme.conf`, included by `kitty.conf` | live (SIGUSR1) |
| neovim | `~/.local/state/theme/nvim.json`, applied + file-watched by `lua/rc/theme.lua` | live, every instance |
| starship | generated config = your `starship.toml` + a `[palettes.theme]` block | next prompt |
| fzf | `FZF_THEME_COLORS`, re-read by a zsh `precmd` hook (`theme.zsh`) | next prompt, open shells too |
| bat / man | `BAT_THEME=base16` follows the terminal's 16 colors | automatic |
| btop | `~/.config/btop/themes/current.theme` (`color_theme = "current"`) | next btop start* |
| zathura | `~/.config/zathura/current-theme`, `include`d by `zathurarc` | new windows |
| GTK 3/4, libadwaita (Files/Nautilus, Settings, ...) | `theme-colors.css` imported from `gtk.css`, plus `color-scheme` via gsettings | open apps repaint (best effort), others on next launch |
| Zen | `chrome/zen-theme-*.css` imported from `userChrome.css`/`userContent.css` | **restart Zen** |

\* btop can re-read its theme on SIGUSR2, but btop <= 1.3.1 (Ubuntu 24.04 ships 1.3.0) is
**killed** by that signal and newer versions exited intermittently in testing. Hot reload is
therefore opt-in: `THEME_BTOP_RELOAD=1`.

## Adding things

* **A scheme**: drop a `.yaml` into `schemes/`. For `theme toggle`, add a line to `schemes/pairs`.
* **Another app**: copy `templates/extra/example-app.conf.disabled` to `templates/extra/<name>`,
  set the `theme-dest:` header and use any `{{placeholder}}` from the other templates
  (`{{bg}}`, `{{fg}}`, `{{accent}}`, `{{base0A}}`, `{{ansi4}}`, `{{base0D.rgb}}`, `{{base0D.hex}}`, ...).
* **Reload something after a switch**: executable scripts in `hooks.d/` run after every
  `theme set` with `THEME_NAME`, `THEME_VARIANT` and `THEME_<COLOR>` in the environment.

## Notes

* GTK3 apps follow Adwaita-style named colors. If a GTK3 app ignores them, force an Adwaita-based
  base theme: `THEME_GTK_DARK=Adwaita-dark THEME_GTK_LIGHT=Adwaita theme set ...`. Flatpak apps
  need `flatpak override --user --filesystem=xdg-config/gtk-4.0:ro` to see the generated CSS.
* If `~/.zen/<profile>/user.js` is a symlink (e.g. into this repo), `theme init` will not edit it;
  add `user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);` there yourself.
* Generated files that land inside stowed directories are git-ignored (see the repo `.gitignore`).
* Schemes in `schemes/` are copies from tinted-theming/schemes (MIT, see `LICENSE-tinted-theming-schemes`).
