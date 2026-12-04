shader_type spatial;
#include "res://assets/city/afterdark/circuit_light.gdshaderinc"
render_mode specular_schlick_ggx;
uniform sampler2D surface_pack : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_asphalt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_repairs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 base_tint : source_color = vec4(1.0);
uniform sampler2D dusk_road_field : filter_linear_mipmap, repeat_disable;
uniform float dusk_mix : hint_range(0.0,1.0) = 0.0;
varying vec3 world_pos;
varying vec3 model_normal;

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    model_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
    vec2 uv = world_pos.xz;
    vec4 broad = texture(surface_pack, uv * 0.038);
    // Sparse older repairs: sample one of the two scans, not both.
    float fault = broad.r*.65+broad.g*.35;
    bool patched = fault > .72 && uv.y>28.0;
    vec4 grit;
    if (patched) { grit = texture(scan_repairs, uv / 4.0); }
    else { grit = texture(scan_asphalt, uv / 2.8); }
    float var_sat = mix(0.76, 1.23, broad.g);
    float patch = smoothstep(0.46, 0.83, broad.r * 0.65 + broad.g * 0.35);
    float fiber = mix(.91, grit.r / .56, .70);
    float side = smoothstep(0.23, 0.95, abs(model_normal.y));
    // Subtle rubber falloff at Press Row. Avoid raised, razor-edged decal strips.
    float chase_lane = 1.0 - smoothstep(0.18, 0.95, abs(abs(uv.x) - 4.4));
    float starts = smoothstep(24.0, 50.0, uv.y) * (1.0 - smoothstep(140.0, 162.0, uv.y));
    float wear = mix(1.0, 0.89, chase_lane * starts * mix(0.35, 1.0, broad.r));
    ALBEDO = COLOR.rgb * base_tint.rgb * var_sat * fiber * mix(0.72, 1.0, side) * wear * (patched ? .94 : 1.0);
    // Scan's packed GL tangent-plane relief, not added mesh or altered collision.
    vec2 relief = (grit.gb * 2.0 - 1.0) * (.48 * side);
    vec3 road_normal = normalize(model_normal+vec3(relief.x,0.0,-relief.y));
    NORMAL = normalize(mat3(VIEW_MATRIX) * road_normal);
    METALLIC = 0.0;
    ROUGHNESS = mix(clamp(grit.a,.67,.99),.72,patch*.40);
    if (dusk_mix > 0.5) {
        vec2 baked_uv = vec2((uv.x + 50.0) / 100.0, (uv.y - 12.0) / 406.0);
        vec4 field = texture(dusk_road_field,baked_uv);
        float inside = step(0.0,baked_uv.x)*step(baked_uv.x,1.0)*step(0.0,baked_uv.y)*step(baked_uv.y,1.0);
        field *= inside * side;
        float patch_edge = smoothstep(.40,.73,broad.g);
        float repaired = mix(.91,1.045,patch_edge);
        ALBEDO *= repaired * (1.0 - field.b * .54);
        ROUGHNESS = mix(ROUGHNESS,.49,field.a);
        vec3 lamp = field.r*vec3(.72,.30,.095) + field.g*vec3(.062,.32,.43);
        vec4 circuit = night_district_field(uv) * side;
        float wet = circuit.a * (.56 + broad.g*.44);
        vec2 reflected = vec2(circuit.r,circuit.b);
        float streak = mix(.69,1.0,smoothstep(.23,.83,grit.r));
        ROUGHNESS = mix(ROUGHNESS,.32,wet*.85);
        EMISSION = lamp * (.20 + .075*patch_edge + field.a*.055) +
            circuit.rgb * (.17 + wet*.38) * (streak+.025*reflected.x);
    }
}
