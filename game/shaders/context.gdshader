shader_type spatial;
render_mode cull_back,diffuse_lambert,specular_disabled;
uniform float darkness = 0.0;
varying vec3 pos;
varying vec3 n;
float hash(vec2 p){
    vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
void vertex(){
    pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    n = NORMAL;
}
void fragment(){
    vec3 c=pow(COLOR.rgb,vec3(2.2));
    int mat=int(round(UV2.x));
    if((mat==-9 || mat==-10) && abs(n.y)<.5){
        bool office=mat==-10;
        vec2 uv=UV/vec2(office?1.9:3.1,office?4.18:3.25);
        vec2 f=fract(uv);
        vec2 fw=min(vec2(.42),fwidth(uv)*.56);
        vec2 o=abs(f-.5);
        vec2 s=vec2(office?.44:.31,office?.32:.29);
        vec2 bord=1.-smoothstep(s-fw,s+fw,o);
        float frame=bord.x*bord.y;
        float h=hash(floor(uv));
        float v=hash(floor(uv*vec2(.35,.82)+.85));
        vec3 glint=mix(vec3(.042,.061,.079),vec3(.14,.19,.246),v);
        c*=.83+.13*v;
        c=mix(c,glint*(.62+.48*h),frame*.94);
        EMISSION=vec3(.99,.69,.45)*frame*darkness*step(.67,v*.47+.53*h)*(.49+.44*h);
        c*=.79+.21*smoothstep(0.,8.,pos.y);
    }
    if(mat==-12){
        NORMAL=FRONT_FACING?NORMAL:-NORMAL;
        c*=.58+.28*abs(n.y);
        c+=vec3(.025,.034,.056);
    }
    ALBEDO=c;
    ROUGHNESS=.92;
}
