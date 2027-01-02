shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// The hair of a performer of the private studio, as the studio combed it: tools/people/studio/strands.py has bent every hair where it lies, and here each is
// a strip that turns to the eye. The short hair of the public cast is made the same way (tools/people/fibres.py) and drawn by the same program. How several hairs are painted on one strip follows the studio's hair25/population.gdshader, same owner; the light is ours.
// Near by every strip is painted as the hairs it stands for: each has a tone, a gloss, a beginning and an end of its own, and toward the edges of the strip, its tip and the outline of the
// head there are gaps between them. Where the window gathers its pictures (MetalFX), gaps and edges are left out of some of them by turns, which makes them soft.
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
uniform vec3 mean = vec3(0.0);	// the middle colour of this head of hair, as on the vertices. Single hairs differ from it and not whole strips. Nought: nobody said
global uniform float novino_turn;
const float FINE = 0.42;	// millimetres from one painted hair to the next
varying vec4 room;
varying float roof;
varying float cover;
varying float thin;
varying float calm;	// how much of the sun short hair throws back. It lies every way, so somewhere each lock shines, and young hair would look grey. Farther off the gaps between hairs count, which nothing here draws
varying flat float lanes;	// how many hairs are painted side by side
varying flat float chance;
varying float sway;	// where the painted hairs wind to, in hairs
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
	chance = floor(UV2.y * 4096.0);
	unlike = (UV2.y - 0.5) * (dyed > 0.5 ? 0.5 : 1.0);
	sway = 0.55 * sin(UV.y * 11.0 + chance) + 0.3 * sin(UV.y * 31.0 + chance * 1.7);
	lanes = clamp(round(wide * 1000.0 / FINE), 1.0, 12.0);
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
	if (PROJECTION_MATRIX[3][3] < 0.5) {
		// At the outline of the head broad strips would stand over each other as steps.
		float ahead = dot(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz), normalize(eye));
		wide *= mix(mix(0.3, 1.0, smoothstep(0.0, 0.4, abs(ahead))), 1.0, many);
		// What grows on the far side of the skull is behind it, a third of all hair. Lengths that hang can be seen beside the neck, and a bun has nothing behind it.
		// Of those that lie deepest from near three in ten are enough to keep the skin from showing.
		if (many < 0.5 && COLOR.a < 0.3 && UV.y < 0.6 && fract(UV2.y * 53.1) < 0.7) wide = 0.0;
		if (ahead < -0.55 && UV.y < (loose > 0.0 ? 0.25 : 0.5)) wide = 0.0;
	}
	// One edge lies deeper than the other, by chance more or less. Strips that go through each other then do so on a long slant, where flat ones would change places at once, in a square step.
	vec3 flat_ = across / max(length(across), 0.0002) + normalize(eye) * (fract(UV2.y * 91.7) - 0.5) * 2.4 * (1.0 - many);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(flat_ * 0.5 * UV.x * wide, 0.0)).xyz;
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
	float px = clamp(fwidth(edge), 0.01, 6.0);
	// How well single ones can be told apart: a pixel is this much of one.
	float pixel = px * 0.5 * lanes;
	float near = lanes > 1.5 ? 1.0 - smoothstep(0.55, 1.5, pixel) : 0.0;
	// From farther off a few soft streaks are all that can be seen of them.
	float streak = px < 2.1 && near < 1.0 ? (1.0 - near) * (1.0 - smoothstep(0.58, 2.1, px)) * (1.0 - 0.95 * thin) * 0.30 * sin(5.6 * edge + UV2.y * 731.0 + UV.y * 1.33 + 0.59 * sin(UV.y * 14.0 + UV2.y * 52.0)) : 0.0;
	float a = 1.0 - smoothstep(0.52, 1.17, abs(edge));
	float alpha = clamp((0.86 + 0.079 * streak + 0.053 * UV2.y) * (0.43 + 0.689 * a), 0.0, 1.0);
	vec3 c = COLOR.rgb * COLOR.rgb;
	float own = unlike, gloss = 0.0, shade = 1.0;
	// A light strip stands for some light hairs among the others.
	float odd = 0.5;
	if (near > 0.0) {
		float across = (edge * 0.5 + 0.5) * lanes + sway;
		float one = floor(across);
		vec2 h = fract(vec2(one * 0.7548777 + chance * 0.6180340, one * 0.5698403 + chance * 0.4142136));
		h = fract(h * (h.yx * 17.13 + 23.71));
		float off = abs(across - one - 0.5) * 2.0;
		// None begins and ends where the next one does.
		float ends = mix(1.0, 0.12, min(loose * 2.0, 1.0));	// short hair ends where it likes, a bob has a hem
		float tip = smoothstep(1.0 - (0.30 * h.x + 0.16) * ends, 1.0 - 0.30 * h.x * h.x * ends, UV.y), root = 1.0 - smoothstep(0.0, 0.015 + 0.06 * h.y, UV.y);
		float gap = clamp(max(smoothstep(0.25, 1.0, abs(edge)), max(tip, root)) + 0.5 * smoothstep(0.45, 0.1, abs(dot(normalize(NORMAL), VIEW))), 0.0, 1.0);
		float thick = (1.0 - tip) * (1.0 - root) * mix(1.0, 0.45 + 0.5 * h.y, gap);
		float line = 1.0 - smoothstep(thick - 0.5 * pixel - 0.15, thick + 0.5 * pixel + 0.15, off + 0.15);
		alpha = mix(alpha, mix(1.0, line, gap), near);
		if (alpha < 0.05) discard;
		odd = mix(0.5, h.y > 0.7 ? 1.4 : 0.15, near);
		gloss = (h.x - 0.5) * 2.0;
		shade = mix(1.0, (0.72 + 0.56 * h.x) * (1.08 - 0.30 * off * off), near);
		own = mix(unlike, unlike * 0.3 + gloss * 0.45, near);
	}
	if (mean.r > 0.0) c = mean * mean * pow(c / (mean * mean), vec3(odd));
	c *= shade;
	ALPHA = clamp(alpha * mix(0.35, 1.0, cover), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = novino_turn > 0.0 ? 0.16 + 0.48 * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))) + novino_turn) : 0.214;
	ALPHA_ANTIALIASING_EDGE = 0.139;
	ALPHA_TEXTURE_COORDINATE = vec2(edge, UV.y * 249.0);
	float open_ = clamp(COLOR.a, 0.14, 1.0);
	ALBEDO = c * (1.0 + 0.45 * streak);
	// As in hair.gdshaderinc: it says where the hair bulges, whichever side of a strip is seen.
	flat_n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	strand = normalize(TANGENT);
	// By the strip and not by the streaks on it: those wind round it, and a sheen would show them as beads.
	NORMAL = mirrors(flat_n, strand, VIEW, 0.30 * own);
	part = vec4(0.0, 1.0, 0.0, 0.0);
	misc = vec4(open_ * calm, streak + own, 0.0, 0.0);
	wrap = vec3(0.0);
	LIGHT_VERTEX = VERTEX + NORMAL * 0.012;
	// In the shade dark hair is seen by the sky in it and by little else.
	SPECULAR = mix(0.10, 0.66, open_) * mix(1.0, calm, 0.75) * (1.0 + 0.7 * own);
	ROUGHNESS = 0.5;
	IRRADIANCE = room;
	AO = roof * mix(0.45, 1.4, open_);
	AO_LIGHT_AFFECT = 0.3;
	EMISSION = 3.0 * lens_light(ALBEDO, open_, NORMAL, VIEW);
}
