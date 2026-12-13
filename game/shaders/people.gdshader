shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_opaque;
uniform sampler2D wardrobe:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
instance uniform vec4 shirt:source_color=vec4(1.);
instance uniform vec4 trousers:source_color=vec4(1.);
instance uniform vec4 hair:source_color=vec4(1.);
void fragment(){
    vec4 color=texture(wardrobe,UV);
    int group=int(round(UV2.x));
    ALPHA=color.a;
    ALPHA_SCISSOR_THRESHOLD=.4;
    ALBEDO=color.rgb;
    ROUGHNESS=.74;
    SPECULAR=.30;
    if (group==0) {
        ALBEDO*=vec3(1.08,1.0,.94);
        ROUGHNESS=.62;
        BACKLIGHT=ALBEDO*vec3(.17,.06,.03);
    }else if(group==1){
        vec3 tint=mix(trousers.rgb,shirt.rgb,smoothstep(.40,.73,UV2.y));
        float value=dot(color.rgb,vec3(.25,.58,.17));
        ALBEDO=mix(color.rgb,(.38*color.rgb+value*1.54)*tint,shirt.a);
        ROUGHNESS=.82;
    }else if(group==3){
        ALBEDO*=hair.rgb;
        ROUGHNESS=.52;
    }else if(group==4){
        ROUGHNESS=.18;SPECULAR=.54;
    }
    if (!FRONT_FACING) NORMAL=-NORMAL;
}

