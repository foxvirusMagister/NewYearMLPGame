shader_type canvas_item;
render_mode unshaded;

uniform bool green_screen = false;
uniform bool silhouette = false;
uniform bool thumbnail = false;

vec4 keyed_pixel(vec4 pixel) {
	if (green_screen) {
		// Backdrop pixels are saturated neon green; softer edges need despilling.
		float excess = pixel.g - max(pixel.r, pixel.b);
		float key = smoothstep(0.20, 0.58, excess) * smoothstep(0.38, 0.63, pixel.g);
		pixel.a *= 1.0 - key;
		pixel.g = mix(pixel.g, min(pixel.g, max(pixel.r, pixel.b)), key);
	}
	return pixel;
}

void fragment() {
	vec4 pixel;
	if (thumbnail) {
		// Filter after chroma keying so the bright green backdrop cannot bleed into a tiny portrait.
		vec2 dx = dFdx(UV);
		vec2 dy = dFdy(UV);
		pixel = vec4(0.0);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 offset = (dx * float(x) + dy * float(y)) / 3.0;
				vec4 tap = keyed_pixel(texture(TEXTURE, UV + offset));
				pixel += vec4(tap.rgb * tap.a, tap.a);
			}
		}
		pixel.rgb /= max(pixel.a, 0.0001);
		pixel.a /= 9.0;
	} else {
		pixel = keyed_pixel(texture(TEXTURE, UV));
	}
	if (silhouette) {
		pixel.rgb = vec3(0.045, 0.032, 0.055);
	}
	COLOR = pixel;
}
