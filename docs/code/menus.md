---
summary: The main menu and the pause menu, their nodes and what each button does.
keywords: [main menu, pause menu, ESC, NewGameButton, PauseMenu, Game.paused, 메인 메뉴, 일시정지]
---
# Menus

## Main menu
`scenes/main_menu.tscn` (the main scene). New Game and Quit work. Continue and Settings are shown disabled.

## Pause menu
`scenes/pause_menu.gd`, node `PauseMenu`, buttons `PauseResume`, `PauseToMenu`, then `PauseLeave`, `PauseStay`.

- ESC opens it over the gameplay screen. It covers the screen and stops the clock (`Game.paused`, put back as it was on closing).
- Opening it puts down a held tool.
- Being open is not in the state.
