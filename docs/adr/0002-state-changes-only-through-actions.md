# State changes only through actions

The UI, tests, scenarios and the debug bridge all change the state by calling `Game.do_action(type, args)`, and nothing writes to the state any other way. Because every change takes the one path, a logged list of actions replays a session exactly, and a test or the bridge drives the game the same way a player's click does.
