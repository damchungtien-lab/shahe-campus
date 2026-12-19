shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled, depth_draw_always;
uniform vec4 swimmer=vec4(-1500.,-1500.,0.,0.);
uniform vec4 splash=vec4(-1500.,-1500.,0.,0.);
uniform vec4 contacts[16];
uniform int contact_count=0;
uniform float breeze=.76;
uniform float agitation=0.;
uniform bool starlight=false;
uniform int debug_water=0;
uniform sampler2D screen:hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D z_map:hint_depth_texture, filter_nearest, repeat_disable;
float depth_at(vec2 uv, mat4 reverse_projection){
    vec4 q=reverse_projection*vec4(uv*2.-1.,textureLod(z_map,uv,0.).r,1.);
    return -q.z/max(q.w,.00001);
}
uniform float wetness=0.;
uniform float rainfall=0.;
uniform float darkness=0.;
uniform bool use_reflection=false;
uniform sampler2D reflection_tex:source_color,filter_linear,repeat_disable;
uniform vec4 fowl[10];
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
    bool indoors=q.x>240.&&q.x<317.&&q.y>355.&&q.y<397.;
    vec2 s=vec2(wave(q,t),wave(q.yx*1.64,t*.82));
    if(!indoors){
        // Wind and rain only reach outdoor water.
        float patchiness=.5+.5*sin(q.x*.32+q.y*.23-.61*t+sin(q.y*.57+.5*t));
        float amp=clamp(.15+.49*breeze,.18,1.35);
        s*=.55+.65*patchiness;
        float detail=1.-smoothstep(17.,55.,distance(p,CAMERA_POSITION_WORLD));
        s+=vec2(.34,.11)*sin(q.x*21.+q.y*7.2-t*5.7+2.*s.y)*detail*patchiness;
        s*=amp;
    }
    if(rainfall>.08&&!indoors){
        vec2 coord=q*2.3;
        vec2 off=fract(coord)-.5;
        float timer=fract(t*1.46+rand(floor(coord)));
        float pulse=length(off)-.43*timer;
        s+=off*sin(94.*pulse)*exp(-21.*abs(pulse))*(1.-timer)*3.*rainfall;
    }
    if(q.y>72. && distance(CAMERA_POSITION_WORLD,p)<80.){
        for(int i=0;i<10;i++){
            vec2 to=q-fowl[i].xy;
            float d2=dot(to,to);
            if(d2>14.0) continue;
            float speed=max(.01,length(fowl[i].zw));
            vec2 axis=fowl[i].zw/speed;
            vec2 sideways=vec2(-axis.y,axis.x);
            float crosswind=dot(sideways,to), tail=-dot(axis,to);
            vec2 radial=to/max(.026,sqrt(d2));
            float arc=sqrt(d2)-.05*sin(t*4.9+float(i));
            float bow=sin(arc*39.-t*7.8)*exp(-1.94*arc);
            vec2 slope=radial*bow*.91;
            if(tail>.0){
                float a=abs(crosswind)-.36*tail-.176;
                float power=exp(-4.1*abs(a)-.58*tail)*speed;
                slope+=(sideways*sign(crosswind)+axis*.39)*sin(39.*a-t*1.8)*power*1.67;
            }
            s+=slope;
        }
    }
    vec2 delta=q-swimmer.xy;
    float ds=length(delta);
    float pearl=.0;
    if(ds<7.5 && agitation>.0) {
        vec2 forward=normalize(swimmer.zw+vec2(.0001));
        vec2 right=vec2(-forward.y,forward.x);
        float trail=-dot(delta,forward);
        float side=dot(delta,right);
        float speed=length(swimmer.zw);
        float spread=abs(side)-.31*trail-.35;
        float radius=ds-.42;
        float arc=cos(21.*radius-5.64*t)*exp(-1.1*abs(radius));
        float fan=smoothstep(-.16,.48,trail)*cos(22.1*spread-4.47*t)*exp(-4.11*abs(spread)-.33*trail);
        float foam=exp(-7.8*abs(radius))*arc*arc+smoothstep(.0,.34,trail)*fan*fan*1.4;
        float fizz=rand(floor(q*72.+t*3.1));
        pearl=foam*agitation*(.09+.13*speed)*smoothstep(.21,.91,fizz);
        s+=agitation*(delta/max(.04,ds)*arc*2.64+right*sign(side)*fan*speed);
    }
    float radial=length(q-splash.xy);
    if(radial<9. && splash.z<3.86){
        float a=radial-.25-splash.z*2.21;
        float wave_amp=sin(a*19.)*exp(-2.4*abs(a)-.82*splash.z)*splash.w;
        pearl+=.49*wave_amp*wave_amp;
        s+=(q-splash.xy)/max(.03,radial)*wave_amp*4.54;
    }
    // Independent crests. Age is supplied by the pausable world clock.
    for(int j=0;j<contact_count;j++){
        vec4 pulse=contacts[j];
        vec2 dxy=q-pulse.xy;
        float d=length(dxy);
        float u=pulse.z;
        float ring=d-.04-u*1.88;
        if(abs(ring)>.8)continue;
        float fall=pulse.w*exp(-u*1.58-5.7*abs(ring));
        float crest=sin(42.*ring)*fall;
        s+=4.6*crest*dxy/max(d,.018);
        pearl+=fall*(.12+.72*pow(max(.0,cos(42.*ring)),4.));
        pearl+=exp(-d*8.-u*5.)*pulse.w*.72;
    }
    float strength=indoors?.73:(q.y>70.?1.3:.70)*(1.+1.2*wetness);
    vec2 distort=strength*vec2(.0035,.0065)*s;
    vec3 n=normalize(vec3(s.x*.032*strength,1.,s.y*.025*strength));
    NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
    bool below=CAMERA_POSITION_WORLD.y<p.y;
    if(below)NORMAL=-NORMAL;
    float ndv=clamp(dot(NORMAL,VIEW),0.,1.);
    float fre=.14+.78*pow(1.-ndv,2.8);
    vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+distort;
    vec3 reflected=texture(reflection_tex,clamp(uv,.002,.998)).rgb;
    float power=use_reflection?1.-smoothstep(64.,83.,CAMERA_POSITION_WORLD.y):0.;
    power*=1.-smoothstep(105.,155.,max(0.,abs(CAMERA_POSITION_WORLD.x)-26.)+max(0.,abs(CAMERA_POSITION_WORLD.z-18.)-106.));
    if(indoors) power=use_reflection?1.:0.;
    vec3 deep=mix(vec3(.018,.057,.052),vec3(.017,.038,.055),darkness);
    ALBEDO=deep*(1.-fre)*mix(1.,.76,power);
    EMISSION=reflected*vec3(.81,.89,.91)*fre*power*(1.+darkness*.41);
    // Depth-aware absorption leaves a shallow view of the body while keeping
    // the reflected skyline. Reject refraction samples on the near bank.
    vec2 refr_uv=clamp(SCREEN_UV+distort*.93,.001,.999);
    float thick=depth_at(refr_uv,INV_PROJECTION_MATRIX)+VERTEX.z;
    if(thick<.0){
        refr_uv=SCREEN_UV;
        thick=max(.0,depth_at(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z);
    }
    vec3 through=textureLod(screen,refr_uv,0.).rgb;
    vec3 trans=exp(-min(thick,16.)*(q.y>70.?vec3(1.17,.69,.82):vec3(.76,.41,.39)));
    if(indoors)trans=exp(-min(thick,16.)*vec3(.295,.119,.091));
    float polar=1.-fre*.92;
    ALBEDO*=1.-trans.y;
    EMISSION+=through*trans*polar;
    if(starlight && ds<6.)EMISSION+=vec3(.105,.81,1.)*darkness*agitation*exp(-1.48*ds)*(.72+pearl*2.41);
    EMISSION+=vec3(.78,.91,.95)*pearl*(1.-darkness*.88);
    METALLIC=.42*(1.-power);
    ROUGHNESS=.09;
    SPECULAR=mix(.79,.14,power);
    ALPHA=1.;
    if(below){
        vec3 sky=mix(vec3(.51,.82,.90),vec3(.075,.19,.36),darkness);
        vec3 ray=normalize(p-CAMERA_POSITION_WORLD);
        vec3 transmitted=refract(ray,-n,1.333);
        float window=smoothstep(.655,.704,ndv);
        vec2 above=vec2(.5)+vec2(transmitted.x,-transmitted.z)*.1293/max(.165,transmitted.y);
        float edge=max(abs(above.x-.5),abs(above.y-.5));
        float clear=(1.-smoothstep(.421,.499,edge))*power;
        vec3 panorama=textureLod(reflection_tex,clamp(above,.001,.999),0.).rgb;
        vec3 rays=mix(sky*.79+through*.16,panorama*1.13,clear);
        vec3 interior=vec3(.013,.094,.107)*(1.-.72*darkness);
        interior+=(.031+.024*s.y+.012*s.x)*sky;
        ALBEDO=vec3(.0,.027,.027);
        EMISSION=mix(interior,rays,window)*(.91+.091*s.y);
        SPECULAR=.09;
        ROUGHNESS=.35;
        METALLIC=.0;
    }
    if(debug_water!=0){
        ALBEDO=vec3(.0);SPECULAR=.0;METALLIC=.0;ROUGHNESS=1.;
        if(debug_water==1) EMISSION=vec3(thick*.06);
        if(debug_water==2) EMISSION=trans;
        if(debug_water==3) EMISSION=reflected;
        if(debug_water==4) EMISSION=through;
        if(debug_water==5) EMISSION=vec3(fre);
    }
}

