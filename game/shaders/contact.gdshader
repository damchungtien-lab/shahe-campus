shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
uniform float density=.52;
void fragment(){
    vec2 u=UV*2.-1.;
    float r=dot(u,u);
    ALBEDO=vec3(.008,.009,.014);
    ALPHA=density*pow(max(0.,1.-r),2.);
}

