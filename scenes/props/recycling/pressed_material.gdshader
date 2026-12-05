shader_type spatial;

varying vec3 pack_position;

float fleck(vec3 cell) {
	return fract(sin(dot(cell, vec3(31.67, 75.13, 113.71))) * 19341.673);
}

void vertex() {
	pack_position = VERTEX;
}

void fragment() {
	vec3 stone = vec3(0.255, 0.294, 0.243);
	vec3 cell = floor(pack_position * vec3(224.0, 385.0, 222.0));
	float speck = fleck(cell);
	float slope = pack_position.y + sin(pack_position.x * 59.0 + pack_position.z * 31.0) * 0.004;
	float bedding = smoothstep(0.34, 0.66, sin(slope * 260.0) * 0.5 + 0.5);
	vec3 mix_color = stone * (0.74 + bedding * 0.23 + speck * 0.22);
	if (speck > 0.92) {
		mix_color = mix(mix_color, vec3(0.42, 0.50, 0.435), 0.73);
	} else if (speck < 0.075) {
		mix_color = mix(mix_color, vec3(0.15, 0.267, 0.27), 0.73);
	}
	ALBEDO = mix_color;
	ROUGHNESS = 0.83;
	METALLIC = 0.14;
}
