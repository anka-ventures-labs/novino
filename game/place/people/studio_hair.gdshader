shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// The hair of a performer of the private studio, as the studio combed it: tools/people/studio/strands.py has bent every hair where it lies, and here each is
// a strip that turns to the eye. The short hair of the public cast is made the same way (tools/people/fibres.py) and drawn by the same program. How several hairs are painted on one strip follows the studio's hair25/population.gdshader, same owner; the light is ours.
// UV: which side of the strip, and root to tip. UV2: how wide in millimetres, and a number by which hairs differ. On the vertices: RGB the square root of
// the colour, A how much sky the hair above lets through. NORMAL is that of the whole head of hair, TANGENT goes along the hair.
#include "light.gdshaderinc"
#include "swing.gdshaderinc"
uniform vec3 gain = vec3(1.0);	// farther off fewer hairs are drawn: how much wider each is then
uniform float last = 0.0;	// and in a fourth set, which only short hair has
uniform float loose = 0.0;	// how far the ends move in the wind, for the lengths that hang
// Of the public cast only the red of the vertices is used: how dark or light a hair is. Its colour is that of whoever wears it, and it greys hair by hair.
uniform float dyed = 0.0;
uniform vec3 hair : source_color = vec3(0.09, 0.075, 0.07);
uniform float grey = 0.0;
uniform float covered = 0.0;	// under a helmet, whose shell is the upper half of a ball of one metre in the space of `shell`
uniform mat4 shell;
varying vec4 room;
varying float roof;
varying float cover;
varying float thin;
varying float calm;	// how much of the sun short hair throws back. It lies every way, so somewhere each lock shines, and young hair would look grey. Farther off the gaps between hairs count, which nothing here draws
varying float unlike;	// how much hairs differ in what they throw back: far away single ones would flash

void vertex() {
	float fall = loose * UV.y * UV.y;
	if (fall > 0.0001) VERTEX += (inverse(MODEL_MATRIX) * vec4(1.0, 0.0, 0.4, 0.0)).xyz * 0.006 * sin(TIME * 1.7 + VERTEX.y * 9.0 + UV2.y * 0.7) * fall;
	if (loose > 0.0) VERTEX = swung(VERTEX, 0.86 + 0.28 * UV2.y, TANGENT);
	if (covered > 0.5) {
		// It presses the hair flat, and lets it out again below the rim.
		vec3 q = (shell * vec4(VERTEX, 1.0)).xyz;
		float most = 0.9 + 3.0 * max(-q.y - 0.08, 0.0);
		VERTEX = (inverse(shell) * vec4(q * most / max(length(q), most), 1.0)).xyz;
	}
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 eye = PROJECTION_MATRIX[3][3] > 0.5 ? INV_VIEW_MATRIX[2].xyz : INV_VIEW_MATRIX[3].xyz - place;
	vec3 along = normalize((MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz);
	vec3 across = cross(along, normalize(eye));
	// What hangs free has only air behind it, and from near the gaps show at once. From farther off nobody sees them, and broad strips would cost a fight dear.
	float wide = UV2.x * 0.001 * (1.0 + 0.8 * loose * smoothstep(0.15, 0.40, UV.y) * smoothstep(4.0, 2.5, length(eye)));
	thin = 1.0 - smoothstep(0.14, 0.38, UV2.x);
	cover = 1.0;
	// Short hairs lie every way, and each would glitter on its own.
	unlike = (UV2.y - 0.5) * (dyed > 0.5 ? 0.5 : 1.0);
	float many = 0.0, far = 0.0;
	if (PROJECTION_MATRIX[3][3] < 0.5) {
		float pixel = 2.0 * length(eye) / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
		many = smoothstep(0.0007, 0.003, pixel);
		far = smoothstep(0.0018, 0.0055, pixel);
		unlike *= 1.0 - 0.75 * many;
		// tools/people/studio/groom.py says from which size of a pixel the coarser faces are taken.
		wide *= mix(mix(mix(1.0, gain.x, smoothstep(0.00055, 0.00077, pixel)), gain.y, smoothstep(0.0016, 0.0023, pixel)), gain.z, smoothstep(0.0068, 0.0099, pixel));
		if (last > 0.0) wide *= mix(1.0, last / gain.z, smoothstep(0.0121, 0.0176, pixel));
		// No strip is thinner than a pixel. It lets the rest of the light through instead.
		float least = pixel * 1.1 * smoothstep(0.007, 0.072, UV2.x);
		cover = wide / max(max(wide, least), 1e-6);
		wide = max(wide, least);
	}
	// A head a few pixels high is covered by hair, and no brow shines through it.
	if (dyed > 0.5 && many > 0.5) cover = mix(cover, 1.0, 0.85 * smoothstep(0.006, 0.02, 2.0 * length(eye) / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]))));
	// The dark long hair of a performer was grey in the sun from a few steps away, for there the gaps count as well. Face to face it keeps all of its shine.
	calm = dyed > 0.5 ? mix(0.55, 0.25, many) : mix(1.0, 0.3, far);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(across / max(length(across), 0.0002) * 0.5 * UV.x * wide, 0.0)).xyz;
	if (dyed > 0.5) {
		float t = COLOR.r;
		vec3 c = hair * (0.50 + t) * mix(vec3(1.0), vec3(1.30, 1.08, 0.94), UV2.y * UV.y * 0.7);
		// Farther off a strip stands for many hairs, of which some are grey, or a grey head would be striped.
		float white = mix(smoothstep(-0.05, 0.35, grey * 1.25 - fract(UV2.y * 3.7)), clamp(grey * 1.1, 0.0, 1.0), many);
		white = max(white, smoothstep(0.45, 0.75, grey) * 0.82) * step(0.01, grey);
		c = mix(c, vec3(0.30, 0.29, 0.275) * (0.70 + 0.6 * t), white * mix(0.55, 1.0, grey));
		COLOR.rgb = sqrt(c);
	}
	// Not for the shadow of the sun, which is drawn several times and has no use for it.
	roof = 1.0;
	room = vec4(0.0);
	if (PROJECTION_MATRIX[3][3] < 0.5) roof = surroundings(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz), room).x;
}

void fragment() {
	float edge = UV.x;
	// Hairs side by side on the strip, as many as the picture can show.
	float px = clamp(fwidth(edge), 0.01, 6.0);
	float twist = UV2.y * 731.0 + UV.y * 1.33 + 0.59 * sin(UV.y * 14.0 + UV2.y * 52.0);
	float streak = 0.0;
	if (px < 2.1) streak = (1.0 - smoothstep(0.58, 2.1, px)) * (1.0 - 0.95 * thin) * 0.30 * sin(5.6 * edge + twist);
	if (px < 0.87) streak += (1.0 - thin) * ((1.0 - smoothstep(0.22, 0.87, px)) * 0.47 * sin(13.81 * edge + 1.496 * twist) + (1.0 - smoothstep(0.07, 0.43, px)) * 0.28 * sin(29.7 * edge + 1.84 * twist));
	float a = 1.0 - smoothstep(0.52, 1.17, abs(edge));
	ALPHA = clamp((0.86 + 0.079 * streak + 0.053 * UV2.y) * (0.43 + 0.689 * a) * mix(0.35, 1.0, cover), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.214;
	ALPHA_ANTIALIASING_EDGE = 0.139;
	ALPHA_TEXTURE_COORDINATE = vec2(edge, UV.y * 249.0);
	float open_ = clamp(COLOR.a, 0.14, 1.0);
	ALBEDO = COLOR.rgb * COLOR.rgb * (1.0 + 0.45 * streak);
	// As in hair.gdshaderinc: it says where the hair bulges, whichever side of a strip is seen.
	flat_n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	strand = normalize(TANGENT);
	// By the strip and not by the streaks on it: those wind round it, and a sheen would show them as beads.
	NORMAL = mirrors(flat_n, strand, VIEW, 0.30 * unlike);
	part = vec4(0.0, 1.0, 0.0, 0.0);
	misc = vec4(open_ * calm, streak + unlike, 0.0, 0.0);
	wrap = vec3(0.0);
	LIGHT_VERTEX = VERTEX + NORMAL * 0.012;
	// In the shade dark hair is seen by the sky in it and by little else.
	SPECULAR = mix(0.10, 0.66, open_) * mix(1.0, calm, 0.75) * (1.0 + 0.7 * unlike);
	ROUGHNESS = 0.5;
	IRRADIANCE = room;
	AO = roof * mix(0.45, 1.4, open_);
	AO_LIGHT_AFFECT = 0.3;
	EMISSION = 3.0 * lens_light(ALBEDO, open_, NORMAL, VIEW);
}
