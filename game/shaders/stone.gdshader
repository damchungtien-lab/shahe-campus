shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2DArray albedo_maps : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_maps : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_ao : filter_linear, repeat_disable;
uniform bool diving=false;
uniform float wetness = 0.;
uniform float winter=0.;
uniform float rainfall = 0.;
uniform float darkness = 0.;
uniform float snowfall = 0.;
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
    if(UV2.x< -15.5){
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
            EMISSION=color*((mat==-4?.47:.01)+darkness*(mat==-4?2.1:4.6));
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
    bool inside = world.x>84.0 && world.x<153. && world.z>-66. && world.z<30. && world.y<5.8;
    inside=inside||(world.x>244.5&&world.x<299.5&&world.z>274.0&&world.z<356.0&&world.y<15.35);
    float wet = inside?0.:wetness*absorb;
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

