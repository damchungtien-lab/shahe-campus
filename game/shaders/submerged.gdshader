shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene_tex:hint_screen_texture, repeat_disable,filter_linear;
uniform float tick=.0;
uniform float depth=0.;
uniform float night=.0;
uniform float lake=.0;
uniform float motion=1.;
void fragment(){
    vec2 uv=SCREEN_UV;
    vec2 amp=vec2(cos(uv.y*27.+2.1*tick+sin(uv.x*9.)),sin(uv.x*23.5+1.6*tick+cos(uv.y*13.)));
    vec3 src=textureLod(scene_tex,clamp(uv+motion*.00137*amp,.001,.999),.0).rgb;
    float alpha=clamp(depth*.21,.0,1.);
    float rays=sin((uv.x+.21*uv.y)*32.+tick*.6)+sin((uv.x+.19*uv.y)*9.-tick*.43);
    float beam=pow(clamp(.39+.28*rays,0.,1.),3.)*(1.-uv.y)*.065;
    vec3 light=mix(vec3(.35,1.,1.),vec3(.47,.91,1.),lake);
    vec3 color=src*mix(vec3(.88,1.,.99),vec3(.69,.91,1.),alpha)*light*vec3(1.49,1.04,1.07);
    color+=light*(beam+.016)*(1.-night*.73);
    color*=1.-.22*dot(uv-.5,uv-.5);
    COLOR=vec4(color,1.);
}
