shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx, depth_draw_opaque;
uniform sampler2D leaves: source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float winter=0.;
uniform float fall=.73;
uniform float wetness=0.;
uniform float snow=0.;
uniform float gust=1.;
varying vec3 hue;
varying float dist;
varying float tint;
varying vec3 pos;
void vertex(){
    vec3 base=MODEL_MATRIX[3].xyz;
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float height=VERTEX.y;
    float tip=1.-fract(UV.y*4.+.0004);
    float wave=TIME*1.41+base.x*.22+base.z*.091;
    float wind=sin(wave)+.42*sin(p.z*1.67+TIME*1.93)+.28*sin(TIME*4.9+p.x*2.19+p.y*3.4);
    float stretch=.008*height+.014*tip+.01;
    VERTEX.xz+=wind*stretch*vec2(.62,.32)*gust;
    VERTEX.y+=sin(TIME*3.+p.x*.89+p.z*1.2)*stretch*.24;
    hue=COLOR.rgb;
    tint=INSTANCE_CUSTOM.x;
    pos=p;
    dist=distance(p,CAMERA_POSITION_WORLD);
}
void fragment(){
    vec4 raw=texture(leaves,UV);
    // Cedar atlas tiles 8/9 retain needles. Thin broadleaf sprays through winter.
    bool broad=UV2.x<8. || (UV2.x>=10. && UV2.x<12.);
    float loss=broad?winter:0.;
    ALPHA=raw.a*(1.-loss*smoothstep(.015,.195,raw.g));
    ALPHA_SCISSOR_THRESHOLD=mix(.40,.22,smoothstep(45.,280.,dist));
    vec3 col=pow(hue,vec3(2.2));
    float gray=clamp(dot(raw.rgb,vec3(.28,.62,.1)),.01,.96);
    vec3 summer=raw.rgb*vec3(.70,.95,.52);
    float autumn=clamp((tint+.48)*fall,0.,1.);
    autumn*=UV2.x>=8. && UV2.x<10.?.13:1.;
    vec3 pigment=col*pow(gray,.84)*1.58;
    vec3 a=mix(summer,pigment,autumn);
    if(UV2.x>=14.){
        a=mix(raw.rgb*vec3(.69,1.25,.44),raw.rgb,step(raw.g*1.2,raw.r));
    }
    if(UV2.x>=12.)a*=.83;
    float dry=UV2.x>=12.?winter:loss;
    a=mix(a,vec3(1.04,.71,.41)*gray*vec3(.60,.60,.60),dry*.85);
    a*=.77+smoothstep(1.,8.,pos.y)*.28;
    vec3 normal=FRONT_FACING?NORMAL:-NORMAL;
    NORMAL=normal;
    a=mix(a,vec3(.81,.83,.84),snow*smoothstep(.24,.79,(INV_VIEW_MATRIX*vec4(normal,0.)).y));
    ALBEDO=a*(1.-.19*wetness);
    BACKLIGHT=a*.73;
    ROUGHNESS=.79-.28*wetness;
    SPECULAR=.20;
}

