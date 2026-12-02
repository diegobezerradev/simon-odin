package main

import "core:fmt"
import "core:math/rand"
import rl "vendor:raylib"

@(private = "file")
BACKGROUND_COLOR :: rl.Color{20, 24, 30, 255}

Phase :: enum {
	Ready,
	Showing,
	Input,
	Game_Over,
}

Simon :: struct {
	phase:       Phase,
	sequence:    [dynamic]int,
	input_index: int,
	phase_time:  f32,
}

@(private = "file", rodata)
COLORS := [4]rl.Color{rl.RED, rl.BLUE, rl.GREEN, rl.GOLD}

@(private = "file", rodata)
KEYS := [4]rl.KeyboardKey{.ONE, .TWO, .THREE, .FOUR}

@(private = "file", rodata)
PHASE_MESSAGES := [Phase]cstring {
	.Ready     = "Press ENTER or SPACE to start",
	.Showing   = "Watch the pattern",
	.Input     = "Repeat it with keys 1-4",
	.Game_Over = "GAME OVER - press R or ENTER to restart",
}

simon := Simon{}

@(private = "file", require_results)
button_rec :: proc(index: int) -> rl.Rectangle {
	screen_w := f32(rl.GetScreenWidth())
	screen_h := f32(rl.GetScreenHeight())
	size := screen_h * .22
	gap := size * .12
	origin := rl.Vector2 {
		screen_w * .5 - size - gap * .5,
		screen_h * .5 - size - gap * .5,
	}
	x := origin.x + f32(index % 2) * (size + gap)
	y := origin.y + f32(index / 2) * (size + gap)
	return rl.Rectangle{x, y, size, size}
}

@(private = "file", require_results)
active_item :: proc() -> (int, bool) {
	step := int(simon.phase_time / .7)
	if step >= len(simon.sequence) {
		return 0, false
	}
	in_step := simon.phase_time - f32(step) * .7
	if in_step < .42 {
		return simon.sequence[step], true
	}

	return 0, false
}

@(private = "file")
init_game :: proc() {
	clear(&simon.sequence)
	next_round()
}

@(private = "file")
next_round :: proc() {
	simon.phase = .Showing
	simon.input_index = 0
	simon.phase_time = 0
	append(&simon.sequence, rand.int_max(4))
}

@(private = "file")
update_ready :: proc() {
	if rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE) {
		init_game()
	}
}

@(private = "file")
update_showing :: proc() {
	simon.phase_time += rl.GetFrameTime()
	if simon.phase_time >= f32(len(simon.sequence)) * .7 {
		simon.phase = .Input
		simon.phase_time = 0
		simon.input_index = 0
	}
}

@(private = "file")
update_input :: proc() {
	for key, i in KEYS {
		if rl.IsKeyPressed(key) {
			if i == simon.sequence[simon.input_index] {
				simon.input_index += 1
				if simon.input_index >= len(simon.sequence) {
					next_round()
				}
			} else {
				simon.phase = .Game_Over
			}
			return
		}
	}
}

@(private = "file")
update_game_over :: proc() {
	if rl.IsKeyPressed(.R) || rl.IsKeyPressed(.ENTER) {
		init_game()
	}
}

update :: proc() {
	switch simon.phase {
	case .Ready:
		update_ready()
	case .Showing:
		update_showing()
	case .Input:
		update_input()
	case .Game_Over:
		update_game_over()
	}
}

@(private = "file")
draw_centered_text :: proc(text: cstring, y, font_size: i32, color: rl.Color) {
	text_width := rl.MeasureText(text, font_size)
	x := (rl.GetScreenWidth() - text_width) / 2
	rl.DrawText(text, x, y, font_size, color)
}

draw :: proc() {
	rl.BeginDrawing()
	rl.ClearBackground(BACKGROUND_COLOR)

	draw_centered_text("SIMON", 80, 64, rl.WHITE)

	lit_idx: int
	is_lit: bool

	if simon.phase == .Showing {
		lit_idx, is_lit = active_item()
	}

	for color, i in COLORS {
		rect := button_rec(i)

		draw_color := rl.WHITE if (is_lit && i == lit_idx) else color
		rl.DrawRectangleRec(rect, draw_color)
		rl.DrawRectangleLinesEx(rect, 6.0, rl.BLACK)

		text := fmt.ctprintf("%d", i + 1)
		font_size := i32(56)
		text_width := rl.MeasureText(text, font_size)
		rl.DrawText(
			text,
			i32(rect.x + rect.width * .5 - f32(text_width) * .5),
			i32(rect.y + rect.height * .5 - 28),
			font_size,
			rl.BLACK,
		)
	}

	msg_y := i32(f32(rl.GetScreenHeight()) * .85)
	draw_centered_text(PHASE_MESSAGES[simon.phase], msg_y, 28, rl.WHITE)

	if len(simon.sequence) > 0 && simon.phase != .Game_Over {
		score := fmt.ctprintf("Round: %d", len(simon.sequence))
		rl.DrawText(score, 40, 40, 28, rl.LIGHTGRAY)
	}

	rl.EndDrawing()
}
