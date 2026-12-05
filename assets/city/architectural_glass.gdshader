shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://assets/city/afterdark/circuit_light.gdshaderinc"
uniform float dusk_mix : hint_range(0.0,1.0) = 0.0;
varying vec3 pos_ws;
varying vec3 normal_ws;
void vertex() {
    pos_ws=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    normal_ws=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    vec3 wn=normalize(normal_ws);
    vec3 eye=normalize(INV_VIEW_MATRIX[3].xyz-pos_ws);
    float rim=pow(1.0-abs(dot(eye,wn)),2.0);
    float along=abs(wn.x)>abs(wn.z) ? pos_ws.z : pos_ws.x;
    float line=1.0-smoothstep(.022,.095,abs(fract(along*.279)-.5));
    float floor_tone=.84+.16*fract(pos_ws.y*.37);
    vec3 glass=COLOR.rgb*floor_tone*(1.0-.37*line);
    vec3 env=mix(vec3(.065,.105,.17),vec3(.25,.37,.49),1.0-dusk_mix);
    ALBEDO=glass+env*rim*.32;
    ROUGHNESS=.35+.12*line;
    METALLIC=.16;
    EMISSION=glass*mix(.14,.29,dusk_mix)+env*(.048+rim*.17);
    if (dusk_mix>.5) {
        EMISSION+=night_district_field(pos_ws.xz).rgb*.09*(1.0-smoothstep(4.,21.,pos_ws.y));
    }
}
