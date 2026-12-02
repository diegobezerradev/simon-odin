package main

import rl "vendor:raylib"

WINDOW_WIDTH :: 1280
WINDOW_HEIGHT :: 720
WINDOW_TITLE :: "Simon"

main :: proc() {
	rl.SetConfigFlags({.WINDOW_RESIZABLE})
	rl.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, WINDOW_TITLE)
	defer rl.CloseWindow()

	init_audio()
	defer shutdown_audio()

	rl.SetWindowMinSize(640, 480)
	rl.SetTargetFPS(60)
	defer delete(simon.sequence)

	for !rl.WindowShouldClose() {
		update()
		draw()

		// NOTE(diego): Frees all memory allocated with the temp_allocator at the end of every frame.
		free_all(context.temp_allocator)
	}
}
