shader_type canvas_item;
render_mode unshaded;

// The blue channel in the sewing pattern marks dyeable silk.
// Warm piping, highlights and embroidery keep their own colours.
uniform vec4 dye : source_color;
uniform int motif = 0;

float stamp(vec2 p) {
	float d = length(p) - 0.132;
	if (motif == 1) {
		float angle = atan(p.x, -p.y);
		d = length(p) - (0.18 + 0.07 * cos(5.0 * angle));
	} else if (motif == 2) {
		p.x = abs(p.x);
		p.y -= 0.015;
		d = min(length(p - vec2(0.089, -0.07)) - 0.115,
			max(-p.y - 0.026, p.x + 0.86 * p.y - 0.17));
	}
	float aa = max(fwidth(p.y) * 0.58, 0.012);
	return 1.0 - smoothstep(-aa, aa, d);
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float silk = max(0.0, art.b - max(art.r, art.g));
	art.rgb += silk * (dye.rgb - vec3(0.0, 0.0, 1.0));
	vec2 grid = UV / (TEXTURE_PIXEL_SIZE * 59.0);
	grid.x += 0.5 * mod(floor(grid.y), 2.0);
	vec3 thread = motif == 1 ? vec3(1.0, 0.88, 0.48) : vec3(1.0, 0.98, 0.95);
	art.rgb = mix(art.rgb, thread, stamp(fract(grid) - 0.5) * silk * 0.96);
	COLOR = art;
}
