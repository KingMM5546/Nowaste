shader_type spatial;

uniform bool tactile = false;
uniform vec3 top : source_color = vec3(0.241, 0.303, 0.3);
uniform vec3 inset : source_color = vec3(0.122, 0.173, 0.18);
varying vec3 local_position;

void vertex() {
    local_position = VERTEX;
}

void fragment() {
    vec2 p = local_position.xz;
    float pattern;
    if (tactile) {
        vec2 cell = fract(p / vec2(0.093, 0.115) + 0.5) - 0.5;
        float rim = smoothstep(0.18, 0.38, length(cell));
        float marks = rim * (1.0 - smoothstep(0.015, 0.071, fwidth(p.y)));
        pattern = marks * 0.34;
    } else {
        float distance_to_rim = length(p);
        float rim = smoothstep(0.277, 0.282, distance_to_rim);
        float ribs = smoothstep(0.12, 0.21, abs(fract(p.y / 0.070 + 0.5) - 0.5));
        float bars = (1.0 - ribs) * (1.0 - smoothstep(0.207, 0.215, abs(p.x)));
        float annulus = smoothstep(0.253, 0.265, distance_to_rim);
        pattern = annulus * (1.0 - rim) * 0.84 + (1.0 - annulus) * (1.0 - bars) * 0.92;
    }

    ALBEDO = mix(top, inset, pattern);
    METALLIC = 0.0;
    ROUGHNESS = 0.9;
    AO = 1.0 - pattern * 0.29;
}
