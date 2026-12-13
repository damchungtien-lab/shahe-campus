shader_type sky;
render_mode use_debanding;
uniform sampler2D daylight:filter_linear,repeat_enable;
uniform sampler2D evening:filter_linear,repeat_enable;
uniform sampler2D bluehour:filter_linear,repeat_enable;
uniform sampler2D overcast:filter_linear,repeat_enable;
uniform sampler2D night:filter_linear,repeat_enable;
uniform float hour = 15.0;
uniform float cloud = 0.;
uniform vec3 sun_dir = vec3(-.6,.6,.4);
uniform float sky_gain = 1.0;
void sky(){
    vec3 d=EYEDIR;
    float angle=atan(d.x,d.z)-atan(sun_dir.x,sun_dir.z);
    float az=angle/TAU;
    float y=acos(clamp(d.y,-1.,1.))/PI;
    float a=sin((hour-6.)/12.*PI);
    float day=smoothstep(.10,.59,a);
    float dusk=smoothstep(-.09,.17,a);
    float twilight=smoothstep(-.39,-.025,a);
    vec3 bright=texture(daylight,vec2(az+.595,y)).rgb*vec3(.94,1.,1.07)*1.72;
    vec3 amber=texture(evening,vec2(az+.600,y)).rgb*vec3(1.0,.91,.91)*.83;
    vec3 purple=texture(bluehour,vec2(az+.61,y)).rgb*vec3(.53,.63,.91)*.48;
    vec3 starlit=texture(night,vec2(az+.44,y)).rgb*vec3(.006,.012,.025);
    vec3 gray=texture(overcast,vec2(az+.58,y)).rgb*vec3(.56,.62,.69);
    vec3 color = mix(starlit,mix(purple,mix(amber,bright,day),dusk),twilight);
    color=mix(color,gray*mix(.024,.97,twilight*(.44+.56*dusk)),cloud);
    float cos_s=clamp(dot(d,sun_dir),0.,1.);
    float sun = pow(cos_s,480.)*.75+smoothstep(.999962,.999989,cos_s)*16.;
    color += vec3(1.,.82,.55)*sun*(1.-cloud)*dusk;
    if (d.y<-.002){color=mix(color,vec3(.052,.058,.07)*(.11+.89*twilight),smoothstep(-.002,.19,-d.y));}
    COLOR=color*sky_gain;
}

