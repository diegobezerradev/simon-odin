package main

import "core:math"
import "core:math/rand"
import rl "vendor:raylib"

@(private = "file")
MAX_PARTICLES :: 256

@(private = "file")
Particle :: struct {
	pos:      rl.Vector2,
	vel:      rl.Vector2,
	size:     f32,
	life:     f32,
	max_life: f32,
	color:    rl.Color,
	rotation: f32,
	rot_vel:  f32,
}

@(private = "file")
particles: [MAX_PARTICLES]Particle

@(private = "file")
particle_count: int

@(private = "file")
add_particle :: proc(p: Particle) {
	if particle_count >= MAX_PARTICLES {
		return
	}
	particles[particle_count] = p
	particle_count += 1
}

clear_particles :: proc() {
	particle_count = 0
}

spawn_burst :: proc(center: rl.Vector2, color: rl.Color, count: int) {
	for _ in 0 ..< count {
		angle := rand.float32_range(0, 2.0 * math.PI)
		speed := rand.float32_range(120, 420)
		life := rand.float32_range(0.35, 0.70)
		// Mix slightly toward white for variety
		tint := rl.WHITE if rand.float32() < 0.25 else color

		add_particle(
			Particle {
				pos      = center,
				vel      = {math.cos(angle) * speed, math.sin(angle) * speed},
				size     = rand.float32_range(6, 14),
				life     = life,
				max_life = life,
				color    = tint,
				rotation = rand.float32_range(0, 360),
				rot_vel  = rand.float32_range(-360, 360),
			},
		)
	}
}

spawn_confetti :: proc(count: int) {
	screen_w := f32(rl.GetScreenWidth())
	screen_h := f32(rl.GetScreenHeight())
	palette := [5]rl.Color{rl.RED, rl.BLUE, rl.GREEN, rl.GOLD, rl.WHITE}

	for _ in 0 ..< count {
		life := rand.float32_range(0.65, 1.15)
		add_particle(
			Particle {
				pos      = {rand.float32_range(screen_w * 0.2, screen_w * 0.8), screen_h * 0.35},
				vel      = {rand.float32_range(-260, 260), rand.float32_range(-420, -140)},
				size     = rand.float32_range(8, 16),
				life     = life,
				max_life = life,
				color    = palette[rand.int_max(len(palette))],
				rotation = rand.float32_range(0, 360),
				rot_vel  = rand.float32_range(-500, 500),
			},
		)
	}
}

update_particles :: proc(dt: f32) {
	i := 0
	for i < particle_count {
		p := &particles[i]
		p.life -= dt
		if p.life <= 0 {
			// O(1) swap-remove
			particle_count -= 1
			particles[i] = particles[particle_count]
			continue
		}

		p.vel.y += 520.0 * dt // gravity
		p.vel *= math.pow(f32(0.18), dt) // smooth air drag
		p.pos += p.vel * dt
		p.rotation += p.rot_vel * dt
		i += 1
	}
}

draw_particles :: proc() {
	for i in 0 ..< particle_count {
		p := particles[i]
		t := math.clamp(p.life / p.max_life, 0.0, 1.0)
		cur_size := p.size * (0.4 + 0.6 * t)
		c := p.color
		c.a = u8(f32(c.a) * t)

		rec := rl.Rectangle{p.pos.x, p.pos.y, cur_size, cur_size}
		origin := rl.Vector2{cur_size * 0.5, cur_size * 0.5}
		rl.DrawRectanglePro(rec, origin, p.rotation, c)
	}
}
