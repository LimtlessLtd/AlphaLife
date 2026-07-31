class_name RunnerEntity
extends Node2D

## Shared shape for anything Spawner scrolls down a lane and hit-tests
## against the Runner (obstacles and pickups both extend this).
var lane: int = 0
var resolved: bool = false
