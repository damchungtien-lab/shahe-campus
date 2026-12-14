shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float t=0.;
uniform float power=1.;
uniform float dark=.0;
uniform int kind=0;
uniform vec3 anchor=vec3(0.);
varying vec4 ink;
varying float roll;
vec3 seed(float p){
    vec3 s=fract((p+21.17)*vec3(.1031,.1030,.0973));
    s+=dot(s,s.yzx+33.33);
    return fract((s.xxy+s.yzz)*s.zyx);
}
void vertex(){
    float i=float(INSTANCE_ID);
    vec3 r=seed(i);
    vec3 w=seed(37.1+i*2.43);
    float a=r.y*6.2832;
    vec2 axis=vec2(cos(a),sin(a));
    vec3 p=anchor;
    float size=.05, ratio=1.;
    ink=vec4(.83,.94,1.,.42);
    if(kind==0){
        float tt=max(0.,t-w.x*.194);
        float v=(1.1+r.x*4.15)*sqrt(power);
        p.xz+=axis*(.24+w.y*.28+tt*(.57+1.77*r.z))*power;
        p.y+=tt*(v-6.63*tt);
        size=(.025+.114*w.z)*power*(.38+.62*r.x);
        ratio=1.+.58*abs(v-13.26*tt);
        ink.a=(.45+.41*w.x)*smoothstep(.0,.065,p.y-.07)*(1.-smoothstep(.62,1.19,t));
    }else if(kind==1){
        vec3 span=vec3(18.,6.75,18.);
        vec3 origin=CAMERA_POSITION_WORLD;
        p=origin+(fract(r+(vec3(.12*sin(w.z*6.+t*1.2),(.065+.092*w.z)*t,.13*cos(4.3*w.x+t*.52))-origin)/span)-.5)*span;
        size=.008+.024*w.y;
        ink.a=(.17+.21*w.x)*(1.-smoothstep(3.,8.,distance(p,origin)))*(1.-smoothstep(-.63,.0,p.y));
    }else if(kind==2){
        float u=fract(t*(.39+.51*w.z)+r.x);
        p.y+=1.81*u;
        p.xz+=axis*(.03+.48*r.z*u+.064*cos(i+t*4.17));
        size=(.016+.048*w.y)*(.45+u);
        ink.a=power*sin(u*3.14159)*(1.-smoothstep(-.34,.02,p.y))*.64;
    }else if(kind==3){
        float u=fract(t*(.45+.21*w.z)+r.x);
        p.y+=1.14*u-.37;
        p.xz+=axis*(.23+.36*r.z+.106*sin(i+t*2.3));
        ink=vec4(1.,.63,.16,sin(u*3.14159)*.67);
        size=.019+.061*w.x;
    }else{
        float u=fract(t*(.68+.31*w.z)+r.x);
        float s=power*(.22+1.41*w.x);
        float tt=u*.38;
        p.xz+=axis*(.12+tt*s);
        p.y+=tt*((1.4+1.8*w.z)-6.4*tt);
        size=.032+.085*w.y;
        ink.a=power*.37*(1.-smoothstep(.17,1.,u));
    }
    vec3 right=INV_VIEW_MATRIX[0].xyz;
    vec3 up=INV_VIEW_MATRIX[1].xyz;
    vec3 wp=p+size*((UV.x-.5)*right+(.5-UV.y)*up*ratio);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(wp,1.);
    roll=w.x;
    ink.rgb*=1.-dark*.62;
}
void fragment(){
    vec2 tex=UV*2.-1.;
    float radius=length(tex);
    float soft=1.-smoothstep(.18,1.,radius);
    if(kind==2 || kind==0){
        float rim=1.-smoothstep(.016,.19,abs(radius-.71));
        soft=soft*.32+rim*.52+max(.0,1.-length(tex+vec2(.34,.39))*3.5);
    }
    ALBEDO=ink.rgb*(.56+.68*roll);
    ALPHA=ink.a*soft;
}

