shader_type spatial;
render_mode specular_schlick_ggx;
uniform float wet=0.;
uniform float snow=0.;
varying vec2 pavement;

void vertex(){
    pavement=VERTEX.xz;
}

float grit(vec2 p) {
    vec3 k=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    k+=dot(k,k.yzx+33.33);
    return fract((k.x+k.y)*k.z);
}
float noise2(vec2 p) {
    vec2 f=fract(p);
    vec2 i=floor(p);
    f=f*f*(3.-2.*f);
    return mix(mix(grit(i),grit(i+vec2(1,0)),f.x),mix(grit(i+vec2(0,1)),grit(i+vec2(1)),f.x),f.y);
}

void fragment(){
    vec2 p=pavement;
    float side=abs(p.y);
    float end=191.-abs(p.x);
    float aa=clamp(length(fwidth(p))*.57,.01,.31);
    float binder=noise2(p*vec2(.28,.74));
    float stain=noise2(p*vec2(.063,.377));
    float grain=mix(grit(floor(p*79.)),.5,smoothstep(.012,.04,aa));
    float line=1.-smoothstep(.12-aa,.12+aa,abs(side-10.44));
    float dash=(1.-smoothstep(.129-aa,.129+aa,side))*step(38.,end);
    line=max(line,dash*step(7.,mod(p.x+3.5,15.)));
    float stripes=1.-smoothstep(.41-aa,.41+aa,abs(mod(side,1.42)-.71));
    if(end>3. && end<12. && side>1. && side<9.8)line=max(line,stripes);
    if(abs(end-2.2)<.17 || (abs(end-48.)<5.7 && abs(side-5.)<.91))line=1.;
    if(abs(end-86.)<4.7 && abs(side-5.1)<1.4)line=max(line,stripes);
    float rubber=(1.-smoothstep(1.,3.,side))*(1.-smoothstep(54.,104.,end))*smoothstep(18.,43.,end);
    rubber*=smoothstep(.18,.87,noise2(p*vec2(.091,6.7)))*.56;
    float seam=1.-smoothstep(.013,.014+aa,min(abs(mod(p.x,15.)-7.5),abs(mod(side+2.6,5.2)-2.6)));
    float grit_value=.072+.042*binder+.022*stain+.021*grain;
    vec3 color=vec3(.89,.98,1.04)*grit_value;
    color*=1.-.18*seam;
    color=mix(color,vec3(.79,.796,.714)*(.65+.34*binder),line*(.82+.18*grain));
    color*=1.-rubber;
    float damp=wet*(.44+.47*stain+.09*grain);
    color*=1.-.53*damp;
    float frost=snow*(.052+.63*smoothstep(7.,11.,side))*(.39+.61*binder);
    ALBEDO=mix(color,vec3(.71,.765,.81),frost);
    ROUGHNESS=clamp(.85-.14*line-.61*damp+.12*frost+.031*grain,.14,.94);
    SPECULAR=.37+.12*wet;
}
