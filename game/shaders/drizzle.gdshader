shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,fog_disabled;
uniform float tick=0.;
uniform float darkness=0.;
uniform vec3 wind=vec3(1.,0.,.2);
uniform float rain=0.;
uniform float snow=0.;
uniform int brush=0;
uniform vec4 canopy=vec4(0.);
uniform sampler2D roof:filter_nearest,repeat_disable;
uniform sampler2D botany:source_color,filter_linear_mipmap,repeat_disable;
varying vec4 pigment;
varying float phase;
varying float depth;
varying vec2 world_xz;
vec3 rand(float p){
    vec3 s=fract(p*vec3(.1031,.1030,.0973));
    s+=dot(s,s.yzx+33.33);
    return fract((s.xxy+s.yzz)*s.zyx);
}
void vertex(){
    float ix=float(INSTANCE_ID)+1.0;
    vec3 seed=rand(ix);
    vec3 rnd=rand(ix*13.52);
    float chrono=tick+seed.z*5.;
    vec3 eye=CAMERA_POSITION_WORLD;
    vec3 span=vec3(36.,21.,36.);
    vec3 fall=wind*(.79+rnd.x*.79);
    float size=.024;
    float len=.44;
    vec3 side=INV_VIEW_MATRIX[0].xyz;
    vec3 vy=INV_VIEW_MATRIX[1].xyz;
    vec3 fwd=INV_VIEW_MATRIX[2].xyz;
    float dim=.0;
    phase=rnd.z;
    if(brush==0){
        fall.y=-mix(11.,18.,rnd.z);
        size=.009+rnd.y*.011;
        len=.22+rnd.x*.31;
        vy=-normalize(fall);
        side=normalize(cross(vy,fwd));
        pigment=vec4(mix(vec3(.51,.61,.74),vec3(.32,.41,.58),darkness),rain*(.19+.17*rnd.y));
    }else if(brush==1){
        fall=wind*.39;
        fall.y=-mix(.68,1.79,rnd.y);
        size=.019+.041*rnd.x;
        len=size;
        pigment=vec4(mix(vec3(.91,.94,.99),vec3(.44,.59,.8),darkness),(.44+.36*rnd.z)*snow);
    }else{
        span=vec3(63.,12.7,63.);
        fall=wind*.43;
        fall.y=-.74-.7*rnd.y;
        size=.108+rnd.z*.085;
        len=size*1.19;
        float a=2.4*chrono*seed.x;
        side=mat3(INV_VIEW_MATRIX)*vec3(cos(a),sin(a),.35*sin(chrono*3.1));
        vy=mat3(INV_VIEW_MATRIX)*vec3(-sin(a),cos(a),.25*cos(a))*cos(chrono*3.);
        pigment=vec4(mix(vec3(.95,.55,.08),vec3(.79,.24,.034),seed.x)*(1.09-.83*darkness),.94*(1.-snow));
    }
    vec3 origin=seed*span+fall*chrono;
    if(brush>0){
        origin.x+=sin(chrono*2.+rnd.x*17.)*(.21+seed.z*.43);
        origin.z+=sin(chrono*2.7+rnd.y*12.)*.32;
    }
    vec3 p=mod(origin-eye+span*.5,span)-span*.5+eye;
    if(brush==2)p.y=mod(origin.y,span.y);
    float visibility=1.-smoothstep(.61,1.,length((p-eye)/span*2.));
    float ground=textureLod(roof,p.xz/1088.+.5,0.).r*102.;
    visibility*=smoothstep(.115,.49,p.y-ground);
    visibility*=smoothstep(.61,1.82,length(p-eye));
    if(canopy.w>0. && p.y<canopy.y){
        float rr=length(p.xz-canopy.xz);
        visibility*=smoothstep(canopy.w-.07,canopy.w,rr);
    }
    pigment.a*=visibility;
    if(brush==2)pigment.a*=smoothstep(.18,2.,p.y)*(1.-smoothstep(7.,11.,p.y));
    vec3 world=p+(UV.x-.5)*side*size+(.5-UV.y)*vy*len;
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
    world_xz=p.xz;
    depth=distance(eye,p);
}
void fragment(){
    vec2 off=UV*2.-1.;
    float a=pigment.a;
    vec3 rgb=pigment.rgb;
    if(brush==0){
        a*=(1.-smoothstep(.15,.95,abs(off.x)))*(1.-off.y*off.y);
    }else if(brush==1){
        a*=(1.-smoothstep(.08,1.,length(off)));
    }else{
        vec2 q=vec2(off.x,off.y);
        float edge=abs(q.x)+.4*abs(q.y);
        float blade=length(q)+.043*cos(atan(q.x,q.y)*11.);
        a*=1.-smoothstep(.64,.76,blade+.23*edge);
        rgb*=.76+.28*sin(UV.y*4.+phase)+.26*step(abs(off.x),.076);
    }
    ALBEDO=rgb;
    ALPHA=a;
}

