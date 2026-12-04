shader_type spatial;
#include "res://assets/city/afterdark/circuit_light.gdshaderinc"
render_mode specular_schlick_ggx;
#include "res://assets/interiors/lighting/shop_bake.gdshaderinc"
uniform sampler2D scan_wall : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_pavers : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_gravel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_pack : filter_linear_mipmap, repeat_enable;
uniform sampler2D dusk_road_field : filter_linear_mipmap, repeat_disable;
uniform float dusk_mix : hint_range(0.0,1.0) = 0.0;
uniform vec4 tint_color : source_color = vec4(1.0);
uniform float wall_period = 5.6;
uniform float wall_strength = .67;
uniform float material_metal : hint_range(0.0,1.0) = 0.0;
uniform bool bare_ground = false;
uniform bool interior = false;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
    vec3 n = normalize(world_normal);
    vec3 a = abs(n);
    bool top = a.y > .7;
    bool xface = a.x > a.z;
    vec2 macro = top ? world_pos.xz : vec2(xface ? world_pos.z : world_pos.x, world_pos.y);
    // Second spatial frequency is low-contrast and breaks recognizable scan repetition.
    float broad = texture(surface_pack, vec2(.019,.012)*macro + vec2(.014,-.011)*macro.yx).g;
    vec4 scan;
    float weight = wall_strength;
    if (bare_ground) {
        scan = texture(scan_gravel, macro / 3.4);
        weight = .59;
    } else if (top && !interior && world_pos.y < .36) {
        scan = texture(scan_pavers, macro / 2.6);
        weight = .59;
    } else {
        vec2 uv = macro / wall_period;
        if (xface && !top) { uv.x = -uv.x; }
        scan = texture(scan_wall,uv);
    }
    float height_wear = interior ? .95 : mix(.73,1.0,smoothstep(.08,3.7,world_pos.y));
    float photometric = mix(1.0, scan.r / .56,weight);
    ALBEDO = COLOR.rgb * tint_color.rgb * photometric * mix(.82,1.12,broad) * height_wear;
    METALLIC = top ? 0.0 : material_metal;
    ROUGHNESS = mix(top ? .85 : .76, clamp(scan.a,.22,.99), .82);
    vec2 nt = (scan.gb*2.0-1.0) * (top ? .37 : .57);
    if (interior) { nt *= .75; }
    vec3 world_bump = top ? vec3(nt.x,0.0,-nt.y) :
        (xface ? vec3(0.0,nt.y,-nt.x) : vec3(nt.x,nt.y,0.0));
    NORMAL = normalize(mat3(VIEW_MATRIX) * normalize(n + world_bump));
    if (interior) {
        EMISSION = ALBEDO*baked_shop(world_pos,normalize(n+world_bump));
        ALBEDO = vec3(0.0);
    }
    if (dusk_mix > .5 && !interior) {
        vec2 p = vec2((world_pos.x + 50.0)/100.0, (world_pos.z - 12.0)/406.0);
        float inside = step(0.0,p.x)*step(p.x,1.0)*step(0.0,p.y)*step(p.y,1.0);
        vec4 field = texture(dusk_road_field,p);
        float bounce = (1.0-smoothstep(1.3,6.8,world_pos.y))*inside;
        vec4 circuit = night_district_field(world_pos.xz);
        vec3 spill = circuit.rgb * (.06 + .20*max(ALBEDO,vec3(.15))) *
            mix(1.0,.09,smoothstep(.4,9.8,world_pos.y));
        EMISSION = (vec3(.21,.08,.025)*field.r + vec3(.021,.11,.15)*field.g)*bounce + spill;
    }
}
