class_name FailFeedback

## Centralizes the "you failed" reaction so every obstacle-hit call site
## gets the exact same juice: real phone vibration on mobile exports,
## a desktop-friendly shake+flash+rumble fallback, a screen-filling roast
## phrase, a particle burst, and a harsh buzzer sound.
static func trigger(main: Node) -> void:
	if Settings.vibration_enabled:
		Input.vibrate_handheld(220)
		if Input.get_connected_joypads().size() > 0:
			Input.start_joy_vibration(0, 0.9, 0.9, 0.3)
	main.screen_shake(26.0, 0.35)
	main.flash_screen(Color(1.0, 0.15, 0.15, 0.55), 0.3)
	main.flash_edges(Color(0.15, 0.9, 0.35), 0.4)
	main.spawn_burst(main.runner.global_position, Color(1.0, 0.2, 0.15), 26)
	main.spawn_slam(Phrases.random_fail(), Color(1.0, 0.25, 0.25))
	SFX.play_fail()
	SFX.play_stinky()
