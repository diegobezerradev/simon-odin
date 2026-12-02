package main

import rl "vendor:raylib"

@(private = "file", rodata)
BUTTON_SOUND_PATHS := [4]cstring {
	"assets/sounds/button_1.wav",
	"assets/sounds/button_2.wav",
	"assets/sounds/button_3.wav",
	"assets/sounds/button_4.wav",
}

@(private = "file")
GAME_OVER_SOUND_PATH :: "assets/sounds/game_over.wav"

@(private = "file")
ROUND_CLEAR_SOUND_PATH :: "assets/sounds/round_clear.wav"

@(private = "file")
Audio :: struct {
	buttons:     [4]rl.Sound,
	game_over:   rl.Sound,
	round_clear: rl.Sound,
}

@(private = "file")
audio := Audio{}

init_audio :: proc() {
	rl.InitAudioDevice()
	for path, i in BUTTON_SOUND_PATHS {
		audio.buttons[i] = rl.LoadSound(path)
	}
	audio.game_over = rl.LoadSound(GAME_OVER_SOUND_PATH)
	audio.round_clear = rl.LoadSound(ROUND_CLEAR_SOUND_PATH)
}

shutdown_audio :: proc() {
	for s in audio.buttons {
		rl.UnloadSound(s)
	}
	rl.UnloadSound(audio.game_over)
	rl.UnloadSound(audio.round_clear)
	rl.CloseAudioDevice()
}

play_button_sound :: proc(index: int) {
	if index < 0 || index >= len(audio.buttons) {
		return
	}
	rl.StopSound(audio.buttons[index])
	rl.PlaySound(audio.buttons[index])
}

play_game_over_sound :: proc() {
	rl.StopSound(audio.game_over)
	rl.PlaySound(audio.game_over)
}

play_round_clear_sound :: proc() {
	rl.StopSound(audio.round_clear)
	rl.PlaySound(audio.round_clear)
}
