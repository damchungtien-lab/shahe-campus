shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;
uniform sampler2D postcard : source_color, filter_linear, repeat_disable;
uniform float fade = 0.;
uniform float phase = 0.;
uniform float aspect = 1.77778;
uniform bool available = false;

void fragment() {
    vec2 uv=UV-.5;
    vec2 bounds=abs(uv);
    vec2 fit=vec2(max(1.,1.77778/aspect),max(1.,aspect/1.77778));
    vec2 q=uv*fit*(1.-.003*phase)+.5;
    vec3 ink=vec3(.008,.033,.057);
    vec3 picture=texture(postcard,q).rgb;
    if (!available || any(lessThan(q,vec2(0.))) || any(greaterThan(q,vec2(1.)))) picture=ink;
    float edge=min((.5-bounds.x)*1.77778,.5-bounds.y);
    float rim=1.-smoothstep(.003,.009,edge);
    vec3 color=mix(picture*1.35,ink,.045+.91*smoothstep(.69,.81,UV.y));
    ALBEDO=mix(color,vec3(1.95,1.19,.52),rim);
    ALPHA=fade*.944;
}
