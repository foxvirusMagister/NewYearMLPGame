shader_type canvas_item;

uniform sampler2D part_mask : filter_nearest, repeat_disable;
uniform vec3 base_color;
uniform vec3 paint_color;
uniform vec2 paint_range;
uniform float coverage : hint_range(0.0, 1.0) = 1.0;
uniform bool original_color = true;
uniform bool preserve_spots = false;
uniform int part = -1;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	vec3 mask = texture(part_mask, UV).rgb;
	int layer = mask.g > 0.5 ? 2 : (mask.r > 0.5 ? 1 : 0);
	if (part >= 0 && part != layer) {
		pixel.a = 0.0;
	}
	if (mask.b > 0.5 && layer == 1) {
		float saturation = max(max(pixel.r, pixel.g), pixel.b) - min(min(pixel.r, pixel.g), pixel.b);
		float chroma = smoothstep(0.08, 0.32, saturation);
		vec3 weights = vec3(0.299, 0.587, 0.114);
		float luma = dot(pixel.rgb, weights);
		float base_luma = max(dot(base_color, weights), 0.15);
		vec3 painted = clamp(paint_color * (luma / base_luma), vec3(0.0), vec3(1.0));
		painted = mix(painted, vec3(luma), smoothstep(0.72, 0.98, luma) * 0.38);
		if (original_color) {
			painted = pixel.rgb;
		}
		if (preserve_spots) {
			// The mushroom's cream inlays are timber, while its red cap is painted.
			chroma *= smoothstep(0.10, 0.24, pixel.r - pixel.g) * (1.0 - smoothstep(0.74, 0.9, luma));
		}
		vec3 bare = mix(vec3(luma) * vec3(1.17, 1.04, 0.83), pixel.rgb, 0.08);
		float position = (UV.x - paint_range.x) / max(paint_range.y - paint_range.x, 0.001);
		float amount = coverage >= 0.999 ? 1.0 : (coverage <= 0.001 ? 0.0 : 1.0 - smoothstep(coverage - 0.07, coverage + 0.04, position));
		pixel.rgb = mix(pixel.rgb, mix(bare, painted, amount), chroma);
	}
	COLOR = pixel * tint;
}
