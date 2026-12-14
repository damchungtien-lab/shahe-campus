shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform float tick=.0;
uniform float dark=.0;
varying vec4 phenotype;
varying vec3 coord;
void vertex(){
    phenotype=INSTANCE_CUSTOM;
    coord=VERTEX;
    float phase=phenotype.b+tick*6.+phenotype.g;
    float reach=clamp(.44-VERTEX.z,.0,1.2);
    float theta=phase-reach*5.41;
    float bend=(.062+.071*phenotype.a)*reach*reach;
    VERTEX.x+=bend*sin(theta)+sin(phase)*.016;
    VERTEX.y+=cos(phase*.5)*.011;
    NORMAL=normalize(NORMAL+vec3(.0,.0,cos(theta)*NORMAL.x*.29*reach));
}
float hash(vec2 a){return fract(413.23*sin(dot(a,vec2(42.3,73.1))));}
void fragment(){
    vec3 base=COLOR.rgb;
    float k=phenotype.x;
    float flank=.5+.5*sin(coord.y*21.+1.19);
    float n=sin(coord.z*21.+phenotype.y)*.24+.37*cos(coord.z*11.-coord.y*18.7)+.22*sin(coord.x*31.+coord.y*18.+phenotype.y);
    float pigment=smoothstep(.04,.17,n);
    vec3 pearl=vec3(.85,.76,.56);
    vec3 russet=vec3(.94,.19,.033);
    vec3 gray=vec3(.085,.142,.135);
    vec3 skin=mix(pearl,russet,pigment);
    if(k>.26)skin=mix(vec3(.94,.39,.023),russet,pigment);
    if(k>.46)skin=mix(pearl,gray,pigment);
    if(k>.62)skin=mix(vec3(.29,.47,.43),vec3(.09,.19,.18),flank);
    if(k>.87)skin=mix(vec3(.81,.73,.46),vec3(.55,.52,.39),pigment);
    vec2 grid=vec2(coord.z*31.,coord.y*36.);
    grid.x+=mod(floor(grid.y),2.)*.5;
    float scale=length(fract(grid)-vec2(.2,.47));
    skin*=.88+.19*smoothstep(.4,.57,scale)+.16*hash(floor(grid));
    skin*=.75+.28*(1.-clamp(coord.y*3.4,.0,1.));
    if(COLOR.a>.91 && COLOR.r>.74)base=skin;
    else if(COLOR.a<.8)base=mix(skin,vec3(.52,.34,.12),.25);
    if(!FRONT_FACING)NORMAL=-NORMAL;
    ALBEDO=base;
    EMISSION=base*(.23+dark*.25);
    ROUGHNESS=.41;
    SPECULAR=.54;
    BACKLIGHT=base*.22;
}
