shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec2 source;
uniform float power : hint_range(0, 1);

void fragment() {
	vec2 p = (UV - source) * vec2(1.0, 2.17);
	float radius = length(p);
	float angle = atan(p.y, p.x + 0.00001);
	// Slowly turning fans of light from the mouth of the envelope.
	float fan = 0.5 + 0.5 * sin(angle * 13.0 + 2.2 * power + sin(angle * 7.0));
	float fine = 0.5 + 0.5 * sin(angle * 39.0 - 3.5 * power + 2.0 * sin(angle * 9.0));
	float rays = pow(fan, 4.0) * 0.70 + pow(fine, 10.0) * 0.44;
	float reach = 0.09 + 1.34 * power;
	float light = power * (1.0 - smoothstep(0.0, reach, radius));
	float core = length(p * vec2(0.74, 1.5));
	float flare = (1.0 - smoothstep(0.0, 0.04 + power * 0.37, core)) * power;
	vec3 glow = vec3(1.0, 0.79, 0.44) * light * (0.56 + 1.65 * rays);
	glow += vec3(1.0, 0.94, 0.77) * flare * 2.4;
	COLOR = vec4(glow, 1.0);
}
