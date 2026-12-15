shader_type canvas_item;
render_mode unshaded;

uniform sampler2D clouds : repeat_enable, filter_linear;
uniform float travel = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.47)) * vec2(1.0, 2.17);
	vec2 wind = vec2(0.0, travel * 0.018);
	float mist = texture(clouds, p * 0.64 - wind).r;
	float dust = texture(clouds, p * 1.65 - wind * 1.6).r;
	float drift = mist * 0.18 + dust * 0.08 - 0.13;
	// A cooler horizon above the letter and warm, drifting banks of stardust below.
	vec3 pink = vec3(0.96, 0.37, 0.66);
	vec3 dusk = vec3(0.51, 0.22, 0.68);
	vec3 sky = mix(pink, dusk, smoothstep(0.23, 1.15, -p.y + drift + p.x * 0.30));
	sky = mix(sky, vec3(0.86, 0.29, 0.64), smoothstep(0.15, 1.16, p.y - drift));
	float band = abs(p.y + p.x * 0.63 + drift);
	sky += vec3(0.10, 0.14, 0.085) * (1.0 - smoothstep(0.05, 0.52, band));
	sky += vec3(0.09, 0.17, 0.10) * (mist + 0.4 * dust - 0.56);
	sky = mix(sky, vec3(1.0, 0.79, 0.77), 0.92 * exp(-4.2 * dot(p, p)));
	sky = mix(sky, vec3(1.0, 0.63, 0.73), smoothstep(0.60, 1.25, p.y + drift * 2.0));
	COLOR = vec4(sky, 1.0);
}
