package main

import "core:fmt"
import "core:math"
import "core:math/rand"
import rl "vendor:raylib"

@(private = "file")
BACKGROUND_COLOR :: rl.Color{20, 24, 30, 255}

@(private = "file")
STEP_DURATION :: f32(0.7)

@(private = "file")
ROUND_CLEAR_DURATION :: f32(0.65)

@(private = "file")
FLASH_DECAY_SPEED :: f32(2.6)

Phase :: enum {
	Ready,
	Showing,
	Input,
	Round_Clear,
	Game_Over,
}

Simon :: struct {
	phase:           Phase,
	sequence:        [dynamic]int,
	input_index:     int,
	phase_time:      f32,
	last_shown_step: int,
	flash:           [4]f32,
	hovered:         int,
	shake_time:      f32,
	shake_duration:  f32,
	shake_strength:  f32,
	error_flash:     f32,
}

@(private = "file", rodata)
COLORS := [4]rl.Color{rl.RED, rl.BLUE, rl.GREEN, rl.GOLD}

@(private = "file", rodata)
KEYS := [4]rl.KeyboardKey{.ONE, .TWO, .THREE, .FOUR}

@(private = "file", rodata)
PHASE_MESSAGES := [Phase]cstring {
	.Ready       = "Press ENTER, SPACE or click to start",
	.Showing     = "Watch the pattern",
	.Input       = "Repeat it with keys 1-4 or click",
	.Round_Clear = "NICE! Get ready...",
	.Game_Over   = "GAME OVER - press R, ENTER or click to restart",
}

simon := Simon {
	last_shown_step = -1,
	hovered         = -1,
}

@(private = "file", require_results)
lerp_color :: proc(a, b: rl.Color, t: f32) -> rl.Color {
	clamped := math.clamp(t, 0.0, 1.0)
	return rl.Color {
		u8(math.lerp(f32(a.r), f32(b.r), clamped)),
		u8(math.lerp(f32(a.g), f32(b.g), clamped)),
		u8(math.lerp(f32(a.b), f32(b.b), clamped)),
		u8(math.lerp(f32(a.a), f32(b.a), clamped)),
	}
}

@(private = "file", require_results)
expand_rect :: proc(rect: rl.Rectangle, amount: f32) -> rl.Rectangle {
	return rl.Rectangle {
		x      = rect.x - amount,
		y      = rect.y - amount,
		width  = rect.width + amount * 2.0,
		height = rect.height + amount * 2.0,
	}
}

@(private = "file", require_results)
rect_center :: proc(rect: rl.Rectangle) -> rl.Vector2 {
	return {rect.x + rect.width * 0.5, rect.y + rect.height * 0.5}
}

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

@(private = "file")
trigger_button :: proc(index: int) {
	if index < 0 || index >= len(simon.flash) {
		return
	}
	simon.flash[index] = 1.0
	play_button_sound(index)
}

@(private = "file")
trigger_shake :: proc(duration, strength: f32) {
	simon.shake_time = duration
	simon.shake_duration = duration
	simon.shake_strength = strength
}

@(private = "file")
init_game :: proc() {
	clear(&simon.sequence)
	clear_particles()
	simon.flash = {}
	simon.error_flash = 0
	simon.shake_time = 0
	next_round()
}

@(private = "file")
next_round :: proc() {
	simon.phase = .Showing
	simon.input_index = 0
	simon.phase_time = 0
	simon.last_shown_step = -1
	append(&simon.sequence, rand.int_max(4))
}

@(private = "file")
handle_button_press :: proc(index: int) {
	if index == simon.sequence[simon.input_index] {
		trigger_button(index)
		spawn_burst(rect_center(button_rec(index)), COLORS[index], 20)
		simon.input_index += 1
		if simon.input_index >= len(simon.sequence) {
			simon.phase = .Round_Clear
			simon.phase_time = 0
			play_round_clear_sound()
			spawn_confetti(48)
		}
	} else {
		simon.flash[index] = 0.6
		simon.error_flash = 1.0
		trigger_shake(0.35, 16.0)
		simon.phase = .Game_Over
		play_game_over_sound()
	}
}

@(private = "file")
update_ready :: proc() {
	if rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE) || rl.IsMouseButtonPressed(.LEFT) {
		init_game()
	}
}

@(private = "file")
update_showing :: proc(dt: f32) {
	step := int(simon.phase_time / STEP_DURATION)
	if step != simon.last_shown_step && step < len(simon.sequence) {
		simon.last_shown_step = step
		trigger_button(simon.sequence[step])
	}

	simon.phase_time += dt
	if simon.phase_time >= f32(len(simon.sequence)) * STEP_DURATION {
		simon.phase = .Input
		simon.phase_time = 0
		simon.input_index = 0
	}
}

@(private = "file")
update_input :: proc() {
	for key, i in KEYS {
		if rl.IsKeyPressed(key) {
			handle_button_press(i)
			return
		}
	}

	if simon.hovered >= 0 && rl.IsMouseButtonPressed(.LEFT) {
		handle_button_press(simon.hovered)
	}
}

@(private = "file")
update_round_clear :: proc(dt: f32) {
	simon.phase_time += dt
	if simon.phase_time >= ROUND_CLEAR_DURATION {
		next_round()
	}
}

@(private = "file")
update_game_over :: proc() {
	if rl.IsKeyPressed(.R) || rl.IsKeyPressed(.ENTER) || rl.IsMouseButtonPressed(.LEFT) {
		init_game()
	}
}

update :: proc() {
	dt := rl.GetFrameTime()

	for i in 0 ..< len(simon.flash) {
		simon.flash[i] = max(0.0, simon.flash[i] - dt * FLASH_DECAY_SPEED)
	}

	simon.shake_time = max(0.0, simon.shake_time - dt)
	simon.error_flash = max(0.0, simon.error_flash - dt * 2.5)
	update_particles(dt)

	// Update mouse hover state
	simon.hovered = -1
	if simon.phase == .Input {
		mouse := rl.GetMousePosition()
		for i in 0 ..< len(COLORS) {
			if rl.CheckCollisionPointRec(mouse, button_rec(i)) {
				simon.hovered = i
				break
			}
		}
	}
	rl.SetMouseCursor(.POINTING_HAND if simon.hovered >= 0 else .DEFAULT)

	switch simon.phase {
	case .Ready:
		update_ready()
	case .Showing:
		update_showing(dt)
	case .Input:
		update_input()
	case .Round_Clear:
		update_round_clear(dt)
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

	camera := rl.Camera2D {
		zoom = 1.0,
	}
	if simon.shake_time > 0 && simon.shake_duration > 0 {
		intensity := (simon.shake_time / simon.shake_duration) * simon.shake_strength
		camera.offset = {
			rand.float32_range(-intensity, intensity),
			rand.float32_range(-intensity, intensity),
		}
	}

	rl.BeginMode2D(camera)

	draw_centered_text("SIMON", 80, 64, rl.WHITE)

	for color, i in COLORS {
		base_rect := button_rec(i)
		f := simon.flash[i]
		is_hovered := simon.hovered == i
		// Smooth ease-out curve for scale pop and glow
		ease := 1.0 - (1.0 - f) * (1.0 - f)

		hover_px := base_rect.width * 0.015 if is_hovered else f32(0.0)
		pop_px := base_rect.width * 0.045 * ease + hover_px
		rect := expand_rect(base_rect, pop_px)

		// Drop shadow
		shadow_rect := rect
		shadow_rect.y += 8.0 - 4.0 * ease
		rl.DrawRectangleRounded(shadow_rect, 0.16, 12, rl.Color{0, 0, 0, 100})

		// Soft colored glow halo while lit
		if f > 0.01 {
			halo_rect := expand_rect(rect, 10.0 * ease)
			halo_color := rl.Color{color.r, color.g, color.b, u8(ease * 120.0)}
			rl.DrawRectangleRounded(halo_rect, 0.20, 12, halo_color)
		}

		hover_tint := f32(0.14) if is_hovered else f32(0.0)
		draw_color := lerp_color(color, rl.WHITE, max(ease * 0.85, hover_tint))
		border_color := lerp_color(rl.BLACK, rl.WHITE, max(ease * 0.6, f32(0.45) if is_hovered else f32(0.0)))

		rl.DrawRectangleRounded(rect, 0.16, 12, draw_color)
		rl.DrawRectangleRoundedLinesEx(rect, 0.16, 12, 5.0, border_color)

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

	draw_particles()

	msg_y := i32(f32(rl.GetScreenHeight()) * .85)
	msg_color := rl.GOLD if simon.phase == .Round_Clear else rl.WHITE
	draw_centered_text(PHASE_MESSAGES[simon.phase], msg_y, 28, msg_color)

	if len(simon.sequence) > 0 && simon.phase != .Game_Over {
		score := fmt.ctprintf("Round: %d", len(simon.sequence))
		rl.DrawText(score, 40, 40, 28, rl.LIGHTGRAY)
	}

	rl.EndMode2D()

	// Translucent red flash on error
	if simon.error_flash > 0.01 {
		alpha := u8(simon.error_flash * 110.0)
		rl.DrawRectangle(0, 0, rl.GetScreenWidth(), rl.GetScreenHeight(), rl.Color{230, 41, 55, alpha})
	}

	rl.EndDrawing()
}
