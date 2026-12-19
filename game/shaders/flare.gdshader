shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled;
instance uniform float age=0.;
instance uniform float seed=0.;
instance uniform float cold=0.;
float hash(vec2 p){
    vec3 u=fract(p.xyx*vec3(.1031,.103,.0973));
    u+=dot(u,u.yzx+33.33);
    return fract((u.x+u.y)*u.z);
}
float noise(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
    float x=UV.x;
    float y=abs(2.*UV.y-1.);
    vec2 flow=vec2(x*5.-age*4.+seed,UV.y*9.);
    float eddy=noise(flow)*.72+noise(flow*2.33)*.28;
    float width=(.55+.45*sin(x*3.14))*(1.-.53*age);
    float d=length(vec2(x*(.84+age*.65),y/width))+.34*(.55-eddy);
    float body=1.-smoothstep(.21,.98,d);
    float core=1.-smoothstep(.04,.46,d);
    vec3 tint=mix(vec3(1.,.26,.034),vec3(.025,.56,1.),cold);
    ALBEDO=tint*(.6+2.4*body)+vec3(2.6,2.4,1.9)*core;
    ALPHA=body*(1.-smoothstep(.05,1.,age))*smoothstep(.0,.075,x);
}
