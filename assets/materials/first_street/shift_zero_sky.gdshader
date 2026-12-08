shader_type sky;

uniform vec4 zenith : source_color = vec4(0.25, 0.40, 0.49, 1.0);
uniform vec4 horizon : source_color = vec4(0.64, 0.68, 0.63, 1.0);
uniform vec4 cloud_body : source_color = vec4(0.44, 0.50, 0.53, 1.0);
uniform vec4 cloud_edge : source_color = vec4(0.85, 0.71, 0.56, 1.0);
uniform float cloud_fill : hint_range(0.0, 1.0) = 0.64;
uniform float sun_haze : hint_range(0.0, 2.0) = 0.53;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 grid = floor(p);
    vec2 t = fract(p);
    t = t * t * (3.0 - 2.0 * t);
    return mix(mix(hash(grid), hash(grid + vec2(1, 0)), t.x),
        mix(hash(grid + vec2(0, 1)), hash(grid + vec2(1, 1)), t.x), t.y);
}

void sky() {
    float height = max(EYEDIR.y, 0.0);
    vec2 band = EYEDIR.xz / (0.34 + height) * vec2(5.1, 2.7) + vec2(12.3, 26.1);
    float strata = noise(band) * 0.55 + noise(band * 2.13) * 0.31 + noise(band * 4.09) * 0.14;
    float disk = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
    float direction_haze = pow(disk, 7.0) * sun_haze;
    vec3 clear = mix(horizon.rgb, zenith.rgb, pow(height, 0.38));
    vec3 layer = mix(cloud_edge.rgb, cloud_body.rgb, smoothstep(0.37, 0.83, strata));
    layer += direction_haze * cloud_edge.rgb * 0.38;
    float opacity = smoothstep(cloud_fill - 0.20, cloud_fill + 0.07, strata) * smoothstep(0.006, 0.16, height);
    COLOR = mix(clear + cloud_edge.rgb * direction_haze * 0.29, layer, opacity);
    COLOR += cloud_edge.rgb * sun_haze * 2.9 * smoothstep(0.99916, 0.99962, disk);
}
