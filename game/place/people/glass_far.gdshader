shader_type spatial;
// The glass in the hand of somebody who drinks some way off: chatter.gd. COLOR: what is in it, and in A how much of it is left.
// The nearer ones are made of glass, with ice in them (meal.gd). From fifteen metres on a pale wall above a dark drink is all that one sees of that.
varying float high;

void vertex() {
	high = VERTEX.y / .11 + .5;
}

void fragment() {
	float drink = 1. - smoothstep(-.06, .06, high - mix(.08, .78, COLOR.a));
	ALBEDO = mix(vec3(.30, .34, .34), COLOR.rgb, drink);
	ROUGHNESS = .12;
	SPECULAR = .6;
}
