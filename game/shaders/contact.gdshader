shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
uniform float density=.52;
uniform vec2 wheelbase=vec2(0.);
uniform vec2 span=vec2(1.);
void fragment(){
    vec2 u=UV*2.-1.;
    float r=dot(u,u);
    ALBEDO=vec3(.008,.009,.014);
    float shade=pow(max(0.,1.-r),2.);
    if(wheelbase.x>0.){
        vec2 p=span*abs(u);
        vec2 wheel=(p-wheelbase)*vec2(2.7,2.14);
        float tyre=1.-smoothstep(.18,1.,length(wheel));
        vec2 edge=(p-wheelbase)/vec2(.57,1.14);
        float body=1.-smoothstep(.0,1.,length(max(vec2(0.),edge)));
        shade=max(tyre,.85*body);
    }
    ALPHA=density*shade;
}

