shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
instance uniform vec4 tint=vec4(1.);
instance uniform float seed=0.;
instance uniform float age=0.;
void vertex(){
    MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
float noise2(vec2 p){
    vec2 ip=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    vec4 d=dot(ip,vec2(41.,289.))+vec4(0.,41.,289.,330.);
    vec4 h=fract(sin(d)*43758.545);
    return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}
void fragment(){
    vec2 p=UV*2.-1.;
    vec2 q=p*3.+vec2(seed,age*2.);
    float n=noise2(q)*.55+noise2(q*2.65)*.3+noise2(q*6.12)*.15;
    float v=max(0.,1.-length(p)+.61*(n-.57));
    float density=smoothstep(.02,.67,v)*(.54+.58*n);
    ALBEDO=tint.rgb*(.28+1.07*n-p.y*.27);
    if(tint.r>2. && tint.g<2.){
        float fire=n*.88+v*.3-.28*age;
        ALBEDO=mix(vec3(.068,.042,.031), vec3(1.6,.28,.033),smoothstep(.29,.61,fire));
        ALBEDO=mix(ALBEDO,vec3(3.85,1.41,.41),smoothstep(.57,.88,fire));
    }
    ALPHA=clamp(density*tint.a,0.,1.);
}
