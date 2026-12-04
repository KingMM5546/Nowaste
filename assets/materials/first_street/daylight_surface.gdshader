shader_type spatial;

uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform vec3 finish : source_color = vec3(0.36, 0.47, 0.48);
uniform vec3 seam_color : source_color = vec3(0.15, 0.24, 0.26);
uniform int surface = 0; // 0: cladding, 1: footpath, 2: asphalt, 3: glazing, 4: shutter, 5: timber, 6: foliage
varying vec3 world_position;
varying vec3 world_normal;
varying vec3 mesh_position;

void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = MODEL_NORMAL_MATRIX * NORMAL;
    mesh_position = VERTEX;
}

// Smooth the stripe as it becomes narrower than a pixel at an oblique angle.
float groove(float coordinate, float period, float width) {
    float footprint = fwidth(coordinate);
    float distance_to_joint = abs(fract(coordinate / period + 0.5) - 0.5) * period;
    return (1.0 - smoothstep(width, width + max(footprint, 0.001), distance_to_joint))
        * (1.0 - smoothstep(width, width * 4.0, footprint));
}

void fragment() {
    vec2 p = world_position.xz;
    if (abs(world_normal.y) < 0.5) {
        p = vec2(abs(world_normal.x) > 0.5 ? world_position.z : world_position.x, world_position.y);
    }
    float mottling = texture(wear, p * 0.097).r;
    float speckle = texture(wear, p * 1.33 + vec2(0.19, 0.73)).r;
    float variation = (mottling - 0.5) * 0.19 + (speckle - 0.5) * 0.11;
    vec3 color = finish * (1.0 + variation);
    float contact = 0.0;
    ROUGHNESS = 0.84;

    if (surface == 0) {
        float sheet_joint = groove(p.x - 0.30, 2.42, 0.019);
        float rail_joint = groove(p.y - 0.56, 3.15, 0.021);
        float plinth = 1.0 - smoothstep(0.65, 0.82, p.y);
        float rain = texture(wear, p * vec2(0.72, 0.044)).r;
        float seams = max(sheet_joint, rail_joint);
        color = mix(color, seam_color, 0.27 * plinth + 0.43 * seams);
        color *= 1.0 - 0.15 * smoothstep(0.48, 0.75, rain) - 0.16 * exp(-1.27 * max(p.y, 0.0));
        ROUGHNESS = 0.67 + mottling * 0.19;
        contact = seams * 0.24 + plinth * 0.12;
    } else if (surface == 1 && world_normal.y > 0.5) {
        float slab = groove(p.y - 0.38, 1.68, 0.015);
        float score = groove(abs(p.x) - 4.79, 2.15, 0.010);
        float edge_wear = smoothstep(7.5, 9.1, abs(p.x));
        float joints = max(slab, score);
        color = mix(color, seam_color, max(0.41 * joints, 0.22 * edge_wear * mottling));
        color *= 0.91 + 0.10 * texture(wear, vec2(floor((p.y - 0.38) / 1.68) * 0.109, 0.24)).r;
        contact = joints * 0.26;
    } else if (surface == 2) {
        float wheel_wear = exp(-10.0 * abs(abs(p.x) - 2.19));
        float edge_wear = smoothstep(3.52, 4.49, abs(p.x));
        float patch = smoothstep(0.44, 0.65, texture(wear, p * vec2(0.22, 0.071)).r);
        color = mix(color, seam_color, 0.12 * wheel_wear + 0.20 * edge_wear + 0.17 * patch);
        color *= 0.91 + 0.19 * speckle;
        ROUGHNESS = 0.93;
    } else if (surface == 3) {
        vec2 pane = mesh_position.zy;
        float frame = max(groove(pane.x, 0.675, 0.024), groove(pane.y + 0.21, 0.99, 0.034));
        float edge = max(smoothstep(0.95, 1.02, abs(pane.x)), smoothstep(0.79, 0.86, abs(pane.y)));
        float reflected_sky = smoothstep(-0.68, 0.58, pane.y + pane.x * 0.17);
        color = mix(finish * 0.52, finish * 1.45, reflected_sky) * (0.90 + 0.14 * mottling);
        color = mix(color, seam_color, max(frame, edge));
        ROUGHNESS = mix(0.29, 0.71, max(frame, edge));
    } else if (surface == 4) {
        float slat = groove(p.y, 0.18, 0.017);
        color = mix(color, seam_color, slat * 0.49);
        color *= 1.0 - 0.21 * exp(-2.1 * max(p.y, 0.0));
        ROUGHNESS = 0.69;
    } else if (surface == 5) {
        vec2 board = vec2(world_position.z, abs(world_normal.y) > 0.5 ? mesh_position.x : mesh_position.y);
        float gap = groove(board.y + 0.067, 0.19, 0.009);
        float grain = texture(wear, board * vec2(0.36, 5.0)).r;
        color = mix(finish * (0.71 + 0.49 * grain), seam_color, gap * 0.74);
        ROUGHNESS = 0.72;
    } else if (surface == 6) {
        vec2 canopy = world_position.xz + world_position.y * vec2(0.31, 0.79);
        float clusters = texture(wear, canopy * 0.74).r;
        float flecks = texture(wear, canopy * 2.47).r;
        color = mix(seam_color, finish * 1.25, smoothstep(0.21, 0.76, clusters));
        color *= 0.83 + 0.34 * flecks;
        contact = max(0.0, 0.67 - clusters) * 0.59;
        ROUGHNESS = 0.88;
    }

    ALBEDO = color;
    AO = 1.0 - contact;
    AO_LIGHT_AFFECT = 0.24;
}
