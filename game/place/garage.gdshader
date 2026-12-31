shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
// The inside of a parking storey, for garage.gd: raw concrete overhead, painted walls and columns, a worn floor with bays, strip lamps that light all of it.
// COLOR.r names the part in sixteenths: 0 ceiling and beams, 1 column, 2 wall, 3 floor, 4 lamp, 5 red pipe, 6 wheel stop, 7 steel.
uniform sampler2DArray skin : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float layer = 0.0;
uniform vec3 mean = vec3(0.093);
uniform float deep = 6.0;
uniform float high = 4.0;       // from the floor of the cell to its ceiling
uniform float ground = 0.0;     // metres over the foot of the cell where the floor lies
uniform vec3 band : source_color = vec3(0.09, 0.25, 0.24);
uniform float power = 0.3;      // of the lamps, against the light outside
const vec3 LAMP = vec3(0.93, 1.0, 0.97);
varying vec3 at;                // in the cell, metres
varying float along;
varying flat float wide;
varying flat int part;
varying flat float seed;
varying flat vec3 v_right;      // along the wall, in the world. In a fragment MODEL_MATRIX lacks the instance's turn

void vertex() {
	wide = length(MODEL_MATRIX[0].xyz) * 8.0;
	at = VERTEX * vec3(wide / 8.0, 1.0, 1.0);
	at.y -= ground;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_right = normalize(MODEL_MATRIX[0].xyz);
	along = dot(world, v_right);
	seed = fract(sin(dot(floor(MODEL_MATRIX[3].xyz * 3.0), vec3(12.99, 78.23, 37.7))) * 43758.5);
	part = int(COLOR.r * 16.0 + 0.5);
}

float stripes(float x, float pixel) { return smoothstep(-pixel, pixel, abs(fract(x) - 0.5) - 0.25); }

// Light of the two strips of this cell and the next ones on a surface, without shadows.
float strips(vec3 p, vec3 n) {
	float each = wide * 0.5, sum = 0.0;
	float x = mod(p.x - each * 0.5 + each * 0.5, each) - each * 0.5;
	for (int i = -1; i <= 1; i++) {
		vec3 to = vec3(float(i) * each - x, high - ground - 0.42 - p.y, -2.6 - p.z);
		// A strip is long, so its light falls off more slowly than that of a point.
		float d2 = dot(to, to) + 0.25;
		sum += max(dot(n, to) / sqrt(d2), 0.0) / d2;
	}
	return sum + 0.10;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// In the cell's own directions: along the wall, up, out of the house.
	vec3 local = vec3(dot(world_n, v_right), world_n.y, dot(world_n, cross(v_right, vec3(0.0, 1.0, 0.0))));
	vec2 m = abs(local.y) > 0.6 ? vec2(along, at.z) : abs(local.x) > 0.6 ? vec2(at.z, at.y) : vec2(along, at.y);
	float pixel = max(length(dFdx(at)), length(dFdy(at)));
	vec3 fine = pow(texture(skin, vec3(m / 2.6, layer)).rgb, vec3(2.2)) / mean;
	float broad = pow(texture(skin, vec3(m.yx / 13.0 + 0.37, layer)).g, 2.2) / mean.g;
	float grain = clamp(dot(fine, vec3(0.333)), 0.3, 2.2), blot = clamp(broad, 0.4, 1.9);
	vec3 colour = vec3(0.30, 0.295, 0.28) * mix(1.0, grain, 0.55) * mix(1.0, blot, 0.35);
	float rough = 0.85, metal = 0.0;
	if (part == 0) {
		// Marks of the shuttering: boards of 1.2 m, and holes of the ties.
		vec2 board = abs(fract(m / vec2(2.4, 1.2)) - 0.5) * vec2(2.4, 1.2);
		float joint = min(1.2 - board.x, 0.6 - board.y);
		colour *= 1.0 - 0.3 * (1.0 - smoothstep(0.008, 0.012 + pixel, joint)) * clamp(0.02 / max(pixel, 0.02), 0.0, 1.0);
	} else if (part == 1 || part == 2) {
		float line = part == 1 ? 1.15 : 1.25;
		vec3 paint = mix(vec3(0.66, 0.665, 0.64), band, step(at.y, line));
		if (part == 1) {
			float s = stripes((at.y + m.x * 0.8) / 0.36, pixel * 2.5);
			vec3 warn = mix(vec3(0.03), vec3(0.72, 0.47, 0.03), s);
			paint = mix(vec3(0.66, 0.665, 0.64), warn, step(at.y, line) * step(0.12, at.y));
			// Doors and bumpers have rubbed it off here and there.
			paint = mix(paint, colour, smoothstep(1.15, 1.5, grain * blot) * step(at.y, line) * 0.8);
		}
		float soot = smoothstep(1.3, 0.0, abs(at.y - 0.45)) * smoothstep(1.3, 0.2, abs(mod(at.x, wide / 3.0) - wide / 6.0)) * float(part == 2);
		colour = paint * mix(1.0, grain, 0.13) * mix(1.0, blot, 0.22);
		colour *= 1.0 - 0.35 * soot * blot * 0.8;
		colour = mix(colour, colour * vec3(0.55, 0.52, 0.47), smoothstep(0.5, 0.0, at.y + (blot - 1.0) * 0.3) * 0.7);
		rough = mix(0.62, 0.42, step(at.y, line));
	} else if (part == 3) {
		colour = vec3(0.235, 0.235, 0.225) * mix(1.0, grain, 0.5) * mix(1.0, blot, 0.5);
		rough = clamp(0.62 - (blot - 1.0) * 0.25, 0.35, 0.8);
		float bay = wide / 3.0, x = mod(at.x + bay * 0.5, bay) - bay * 0.5, middle = abs(x) - bay * 0.5;
		float worn = smoothstep(1.55, 0.95, grain * mix(1.0, blot, 0.6));
		// Lines between the bays, and a yellow one along the way in.
		float in_bay = step(at.z, -0.8) * step(-5.3, at.z);
		colour = mix(colour, vec3(0.62), (1.0 - smoothstep(0.05, 0.05 + pixel, abs(x))) * in_bay * worn * 0.85);
		colour = mix(colour, vec3(0.62, 0.42, 0.05), (1.0 - smoothstep(0.06, 0.06 + pixel, abs(at.z + 0.32))) * worn * 0.8);
		// Rubber of the wheels, and oil under the engine.
		float tyre = smoothstep(0.17, 0.05, abs(abs(middle) - 0.74)) * smoothstep(-5.3, -4.0, at.z) * 0.4;
		float drop = smoothstep(0.75, 0.0, length(vec2(middle, (at.z + 4.1) * 0.7)) + (blot - 1.0) * 0.6) * 0.5;
		colour *= (1.0 - tyre * clamp(blot, 0.3, 1.2)) * (1.0 - drop);
		rough = mix(rough, 0.3, drop);
		// Swept dirt lies along the foot of the wall.
		colour = mix(colour, vec3(0.17, 0.15, 0.12), smoothstep(deep - 0.9, deep, -at.z + (blot - 1.0) * 0.4) * 0.6);
	} else if (part == 5) {
		colour = vec3(0.42, 0.035, 0.03) * mix(1.0, blot, 0.2);
		rough = 0.4;
	} else if (part == 6) {
		colour = mix(vec3(0.045), vec3(0.62, 0.42, 0.04), stripes(at.x / 0.5, pixel * 2.0)) * mix(1.0, blot, 0.4);
		rough = 0.75;
	} else if (part == 7) {
		colour = vec3(0.42, 0.43, 0.43) * mix(1.0, blot, 0.15);
		rough = 0.4;
		metal = 0.7;
	}
	ALBEDO = colour;
	ROUGHNESS = rough;
	METALLIC = metal;
	// How much of the street one sees from here.
	float d = max(-at.z, 0.0), h = high - ground - (local.y < -0.5 ? 0.0 : at.y);
	float open = 1.0 - d / sqrt(d * d + h * h + 0.01);
	float sees = abs(local.y) > 0.6 ? 0.62 * open + 0.05 : abs(local.x) > 0.6 ? 0.5 * open + 0.10 : local.z > 0.0 ? 0.20 : 0.12;
	// Corners keep a little less.
	float edge = min(h, max(at.y, 0.0));
	if (abs(local.y) < 0.6) sees *= 0.62 + 0.38 * smoothstep(0.0, 0.7, edge);
	AO = clamp(sees * 1.25, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.0;
	bool dead = part == 4 && seed > 0.86;
	EMISSION = part == 4 ? (dead ? vec3(0.02) : LAMP * (2.5 + power * 9.0)) : colour * LAMP * strips(at, local) * power * 3.0;
}
