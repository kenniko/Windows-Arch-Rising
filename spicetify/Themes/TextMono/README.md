# TextMono (Spicetify)

A derivative of the "Text" theme (spicetify-themes, MIT) with a monochrome palette, the wallpaper as the background, and font/contrast fixes.

## Installation
1. Copy the `TextMono` folder into the Spicetify Themes folder (find its location with `spicetify path userdata`, then open the `Themes` subfolder).
2. Run:
   spicetify config current_theme TextMono color_scheme Mono
   spicetify config inject_css 1 replace_colors 1 overwrite_assets 1
   spicetify apply

## Options (in the MONOCHROME + WALLPAPER section of user.css)
--panel-alpha, --sticky-alpha, --blur-amount, --wallpaper-dim, --image-filter.
Fonts are set in the "user settings" section at the very top (--font-family, --font-size, --font-weight).
