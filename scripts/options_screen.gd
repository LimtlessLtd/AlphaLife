extends Node2D

## Options / Settings screen (.todo.md Core UX) - SFX/Music volume sliders
## driving the "SFX"/"Music" audio buses (settings.gd), plus a vibration
## on/off toggle gating fail_feedback.gd's Input.vibrate_handheld() call.
## Reached from TitleScreen.tscn's OPTIONS button; settings persist in their
## own user://settings.json, deliberately separate from SaveSystem.gd's
## save.json so wiping game progress can never wipe these too.

func _ready() -> void:
	Settings.ensure_loaded()
	var vp_size: Vector2 = get_viewport().get_visible_rect().size

	var bg := ColorRect.new()
	bg.size = vp_size
	bg.color = Color(0.1, 0.08, 0.16)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var title := Label.new()
	title.text = "OPTIONS"
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.position = Vector2(0, 24)
	title.size = Vector2(vp_size.x, 56)
	add_child(title)

	var back := Button.new()
	back.text = "< TITLE"
	back.position = Vector2(20, 24)
	back.size = Vector2(110, 40)
	back.add_theme_font_size_override("font_size", 16)
	back.pressed.connect(_go_back)
	add_child(back)

	var col_x: float = vp_size.x / 2.0 - 180.0
	var col_w: float = 360.0
	var y: float = 140.0

	var sfx_label := Label.new()
	sfx_label.position = Vector2(col_x, y)
	sfx_label.size = Vector2(col_w, 24)
	sfx_label.add_theme_font_size_override("font_size", 18)
	sfx_label.add_theme_color_override("font_color", Color(1, 1, 1))
	add_child(sfx_label)
	y += 30.0

	var sfx_slider := HSlider.new()
	sfx_slider.position = Vector2(col_x, y)
	sfx_slider.size = Vector2(col_w, 24)
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 100.0
	sfx_slider.step = 1.0
	sfx_slider.value = Settings.sfx_volume * 100.0
	sfx_slider.value_changed.connect(func(v: float):
		Settings.set_sfx_volume(v / 100.0)
		sfx_label.text = "SFX VOLUME: %d%%" % int(v)
		SFX.play_ui_toggle()
	)
	add_child(sfx_slider)
	sfx_label.text = "SFX VOLUME: %d%%" % int(sfx_slider.value)
	y += 60.0

	var music_label := Label.new()
	music_label.position = Vector2(col_x, y)
	music_label.size = Vector2(col_w, 24)
	music_label.add_theme_font_size_override("font_size", 18)
	music_label.add_theme_color_override("font_color", Color(1, 1, 1))
	add_child(music_label)
	y += 30.0

	var music_slider := HSlider.new()
	music_slider.position = Vector2(col_x, y)
	music_slider.size = Vector2(col_w, 24)
	music_slider.min_value = 0.0
	music_slider.max_value = 100.0
	music_slider.step = 1.0
	music_slider.value = Settings.music_volume * 100.0
	music_slider.value_changed.connect(func(v: float):
		Settings.set_music_volume(v / 100.0)
		music_label.text = "MUSIC VOLUME: %d%%" % int(v)
	)
	add_child(music_slider)
	music_label.text = "MUSIC VOLUME: %d%%" % int(music_slider.value)
	y += 60.0

	var vibration_check := CheckBox.new()
	vibration_check.text = "VIBRATION"
	vibration_check.position = Vector2(col_x, y)
	vibration_check.size = Vector2(col_w, 32)
	vibration_check.add_theme_font_size_override("font_size", 18)
	vibration_check.add_theme_color_override("font_color", Color(1, 1, 1))
	vibration_check.button_pressed = Settings.vibration_enabled
	vibration_check.toggled.connect(func(v: bool):
		Settings.set_vibration_enabled(v)
		SFX.play_ui_toggle()
		if v:
			Input.vibrate_handheld(120)
	)
	add_child(vibration_check)

	Music.play_title()

func _go_back() -> void:
	SFX.play_ui_toggle()
	Music.stop_title()
	get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")
