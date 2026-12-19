shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never;
instance uniform float round_lens=0.;
void fragment(){
    vec2 q=2.*UV-1.;
    float r=mix(max(abs(q.x),abs(q.y)),length(q),round_lens);
    float rim=smoothstep(.63,1.,r);
    float tilt=1.-abs(dot(NORMAL,VIEW));
    float streak=smoothstep(.66,.85,dot(q,vec2(.35,.81))+tilt*.9);
    ALBEDO=mix(vec3(.025,.18,.21),vec3(.57,.38,.184),streak);
    ALPHA=(.047+.185*rim+.19*streak+.42*tilt)*(1.-smoothstep(.96,1.,r));
}
