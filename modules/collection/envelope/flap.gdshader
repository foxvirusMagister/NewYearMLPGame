shader_type canvas_item;
render_mode unshaded;

uniform float angle = 0.0;
varying vec2 projected_uv;
varying float inverse_depth;
varying vec4 tint;

// Hinge at the top crease. The tip comes towards the viewer as the flap turns.
void vertex() {
	tint = COLOR;
	// The textured paper starts five pixels below the top of the transparent canvas.
	float y = VERTEX.y - 5.0;
	inverse_depth = 1.0 / (1.0 - y * sin(angle) / 570.0);
	projected_uv = UV * inverse_depth;
	VERTEX.x += (UV.x - 0.5) * 330.0 * (inverse_depth - 1.0);
	VERTEX.y = 5.0 + y * cos(angle) * inverse_depth;
}

void fragment() {
	vec4 paper = texture(TEXTURE, projected_uv / inverse_depth);
	float tilt = sin(angle);
	paper.rgb *= 1.0 - tilt * 0.12;
	if (angle > PI * 0.5) {
		// The drop shadow belongs on the closed side only.
		paper.a = smoothstep(0.29, 0.86, paper.a);
		paper.rgb = mix(paper.rgb, vec3(1.0, 0.74, 0.55), 0.32);
	}
	COLOR = paper * tint;
}
