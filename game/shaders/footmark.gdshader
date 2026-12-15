shader_type spatial;
render_mode cull_disabled, depth_draw_never;
instance uniform float age=0.;
instance uniform float snow_print=0.;
void fragment(){
    // PlaneMesh UV.y is zero at -Z. Forefoot leads along local +Z.
    vec2 p=(UV-.5)*vec2(.46,.46);
    float toe=length((p-vec2(0.,.061))/vec2(.062,.089));
    float heel=length((p+vec2(0.,.081))/vec2(.049,.052));
    float bridge=length(p/vec2(.038,.077));
    float shape=min(min(toe,heel),bridge);
    float aa=clamp(fwidth(shape),.05,.48);
    float sole=1.-smoothstep(.95-aa,.95+aa,shape);
    float tread=smoothstep(-.45,.18,cos((p.y-abs(p.x)*.52)*253.));
    float rim=smoothstep(.78,1.,shape)*(1.-smoothstep(1.,1.26,shape));
    float ring=1.-smoothstep(.002,.012,abs(length(p)-.032-.54*age));
    ring*=1.-smoothstep(.02,.33,age);
    ring*=1.-snow_print;
    float melt=1.-smoothstep(.38,1.,age/mix(4.,26.,snow_print));
    vec3 ink=mix(vec3(.018,.034,.045),vec3(.112,.179,.242),snow_print);
    ALBEDO=mix(ink,vec3(.82,.9,.98),max(rim*snow_print,ring));
    ROUGHNESS=mix(.14,.84,snow_print);
    ALPHA=melt*max(ring*.54,max(rim*.47*snow_print,sole*(.38+.36*tread)));
}
