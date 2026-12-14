shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, specular_schlick_ggx;
uniform float darkness;
uniform float wetness;
void fragment(){
    if(!FRONT_FACING) NORMAL=-NORMAL;
    float fres=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.7);
    ALBEDO=COLOR.rgb*.25;
    METALLIC=.21;
    ROUGHNESS=.076+.051*wetness;
    SPECULAR=.865;
    ALPHA=mix(.143,.571,fres)*(1.-.23*darkness);
}

