shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
uniform float tick=0.;
uniform float glide=0.;
uniform float intensity=0.;
uniform vec3 primary:source_color=vec3(1.,.7,.3);
uniform vec3 secondary:source_color=vec3(.24,.78,1.);
varying vec3 light;
varying float power;
void vertex(){
    float id=float(INSTANCE_ID);
    float rnd=fract(id*.3820109);
    float alpha=smoothstep(.0,1.,clamp(glide*1.23-.23*rnd,0.,1.));
    vec3 start=MODEL_MATRIX[3].xyz;
    vec3 goal=INSTANCE_CUSTOM.xyz+vec3(0.,62.,-52.);
    vec3 origin=mix(start,goal,alpha);
    float twinkle=.91+.09*sin(id*13.04+tick*2.46);
    origin.x+=.081*sin(tick*.83+id);
    origin.y+=.089*cos(tick*.61+id*17.)-.8*sin(alpha*3.14159);
    float l=distance(INV_VIEW_MATRIX[3].xyz,origin);
    float r=max(.69,min(2.29,l*.0162));
    vec3 pos=origin+(UV.x-.5)*INV_VIEW_MATRIX[0].xyz*r+(.5-UV.y)*INV_VIEW_MATRIX[1].xyz*r;
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
    float c=.5+.5*sin(.108*origin.x+.92*tick+.09*origin.y+.17*rnd);
    light=mix(primary,secondary,smoothstep(.16,.92,c));
    power=twinkle*intensity*(1.-smoothstep(525.,670.,l))*smoothstep(1.1,5.,l);
}
void fragment(){
    vec2 f=UV*2.-1.;
    float d=dot(f,f);
    float core=exp(-d*22.);
    float bloom=exp(-d*5.6);
    float count=3.4*core+.56*bloom;
    ALBEDO=(light+vec3(.12)*core)*count;
    ALPHA=clamp(power,0.,1.);
}

