shader_type canvas_item;
render_mode unshaded;

uniform int stars : hint_range(0, 4) = 0;

// Equal 411 × 749 crops preserve the artwork's aspect ratio despite uneven gutters.
const float CENTERS[5] = {227.0, 640.5, 1050.0, 1463.0, 1876.5};

void fragment() {
	float x = CENTERS[stars] + (UV.x - 0.5) * 411.0;
	COLOR = texture(TEXTURE, vec2(x * TEXTURE_PIXEL_SIZE.x, UV.y), -0.6);
}
