shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, world_vertex_coords;
// Water that tyres throw up from a wet road: mist that hangs behind a vehicle and drops in it. spray.gd puts one bundle of squares behind each wheel. The bundle does not move
// by itself: each square asks how old it is by now, and that says where it is, how large and how thin.
// INSTANCE_CUSTOM: metres a second, how much water, 1 for the left side and -1 for the right (0 for a single wheel), and a dice.
#include "res://addons/anka_world/lamplight.gdshaderinc"
const float LIFE = 0.85;
const int CARS = 12;
uniform float seconds = 0.0;
// Light on a white card outside, by day.
uniform vec3 day = vec3(0.0);
uniform sampler2D cloud : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
// Lamps of the vehicles near by, where they are and how strong, and which way they shine: beams.gd.
uniform int cars = 0;
uniform vec4 car_lamps[CARS];
uniform vec3 car_tones[CARS];
uniform vec3 car_ways[CARS];
varying vec4 tone;
varying vec4 look;      // where in the cloud, whether drops, how large on the road

float dice(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

void vertex() {
	float speed = INSTANCE_CUSTOM.x, water = INSTANCE_CUSTOM.y, side = INSTANCE_CUSTOM.z;
	float own = UV2.x + INSTANCE_CUSTOM.w * 7.0;
	// One after the other and only a little by chance: ages thrown by dice gathered in puffs, like smoke from an exhaust.
	bool drops = UV2.y > 0.5;
	float turn = seconds / LIFE + (UV2.x + 0.8 * dice(own)) / (drops ? 9.0 : 16.0) + INSTANCE_CUSTOM.w;
	float age = fract(turn);
	own += floor(turn) * 0.37;
	vec4 d = vec4(dice(own + 1.3), dice(own + 2.7), dice(own + 4.1), dice(own + 5.9));
	float t = age * LIFE * (drops ? 0.6 : 1.0);
	// It leaves the tyre with some of the vehicle's own speed, which the air takes from it. So it stays behind more and more.
	float back = speed * t * mix(0.45, 0.95, smoothstep(0.0, 0.5, t)) + d.x * 0.35;
	float high = drops ? 0.12 + (0.8 + 2.4 * d.y * min(speed / 12.0, 1.3)) * t - 4.9 * t * t : 0.1 + (0.1 + 0.035 * speed) * pow(age, 0.6) * (0.35 + 0.9 * d.y);
	float out_ = side * (0.05 + (0.35 + 0.6 * d.z) * age) + (d.w - 0.5) * (0.24 + 0.9 * age);
	mat3 turned_ = mat3(MODEL_MATRIX);
	vec3 at = MODEL_MATRIX[3].xyz + turned_[2] * back - turned_[0] * out_ + vec3(0.0, max(high, 0.03), 0.0);
	float wide = drops ? 0.3 + 0.6 * age : mix(0.2, 0.8 + 0.03 * speed, sqrt(age)) * mix(0.8, 1.2, d.z);
	vec2 corner = UV - 0.5;
	VERTEX = at + INV_VIEW_MATRIX[0].xyz * corner.x * wide - INV_VIEW_MATRIX[1].xyz * corner.y * wide * (drops ? 0.8 : 0.72);
	look = vec4(d.xy * 7.0, drops ? 1.0 : 0.0, wide);
	vec3 from = CAMERA_POSITION_WORLD - at;
	float away = length(from);
	from /= away;
	float thick = water * smoothstep(0.0, 0.06, age) * pow(1.0 - age, 1.4) * smoothstep(3.0, 14.0, speed) * smoothstep(0.7, 2.2, away) * smoothstep(52.0, 35.0, away);
	// Mist throws light on more than back: a lamp behind it makes it shine.
	vec3 light = day + 1.6 * anka_lamplight(at, CAMERA_POSITION_WORLD);
	for (int i = 0; i < cars; i++) {
		vec3 to = at - car_lamps[i].xyz;
		float far = dot(to, to);
		to *= inversesqrt(far + 1e-3);
		light += car_tones[i] * car_lamps[i].w / (far + 1.5) * smoothstep(0.1, 0.85, dot(to, car_ways[i])) * (0.35 + 2.6 * pow(max(dot(to, from), 0.0), 5.0));
	}
	// Young mist lies close together behind the tyre and would be a ball there.
	tone = vec4(light, thick * (drops ? 0.9 : 0.22 * mix(0.35, 1.0, smoothstep(0.0, 0.4, age))));
	if (thick < 0.004) VERTEX = vec3(0.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float thick = tone.a;
	if (look.z > 0.5) {
		// Drops, drawn out by the shutter.
		float grain = textureLod(cloud, look.xy + UV * vec2(1.5, 0.75), 0.0).r;
		thick *= smoothstep(0.72, 0.86, grain) * smoothstep(1.0, 0.35, r);
	} else {
		float grain = textureLod(cloud, look.xy + UV * 0.11, 0.0).r * 0.6 + textureLod(cloud, look.yx + UV * 0.31, 0.0).r * 0.4;
		thick *= smoothstep(1.0, 0.1, r + (0.5 - grain) * 0.9);
	}
	float d = textureLod(depth, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	d = d * 2.0 - 1.0;
#endif
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	thick *= clamp((VERTEX.z - behind.z / behind.w) / 0.35 + 0.25, 0.0, 1.0);
	ALBEDO = tone.rgb;
	ALPHA = clamp(thick, 0.0, 0.92);
}
