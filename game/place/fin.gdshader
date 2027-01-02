shader_type spatial;
render_mode diffuse_lambert, shadows_disabled;
// A tube of light on the fin of a tower (landmarks.gd). From across the lake it is thinner than a point of the picture and has to be strong to be seen at all. With that strength it was a
// white bar with a wide glow from the plaza, where one should see what it is: a milky cover in lengths with a joint between them, light in its middle and darker at its edges.
uniform vec3 tone : source_color = vec3(0.9, 0.9, 1.0);
uniform vec3 unlit : source_color = vec3(0.8);
// How strong it is from afar, 0 while it is off.
uniform float strength = 0.0;
const float NEAR = 1.9;       // and from the plaza
const float LONG = 2.4;       // metres of one length
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float away = distance(at, CAMERA_POSITION_WORLD);
	float close = smoothstep(150.0, 35.0, away);
	float middle = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float piece = at.y / LONG, step_ = max(fwidth(piece), 1e-4);
	// The joint is 2 cm high. Farther off it is smaller than a point and only its share is left.
	float gap = abs(fract(piece) - 0.5) - 0.5 + 0.004;
	float joint = clamp(gap / step_ + 0.5, 0.0, 1.0) * clamp(0.008 / step_, 0.0, 1.0);
	float own = fract(sin(floor(piece) * 12.9898 + floor(at.x + at.z) * 4.1) * 43758.5453);
	float shape = mix(0.35, 1.0, middle * middle) * (1.0 - 0.8 * joint) * (0.93 + 0.1 * own);
	ALBEDO = unlit * (1.0 - 0.5 * joint * close);
	ROUGHNESS = 0.35;
	EMISSION = tone * mix(strength, min(strength, NEAR * strength / 7.0), smoothstep(260.0, 30.0, away)) * mix(1.0, shape, close);
}
