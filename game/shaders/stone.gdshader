shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2DArray albedo_maps : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_maps : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D library_ao : filter_linear, repeat_disable;
uniform sampler2D ground_ao : filter_linear, repeat_disable;
uniform bool diving=false;
instance uniform float line_power = 1.;
uniform float wetness = 0.;
uniform float winter=0.;
uniform float rainfall = 0.;
uniform float darkness = 0.;
uniform float snowfall = 0.;
uniform vec4 room_xz=vec4(0.,0.,-1.,-1.);
uniform float floor_top=-8.;
varying vec3 world;
varying vec3 n_world;
float hash(vec2 p) {
    vec3 a = fract(p.xyx * vec3(.1031,.1030,.0973));
    a += dot(a, a.yzx + 33.33);
    return fract((a.x + a.y) * a.z);
}
float noise(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){
    world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    n_world = MODEL_NORMAL_MATRIX * NORMAL;
    if(abs(UV2.x+16.)<.2){
        VERTEX.x += .138*sin(world.z*.84+TIME*1.27+world.y*.59)*UV.y*UV.y;
        VERTEX.z += .087*cos(world.x+world.y-.74*TIME)*UV.y*UV.y;
    }
}
void fragment(){
    if(!diving && CAMERA_POSITION_WORLD.y<-.01 && world.y<.075)discard;
    int mat = int(round(UV2.x));
    vec3 color = pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
    float rough = .68;
    float metallic = 0.;
    float ao = 1.;
    float absorb = .25;
    float puddle = 0.;
    vec2 bump = vec2(0.);
    vec3 p = (VERTEX);
    vec3 dp1 = dFdx(p), dp2 = dFdy(p);
    vec2 duv1 = dFdx(UV), duv2 = dFdy(UV);
    if(mat>=0){
        vec3 t = vec3(UV,float(mat));
        vec4 dif = texture(albedo_maps,t);
        vec3 surf=texture(surface_maps,t).rgb;
        color *= dif.rgb;
        rough = clamp(surf.b,.31,.94);
        ao = mix(1.,dif.a,.88);
        bump = (surf.rg*2.-1.)*vec2(.78,-.78);
        if(mat==1 || mat==13 || mat==14 || mat==18){
            vec2 q = world.xz;
            float f=noise(q*.13)*.8+noise(q*.48)*.22;
            float g = noise(q*.022);
            color *= mix(vec3(1.10,.82,.60),vec3(.65,.98,.82),smoothstep(.14,.88,f))*(.77+g*.45);
            color *= mix(.71,1.34,f);
            float dry=dot(color,vec3(.28,.62,.10));
            color=mix(color,vec3(1.29,.99,.57)*dry,winter*(.68+.29*g));
            rough=.92;
            absorb=.09;
        }else if(mat==2 || mat==3 || mat==4 || mat==9 || mat==12 || mat==15){
            vec2 q = world.xz;
            float f = .58*noise(q*.192)+.28*noise(q*.79)+.14*noise(q*3.9);
            color *= .82+.31*f;
            if(mat==2){color *= .89+noise(q*.25)*.21; rough=clamp(surf.b*.88,.52,.90);}
            if(mat==9){rough=.36;}
            if(wetness>0. && n_world.y>.8){
                puddle = smoothstep(.40,.63,f)*wetness;
                absorb = .85;
                bump *= 1.-.91*puddle;
                if(rainfall>.03 && length(VERTEX)<24.){
                    vec2 tile=world.xz*2.32;
                    vec2 off=fract(tile)-.5;
                    float tm=fract(TIME*1.47+hash(floor(tile)));
                    float p0=length(off)-tm*.36;
                    bump+=rainfall*puddle*off*sin(159.*p0)*exp(-38.*abs(p0))*(1.-tm)*.69;
                }
            }
        }else if(mat==5 || mat==6 || mat==0 || mat==16){
            rough = .72;
            float h=max(world.y,0.);
            color*=.96+.09*noise(world.xz*.23+world.y*.023);
            color*=1.-.22*exp(-h*1.5);
            bump *= .56;
        }
        vec3 a = cross(dp2,NORMAL);
        vec3 b = cross(NORMAL,dp1);
        vec3 tangent = a*duv1.x + b*duv2.x;
        vec3 bitangent = a*duv1.y + b*duv2.y;
        float invmax=inversesqrt(max(.0000000001,max(dot(tangent,tangent),dot(bitangent,bitangent))));
        vec3 map_n = normalize(NORMAL + (tangent*bump.x+bitangent*bump.y)*invmax);
        NORMAL = normalize(mix(NORMAL,map_n,1.-smoothstep(22.,102.,length(VERTEX))));
    }else{
        if(mat==-2){metallic=.65;rough=.34;}
        if(mat==-3){metallic=.36;rough=.23;}
        if(mat==-4 || mat==-5){
            EMISSION=color*((mat==-4?.47:.01)+darkness*(mat==-4?2.1:4.6))*line_power;
            color *= mix(.35,1.,line_power);
            if(world.y<6. && abs(world.x)>18. && abs(world.x)<28. && world.z< -63. && world.z> -74.) EMISSION*=.36;
            rough=.24;
        }
        if(mat==-6){metallic=.77;rough=.53;}
        if(mat==-7){
            vec2 q=world.xz;
            vec3 grain=texture(albedo_maps,vec3(q/3.,12.)).rgb;
            color*=.78*clamp(.57+grain*2.1,.6,1.22)*(.86+.20*noise(q*.27));
            rough=.84;
            absorb=.51;
            puddle=wetness*.63*smoothstep(.42,.65,noise(q*.67));
        }
        if(mat==-13){
            vec2 tile=UV/vec2(1.38,.68);
            vec2 d=abs(fract(tile)-.5);
            vec2 edge=smoothstep(vec2(.483)-fwidth(tile)*.40,vec2(.499),d);
            color*=.925+.126*hash(floor(tile));
            color*=.66+texture(albedo_maps,vec3(UV/2.6,6.)).rgb*.46;
            color*=1.-max(edge.x,edge.y)*.39;
            rough=.62;
        }
        if(mat==-24){
            vec2 q=UV*5.;
            vec2 edge=smoothstep(vec2(.483)-fwidth(q)*.38,vec2(.5),abs(fract(q)-.5));
            float ripple=.5+.5*sin(world.x*7.51+world.y*4.65+TIME*2.11+2.43*sin(world.z*2.8-world.y+TIME));
            float glint=pow(1.-abs(ripple-.58),16.);
            color*=(1.-max(edge.x,edge.y)*.27)*(.81+.19*hash(floor(q)));
            EMISSION=color*vec3(.32,.56,.73)*(.73+.37*glint);
            rough=.51;
        }
        // Pale oak cut steps, and curved slatted balcony fronts. Keep the
        // scanned grain but remove the old dark decking and gap shadows.
        if(mat==-25 || mat==-26){
            vec2 q=UV*vec2(.31,.84);
            float w=texture(albedo_maps,vec3(q,11.)).r;
            color*=.83+.59*w;
            rough=.435+.071*w;
            if(mat==-26){
                vec2 rel=world.xz-vec2(118.,-18.);
                float line=atan(rel.x,rel.y)*160.;
                float aa=max(fwidth(line),.001);
                float flute=.5-abs(fract(line)-.5);
                float k=mix(smoothstep(.067-aa*.43,.14+aa*.43,flute),.78,smoothstep(.14,.85,aa));
                color*=.31+.69*k;
                rough=.56;
            }
        }
        if(mat==-18){
            vec2 u=world.xz*.83333;
            vec2 d=.5-abs(fract(u)-.5);
            vec2 a=max(fwidth(u),vec2(.00005));
            float seam=max((1.-smoothstep(.00075-.39*a.x,.0018+.45*a.x,d.x))*min(1.,.003/a.x),
                           (1.-smoothstep(.00075-.39*a.y,.0018+.45*a.y,d.y))*min(1.,.003/a.y));
            vec3 speck=texture(albedo_maps,vec3(u*.68,9.)).rgb;
            color*=.846+(.84*speck)+hash(floor(u))*.047;
            color*=1.-seam*.51;
            rough=.316+speck.r*.32+seam*.33;
            if(abs(world.y-.124)<.009 && length(world.xz-vec2(118.,-18.))<17.03){
                vec2 delta=world.xz-vec2(118.,-18.);
                float r=length(delta);
                float line=abs(fract((r-4.11)/2.13+.5)-.5)*2.13;
                float aa=clamp(fwidth(r),.002,.087);
                float inlay=1.-smoothstep(.108-aa,.115+aa,line);
                float disk=1.-smoothstep(2.79-aa,2.796+aa,r);
                float rim=1.-smoothstep(.018-aa,.023+aa,min(abs(r-1.65),abs(r-1.25)));
                vec3 slate=texture(albedo_maps,vec3(UV/4.1,17.)).rgb;
                vec3 base=mix(vec3(.064,.056,.052),vec3(.486,.455,.417),max(inlay,disk));
                base=mix(base,vec3(.149,.095,.051),rim);
                color=(base*(.59+2.72*speck+.49*slate))*(1.-.28*seam);
                rough=.184+speck.r*.212+.19*seam;
            }
        }
        if(mat==-19){
            vec2 q=world.xz*vec2(.83333,1.66667);
            vec2 d=abs(fract(q)-.5);
            vec2 a=fwidth(q);
            vec2 edge=smoothstep(.496-a*.4,.5+a*.41,d)*min(vec2(1.),.012/max(a,vec2(.0001)));
            float line=max(edge.x,edge.y);
            float grain=texture(albedo_maps,vec3(q*.61,16.)).r;
            color*=.798+grain*.17+.033*hash(floor(q));
            color*=1.-.56*line;
            rough=.81;
        }
        if(mat==-21){
            vec2 q=world.xz/.61;
            float id=hash(floor(q));
            vec3 grain=texture(albedo_maps,vec3(q*.55,12.)).rgb;
            float rib=sin((id>.47?q.y:q.x)*387.)*(1.-smoothstep(.4,4.,length(VERTEX)));
            color*=.64+grain*1.27+.086*id+.081*rib;
            rough=.91;
        }
        if(mat==-22){
            vec2 q=vec2((mod(UV.x+.316,.94))/.632,fract(UV.y/.361));
            float bands=step(.76,fract(UV.y*41.))*step(.53,hash(vec2(floor(UV.y*41.),0.)));
            float edge=step(.22,q.x)*step(q.x,.81)*step(.21,q.y)*step(q.y,.78);
            color=mix(color,vec3(.35,.53,.68),edge*.84)+bands*vec3(.24)*edge;
            EMISSION=color*.9;
            rough=.21;
        }
        if(mat==-17){
            vec2 st=UV;
            float seed=UV2.y;
            float u=st.x*(21.+floor(hash(vec2(seed,.73))*11.));
            float id=floor(u);
            float t=fract(u);
            float r=hash(vec2(id,seed));
            float k=hash(vec2(seed,id+11.));
            vec3 paper=mix(vec3(.06,.117,.104),vec3(.25,.082,.054),smoothstep(.31,.53,r));
            if(r>.83)paper=vec3(.058,.096,.164);
            if(r<.23)paper=vec3(.61,.52,.36);
            if(k<.22)paper=mix(vec3(.33,.34,.28),vec3(.72,.66,.48),r);
            float v=st.y/(.84+.16*k);
            float groove=smoothstep(.0,.084,t)*(1.-smoothstep(.896,1.,t));
            float top=1.-smoothstep(.99,1.01,v);
            float ink=smoothstep(.095,.26,t)*(1.-smoothstep(.7,.85,t));
            float page=floor(v*16.);
            float textblock=step(.25,v)*step(v,.92)*step(.18,hash(vec2(id+seed,page)));
            float title=max(smoothstep(.23,.31,fract(v*16.))*(1.-smoothstep(.67,.82,fract(v*16.)))*textblock,
                        smoothstep(.035,.04,v)*(1.-smoothstep(.162,.17,v)));
            color=(.71+.38*r)*mix(paper,vec3(.93,.86,.659),.74*ink*title*(1.-smoothstep(4.,18.,length(VERTEX))));
            color*=.24+groove*.76;
            if(top<.5)color=vec3(.04,.032,.027);
            color*=.51+.68*smoothstep(.0,.57,v)*(1.-smoothstep(.82,1.,v));
            rough=.57;
        }
        if(mat==-14){
            if(abs(fract(UV.x)-.5)>.102 || length(VERTEX)>150.)discard;
            metallic=.51;
        }
        if(mat==-8){
            vec2 q=abs(fract(UV)-.5);
            vec2 fw=min(vec2(.5),max(fwidth(UV),vec2(.012)));
            float a=max(smoothstep(.463-fw.x*.36,.5,q.x),smoothstep(.463-fw.y*.36,.5,q.y));
            if(a<.53 || length(VERTEX)>88.)discard;
            metallic=.35;
        }
    }
    bool library=world.x>84.0 && world.x<153. && world.z>-68. && world.z<32.;
    bool inside = library && (world.y<26.03 || abs(world.x-118.)>23.33 || abs(world.z+18.)>27.) && world.y<31.18;
    inside=inside||(world.x>244.5&&world.x<299.5&&world.z>274.0&&world.z<356.0&&world.y<15.35);
    if(library && inside){
        float idx=world.y<-.19?(world.y<-4.89?0.:1.):(world.y<5.09?2.:clamp(floor((world.y-5.115)/5.12)+3.,3.,7.));
        float floor_y=idx<1.?-9.08:(idx<2.?-4.48:(idx<3.?.124:5.60+(idx-3.)*5.12));
        vec2 cell=vec2(mod(idx,4.),floor(idx*.25));
        vec2 atlas=(cell+vec2(.5)+(world.xz-vec2(118.,-18.))/vec2(80.,112.))/vec2(4.,2.);
        vec3 shade=texture(library_ao,atlas).rgb;
        float vertical=max(0.,world.y-floor_y);
        float ground=1.-smoothstep(.015,.99,vertical);
        float cover=clamp((1.-shade.r)*ground*.88+(1.-shade.b)*.26,.0,.72);
        if(mat==-19)cover=0.;
        color*=(1.-cover)*(.88+shade.g*.32);
        ao*=1.-cover*.89;
        if(idx==1. && n_world.y>.82 && vertical<.091)rough=.29;
        if(mat!=-4 && mat!=-5 && mat!=-22){
            EMISSION+=color*(vec3(.287,.234,.168)*(.44+.34*darkness)+(1.-darkness)*vec3(.21,.242,.27)*shade.g);
        }
        if(mat==11){
            color=mix(color,sqrt(max(vec3(0.),color))*vec3(.81,.733,.637),.37);
            rough=max(.318,rough*.77);
        }
    }
    vec2 room_dist=room_xz.zw-abs(world.xz-room_xz.xy);
    if(min(room_dist.x,room_dist.y)>.0 && world.y<floor_top-.027){
        inside=true;
        if(mat!=-4&&mat!=-22&&mat!=-5)EMISSION+=color*vec3(.162,.148,.136)*(.411+darkness*.523);
    }
    float wet = inside?0.:wetness*absorb;
    if(inside)puddle=0.;
    color *= 1.-.34*wet;
    rough = mix(rough,.21,wet*.68);
    rough = mix(rough,.065,puddle);
    if (snowfall>.001 && !inside && world.y> -0.01){
        float coverage = smoothstep(.4,.85,n_world.y)*snowfall*(mat==2?.35:1.);
        color=mix(color,vec3(.79,.85,.91),coverage);
        rough=mix(rough,.80,coverage);
    }
    if(world.y<8. && !inside){
        float baked=texture(ground_ao,world.xz/1024.+.5).r;
        float visibility=mix(1.,baked,1.-smoothstep(.08,3.1,world.y));
        ao*=visibility;
        color*=mix(.51,1.,visibility);
    }
    if(world.y<-.20 && world.y> -7.3 && abs(world.x)<63. && world.z> -76. && world.z<147.){
        vec2 p=world.xz*3.87+world.y*vec2(.87,1.24);
        p+=.51*sin(p.yx*.87+TIME*.81)+.18*sin(p.xy*2.66+TIME*.71);
        vec2 st=p+.53*vec2(sin(p.y*1.23+.93*TIME),cos(p.x*1.14-TIME*.76));
        vec3 light=vec3(cos(st.x+TIME*.74),sin(st.y+TIME*.37),cos(dot(st,vec2(.89,.68))-TIME*.69));
        float arcs=abs(dot(light,vec3(.75,1.,.86)));
        float spark=pow(1.-smoothstep(.0,.245,arcs),3.);
        float shimmer=(.37+.91*noise(p*.11))*spark+.14*(.5+.5*sin(st.x+st.y+TIME));
        float day=1.-darkness*.84;
        color*=vec3(.58,.92,.91)*(.92+.48*day);
        if(mat!=-4){
            EMISSION+=color*vec3(.39,.85,.94)*(.28+shimmer)*day;
            rough=.53;
        }
        if(mat==-16) BACKLIGHT=color*.32;
    }
    ALBEDO = color;
    AO=ao;
    ROUGHNESS=rough;
    METALLIC=metallic;
    SPECULAR=.42;
}

