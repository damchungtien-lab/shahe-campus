shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_opaque;
uniform sampler2D wardrobe:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
instance uniform vec4 shirt:source_color=vec4(1.);
instance uniform vec4 trousers:source_color=vec4(1.);
instance uniform vec4 hair:source_color=vec4(1.);
instance uniform float soaked=0.;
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
    }else if(group==3){
        ALBEDO*=hair.rgb*(1.-.16*soaked);
        ROUGHNESS=.52;
    }else if(group==4){
        ROUGHNESS=.18;SPECULAR=.54;
    }
    if (!FRONT_FACING) NORMAL=-NORMAL;
}

