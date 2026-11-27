# The simulation is deterministic

Randomness comes only from the state's own generator (`state.roll()`, `state.chance()`, `state.pick()`), and time moves only in ticks of 0.1 s through the `wait` action; rules never use `randi()`, `randf()`, `Time` or `delta`. The same seed and the same actions then always give the same game, which snapshots and replays depend on.
