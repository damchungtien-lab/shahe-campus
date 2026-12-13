shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float darkness = 0.;
uniform float wetness = 0.;
varying vec3 world;
float hash(vec2 p){
    vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec2 cell=floor(UV);
    vec2 f=fract(UV);
    vec2 fw=clamp(fwidth(UV),.0001,.48);
    float seed=hash(cell+round(world.xz*.005));
    float light=hash(floor(cell*vec2(.5,1.))+floor(world.xz*.003)+floor(world.y*.2)*7.);
    float fresnel=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
    // Virtual room depth is tied to the camera, so back walls and blinds move
    // behind the real frame as the player walks along each street.
    vec3 vn=(INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
    vec3 sn=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz;
    vec2 dir=vec2(dot(cross(vec3(0,1,0),sn),vn),-vn.y)/max(.08,dot(NORMAL,VIEW));
    vec2 inside=f-dir*vec2(.65,.32);
    vec2 q=abs(inside-.5);
    float ceiling = smoothstep(.47,.53,q.y);
    float corner = smoothstep(.42,.59,q.x);
    float blind = smoothstep(f.y-fw.y,f.y+fw.y,max(0.,seed-.53)*1.6);
    float louvre=.80+.20*cos(f.y*90.)*max(0.,1.-fw.y*25.);
    vec2 edge=.5-abs(f-.5);
    vec2 bar=1.-smoothstep(vec2(.016,.018)-fw*.44,vec2(.016,.018)+fw*.45,edge);
    float rail = (1.-smoothstep(.008-fw.y*.38,.008+fw.y*.45,abs(f.y-.25)))*.65;
    float frame=clamp(max(bar.x,max(bar.y,rail)),0.,1.);
    vec3 tint=pow(COLOR.rgb,vec3(2.2));
    vec3 face = tint*(.14+.17*seed+.06*ceiling-.06*corner);
    face=mix(face,vec3(.23,.22,.19)*louvre,blind*.37);
    float lit=smoothstep(.59,.64,light)*(.13+.47*seed)*darkness;
    float office=step(.12,inside.x)*step(inside.x,.89)*(1.-smoothstep(.025,.065,abs(inside.y-.17)));
    float spandrel=smoothstep(.93,.96,f.y)*step(1.5,UV2.x);
    vec3 lamp=mix(vec3(1.,.59,.26),vec3(.87,.88,1.),smoothstep(.77,.96,seed));
    EMISSION=lamp*lit*(.54+office*.81+.09*ceiling-.18*corner)*(1.-frame)*(1.-spandrel)*mix(1.,louvre,blind);
    ALBEDO=mix(face,mix(vec3(.046,.055,.059),vec3(.18,.19,.19),step(1.5,UV2.x)),frame);
    METALLIC=mix(.63,.45,frame);
    SPECULAR=.82;
    ROUGHNESS=mix(.11+seed*.063,.44,frame);
}

