shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_opaque;
uniform sampler2D wardrobe:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
instance uniform vec4 shirt:source_color=vec4(1.);
instance uniform vec4 trousers:source_color=vec4(1.);
instance uniform vec4 hair:source_color=vec4(1.);
instance uniform float soaked=0.;
instance uniform float duty=0.;
// The rig supplies local-space contacts every tick. Bound each stain to
// the near surface of its bone so it follows a changing pose.
instance uniform vec4 scar_0=vec4(0.);
instance uniform vec4 scar_1=vec4(0.);
instance uniform vec4 scar_2=vec4(0.);
instance uniform vec3 strike_0=vec3(0.);
instance uniform vec3 strike_1=vec3(0.);
instance uniform vec3 strike_2=vec3(0.);
varying vec3 skin_point;
void vertex(){
    skin_point=VERTEX;
}
vec2 wound(vec4 at,vec3 dir){
    if(at.w<.001)return vec2(0.);
    vec3 delta=skin_point-at.xyz;
    float depth=dot(delta,dir);
    vec3 side=delta-dir*depth;
    float jitter=sin(dot(side,vec3(480.,622.,751.)))*sin(dot(side,vec3(-770.,614.,-317.)));
    float d=length(side)/at.w+.12*jitter;
    float weight=1.-smoothstep(.085,.159,abs(depth));
    return weight*vec2(1.-smoothstep(.36,.98,d),1.-smoothstep(.12,.29,d));
}
float seam(float d,float radius){
    float aa=clamp(.74*fwidth(d),.001,.016);
    return 1.-smoothstep(radius-aa,radius+aa,abs(d));
}
void patrol_jacket(vec4 rest,float dye,inout vec3 fabric,inout float roughness){
    vec2 p=rest.xy-vec2(.5,0.);
    float x=abs(p.x);
    float front=smoothstep(.48,.60,rest.b);
    float v_neck=p.y-.705-x*.87;
    float mask=smoothstep(.27,.75,rest.a)*smoothstep(.195,.217,p.y);
    mask*=1.-smoothstep(.0,.009,v_neck)*front;
    float fold=sin(910.*p.y)*cos(p.x*633.);
    vec3 vest=vec3(.015,.045,.064)*(.63+dye*1.56+.063*fold);
    float strip=x-.31-.127*(p.y-.61);
    float web=seam(strip,.074);
    float belt=seam(p.y-.318,.046);
    float tape=max(seam(p.y-.318,.022),seam(strip,.031)*smoothstep(.31,.34,p.y));
    float trim=max(seam(abs(strip)-.059,.006),seam(abs(p.y-.318)-.036,.006));
    vest=mix(vest,vec3(.008,.014,.023),max(web,belt));
    vest=mix(vest,vec3(.69,.44,.105),trim);
    vest=mix(vest,vec3(.34,.61,.58)*(.75+dye),tape);
    float zip=seam(p.x,.013)*front;
    vest=mix(vest,vec3(.045,.076,.091)*(.8+.23*sin(p.y*459.)),zip);
    float flap=seam(x-.142,.106)*seam(p.y-.456,.067);
    vest=mix(vest,vec3(.007,.022,.037),flap*front);
    vest+=vec3(.034,.046,.05)*flap*seam(p.y-.491,.005)*front;
    fabric=mix(fabric,vest,mask);
    roughness=mix(roughness,.37,tape*mask);
}
void fragment(){
    vec4 color=texture(wardrobe,UV);
    int group=int(round(UV2.x));
    ALPHA=color.a;
    ALPHA_SCISSOR_THRESHOLD=.4;
    ALBEDO=color.rgb;
    ROUGHNESS=.74;
    SPECULAR=.30;
    if (group==0) {
        ALBEDO=pow(max(ALBEDO,vec3(.005)),vec3(1.08))*vec3(.65,.61,.56);
        ROUGHNESS=.62;
        BACKLIGHT=ALBEDO*vec3(.11,.04,.02);
        SPECULAR=.21;
    }else if(group==1){
        vec3 tint=mix(trousers.rgb,shirt.rgb,smoothstep(.40,.73,UV2.y));
        float value=dot(color.rgb,vec3(.25,.58,.17));
        ALBEDO=mix(color.rgb,(.38*color.rgb+value*1.54)*tint,shirt.a);
        ALBEDO*=1.-.31*soaked;
        ROUGHNESS=.82-.31*soaked;
        if(duty>.5)patrol_jacket(COLOR,value,ALBEDO,ROUGHNESS);
    }else if(group==3){
        ALBEDO*=hair.rgb*(1.-.16*soaked);
        ROUGHNESS=.52;
    }else if(group==4){
        ROUGHNESS=.18;SPECULAR=.54;
    }
    if(group<=1 && scar_0.w+scar_1.w+scar_2.w>.001){
        vec2 hit=max(wound(scar_0,strike_0),max(wound(scar_1,strike_1),wound(scar_2,strike_2)));
        ALBEDO=mix(ALBEDO,vec3(.171,.008,.007)*(.55+color.r),hit.x*.94);
        ALBEDO=mix(ALBEDO,vec3(.025,.002,.002),hit.y);
        ROUGHNESS=mix(ROUGHNESS,.39,hit.x);
    }
    if (!FRONT_FACING) NORMAL=-NORMAL;
}

