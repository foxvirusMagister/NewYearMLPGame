shader_type canvas_item;
render_mode unshaded;

uniform bool green_screen = false;
uniform bool silhouette = false;

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	if (green_screen) {
		// Backdrop pixels are saturated neon green; softer edges need despilling.
		float excess = pixel.g - max(pixel.r, pixel.b);
		float key = smoothstep(0.20, 0.58, excess) * smoothstep(0.38, 0.63, pixel.g);
		pixel.a *= 1.0 - key;
		pixel.g = mix(pixel.g, min(pixel.g, max(pixel.r, pixel.b)), key);
	}
	if (silhouette) {
		pixel.rgb = vec3(0.045, 0.032, 0.055);
	}
	COLOR = pixel;
}
