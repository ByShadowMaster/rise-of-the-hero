# Kenney UI Pack — RPG Expansion

Source of truth for interface chrome in this project.

Used by `scripts/ui/ui_style.gd` for:
- Panels (`panel_brown`, insets)
- Buttons (long / square / pressed states)
- HUD / progress bar slices
- Cursors (hand / sword)

Do not restyle individual menus with local StyleBoxFlat — call `UiStyle.apply_panel` / `apply_button` / `apply_nav_button` instead.
