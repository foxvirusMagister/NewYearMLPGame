shader_type canvas_item;
render_mode unshaded;

uniform int stars : hint_range(0, 4) = 0;

void fragment() {
	// All tiers share the same portrait window and printed caption baseline.
	vec2 uv = UV;
	uv.y = uv.y < 0.712 ? uv.y * (0.768 / 0.712) : 0.768 + (uv.y - 0.712) * (0.232 / 0.288);
	uv.x = (float(stars) + clamp(uv.x, 0.0015, 0.9985)) / 5.0;
	vec4 body = texture(TEXTURE, uv);
	vec2 card_size = vec2(195.0, 355.0);
	vec2 edge = abs((UV - 0.5) * card_size) - card_size * 0.5 + 21.0;
	float distance_to_edge = length(max(edge, 0.0)) + min(max(edge.x, edge.y), 0.0) - 21.0;
	vec3 rim = stars == 4 ? vec3(1.0, 0.79, 0.39) : vec3(1.0, 0.98, 0.97);
	body.rgb = mix(body.rgb, rim, smoothstep(-5.0, -4.0, distance_to_edge));
	body.a *= 1.0 - smoothstep(-0.7, 0.4, distance_to_edge);
	COLOR = body;
}
