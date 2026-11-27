# All game state lives in GameState as JSON-friendly data

Every piece of game state, down to which part of the day is showing, is a field on `GameState` holding plain JSON-friendly data; nodes hold no state that matters. This is what lets a snapshot, a scenario, a replay and a save all be the same file format, and lets a scene be built fresh from the state at any moment.
