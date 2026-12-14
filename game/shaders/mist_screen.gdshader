shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix,fog_disabled;
uniform sampler2D memories : source_color,filter_linear,repeat_disable;
uniform float tick=0.;
uniform float opacity=0.;
uniform float ratio=1.7778;
uniform float slide=0.;
float hash(vec2 p){
    vec3 v=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
    v+=dot(v,v.yzx+19.19);
    return fract((v.x+v.y)*v.z);
}
float cloud(vec2 p){
    vec2 ij=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(ij),hash(ij+vec2(1.,0.)),f.x),
               mix(hash(ij+vec2(0.,1.)),hash(ij+vec2(1.)),f.x),f.y);
}
void vertex(){
    float bend=UV.x-.5;
    VERTEX.z+=6.47*bend*bend+.098*sin(tick*.87+UV.x*20.);
}
void fragment(){
    vec2 p=UV-.5;
    float vapor=cloud(UV*vec2(31.,9.)+vec2(.28*tick,-.46*tick));
    float plume=cloud(UV*vec2(124.,38.)+vec2(-.73*tick,-1.56*tick));
    float drop=cloud(UV*vec2(604.,112.)+vec2(0.,-12.4*tick));
    float frame=1.-max(abs(p.x)*2.,abs(p.y)*2.);
    float edge=smoothstep(.008,.175,frame+.14*(vapor-.5)+.043*plume);
    vec2 uv=p*vec2(min(1.,1.7778/ratio),min(1.,ratio/1.7778));
    uv*=1.-.044*slide;
    uv+=vec2(.5)+vec2(.0033*(plume-.5)+.006*(vapor-.5),.0044*(plume-.5));
    vec3 photo=texture(memories,uv).rgb;
    vec3 spritz=vec3(.116,.32,.46)*smoothstep(.48,.86,drop)*(.07+.23*(1.-edge));
    vec3 glow=vec3(.036,.067,.075)*(.55+.88*plume);
    float label_shade=1.-.49*smoothstep(.674,.831,UV.y);
    ALBEDO=(photo*(1.05+.24*drop)+glow+spritz)*label_shade;
    ALPHA=edge*opacity*(.71+.2*vapor+.08*plume);
}

