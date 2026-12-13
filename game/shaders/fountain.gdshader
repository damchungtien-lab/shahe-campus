shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float tick=0.;
uniform float darkness=0.;
uniform float power=.0;
uniform int drops=85;
varying vec4 tint;
varying float sparkle;
vec3 rand(float p){
    vec3 s=fract(p*vec3(.1031,.1030,.0973));
    s+=dot(s,s.yzx+33.33);
    return fract((s.xxy+s.yzz)*s.zyx);
}
void vertex(){
    float id=float(INSTANCE_ID);
    int jet=INSTANCE_ID/drops;
    float i=float(jet%5)-2.;
    float j=floor(float(jet)/5.);
    vec3 src=vec3(i*2.,.15,j*2.+8.);
    vec3 r=rand(id+17.131);
    float beat=tick*1.28+j*.67+abs(i)*.68;
    float rhythm=.67+.33*sin(tick*.637+i+j*.44);
    float max_h=power*(.72+3.28*(1.-abs(i)*.28)+1.24*cos(beat))*rhythm;
    float phase=fract(tick*(.56+.46*r.x)+float(INSTANCE_ID%drops)/float(drops));
    float t=phase*2.-1.;
    float h=max_h*(1.-t*t);
    float angle=r.z*6.283;
    vec3 p=src+vec3(cos(angle),.0,sin(angle))*(.067+.89*phase*phase)*r.y;
    p.y+=h;
    p.x+=phase*phase*.41+sin(beat)*.18*phase;
    vec3 side=INV_VIEW_MATRIX[0].xyz;
    vec3 up=INV_VIEW_MATRIX[1].xyz;
    vec3 wp=p+(UV.x-.5)*side*(.095+r.z*.067)+(.5-UV.y)*up*(.16+abs(t)*.46);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(wp,1.);
    vec3 color=mix(vec3(.048,.62,1.0),vec3(.61,.16,.83),.5+.5*sin(.59*tick+j*.49));
    tint=vec4(mix(vec3(.34,.45,.51),color*1.55,darkness),(.19+.32*r.x)*power*(.71+.29*t));
    sparkle=r.y;
}
void fragment(){
    vec2 uv=UV*2.-1.;
    float b=1.-smoothstep(.0,1.,dot(uv,uv));
    ALBEDO=tint.rgb*(.83+.44*sparkle);
    ALPHA=tint.a*b;
}

