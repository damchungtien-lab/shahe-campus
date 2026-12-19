shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
instance uniform float release_fingers=0.;
instance uniform float curl_index=0.;
instance uniform float status_light=1.;
instance uniform vec4 accent=vec4(1.);
varying vec3 local;
void vertex(){
    local=VERTEX;
    if(COLOR.a>.06 && COLOR.a<.31){
        float angle=release_fingers*(1.12-1.45*COLOR.a)-curl_index*(1.-step(.12,COLOR.a))*.29;
        vec2 pivot=vec2(.028,.02);
        vec2 d=VERTEX.xz-pivot;
        float w=smoothstep(.014,.043,VERTEX.z);
        float a=angle*w;
        mat2 rot=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
        VERTEX.xz=rot*d+pivot;
        NORMAL.xz=rot*NORMAL.xz;
    }
}
float fleck(vec3 p){
    vec3 q=fract(p*.1031);
    q+=dot(q,q.zyx+33.33);
    return fract((q.x+q.y)*q.z);
}
void fragment(){
    vec3 p=local*1000.;
    float footprint=max(length(dFdx(p)),length(dFdy(p)));
    float fine=1.-smoothstep(.27,.87,footprint);
    float medium=1.-smoothstep(.65,2.4,footprint);
    float grain=mix(.5,fleck(floor(p*1.85)),fine);
    float timber=step(.88,COLOR.a);
    vec3 paint=pow(COLOR.rgb,vec3(2.05));
    float metal=UV.x;
    float cloth=step(.71,UV.y)*(1.-timber);
    float stria=sin(p.z*8.+p.x*.19+p.y*.23)*fine;
    float weave=sin(p.x*4.2+p.y*5.2)*cos(p.z*4.2-p.y*5.2)*fine;
    float polish=.5+.5*sin(p.z*.22+sin(.7*p.x)*.45+p.y*.093);
    float scratch=smoothstep(.97,.997,cos(p.y*3.55+.08*p.z+grain*.2))*smoothstep(.85,.985,polish)*fine;
    // Long, curving growth rings follow the grain of the stock and fore-end.
    float ring=p.y*.67+p.x*.32+2.2*sin(.046*p.z+p.y*.12)+sin(.092*p.z+.04*p.x);
    float heart=sin(ring+.43*sin(.62*ring));
    float vein=sin(ring*5.3+heart*1.7)*medium;
    float patina=sin(p.x*.11+p.z*.072)*sin(p.y*.39+sin(p.x*.23));
    float scrape=smoothstep(.944,.989,grain)*smoothstep(.48,.80,patina);
    paint*=1.+.09*metal*stria+.21*cloth*weave+timber*(.218*heart+.12*vein+.113*patina);
    ALBEDO=mix(paint*(.96+.14*grain+.035*patina),vec3(.29,.268,.239),(scrape*.32+scratch*.27)*metal);
    ROUGHNESS=clamp(UV.y+.187*(grain-.5)+.065*patina+.061*stria*metal-.09*polish*metal-.07*vein*timber,.14,.95);
    METALLIC=metal;
    if(COLOR.a>.34 && COLOR.a<.48) EMISSION=paint*(1.2+status_light*1.7);
    if(COLOR.a>.52 && COLOR.a<.70){
        ALBEDO=accent.rgb*mix(.16,.74,status_light);
        EMISSION=accent.rgb*(.37+step(.218,local.y)*.62)*status_light;
    }
    SPECULAR=.45;
    float edge=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
    ALBEDO+=vec3(.062,.053,.044)*edge*(.25+.75*metal);
    // Surface-gradient bump in view space, independent of UV layout.
    float relief=.037*weave*cloth+.016*stria*metal+.034*(grain-.5)+.043*vein*timber;
    vec3 u=cross(dFdy(VERTEX),NORMAL);
    vec3 v=cross(NORMAL,dFdx(VERTEX));
    float area=dot(dFdx(VERTEX),u);
    vec3 grad=(dFdx(relief)*u+dFdy(relief)*v)*.001;
    NORMAL=normalize(NORMAL-sign(area)*grad/max(abs(area),1e-8));
}
