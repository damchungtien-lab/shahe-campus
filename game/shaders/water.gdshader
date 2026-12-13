shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float wetness=0.;
uniform float rainfall=0.;
uniform float darkness=0.;
uniform bool use_reflection=false;
uniform sampler2D reflection_tex:source_color,filter_linear,repeat_disable;
varying vec3 p;
float rand(vec2 xy){
    return fract(sin(dot(xy,vec2(37.37,913.113)))*12841.531);
}
float wave(vec2 q,float t){
    return .54*sin(q.x*.79+q.y*.36+1.41*t)
    + .22*sin(q.y*2.4+q.x*1.91+t*1.74)
    + .16*sin(q.y*6.26-q.x*4.16+t*2.68)
    + .08*sin(q.x*12.+sin(q.y*7.3)-t*2.8);
}
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec2 q=p.xz;float t=TIME;
    vec2 s=vec2(wave(q,t),wave(q.yx*1.64,t*.82));
    if(rainfall>.08){
        vec2 coord=q*2.3;
        vec2 off=fract(coord)-.5;
        float timer=fract(t*1.46+rand(floor(coord)));
        float pulse=length(off)-.43*timer;
        s+=off*sin(94.*pulse)*exp(-21.*abs(pulse))*(1.-timer)*3.*rainfall;
    }
    float strength=(q.y>70.?1.3:.70)*(1.+1.2*wetness);
    vec2 distort=strength*vec2(.0035,.0065)*s;
    vec3 n=normalize(vec3(s.x*.032*strength,1.,s.y*.025*strength));
    NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
    float ndv=clamp(dot(NORMAL,VIEW),0.,1.);
    float fre=.14+.78*pow(1.-ndv,2.8);
    vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+distort;
    vec3 reflected=texture(reflection_tex,clamp(uv,.002,.998)).rgb;
    float power=use_reflection?1.-smoothstep(64.,83.,CAMERA_POSITION_WORLD.y):0.;
    power*=1.-smoothstep(105.,155.,max(0.,abs(CAMERA_POSITION_WORLD.x)-26.)+max(0.,abs(CAMERA_POSITION_WORLD.z-18.)-106.));
    vec3 deep=mix(vec3(.018,.057,.052),vec3(.017,.038,.055),darkness);
    ALBEDO=deep*(1.-fre)*mix(1.,.76,power);
    EMISSION=reflected*vec3(.81,.89,.91)*fre*power*(1.+darkness*.41);
    METALLIC=.42*(1.-power);
    ROUGHNESS=.09;
    SPECULAR=mix(.79,.14,power);
}

