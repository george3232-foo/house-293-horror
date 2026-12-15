shader_type spatial;
render_mode ambient_light_disabled,cull_disabled,depth_draw_opaque,fog_disabled;
#include "res://flashlight.gdshaderinc"
#include "res://color.gdshaderinc"
// Radiance in the artist's display space. The light field has one rigid camera per capture.
uniform sampler2DArray radiance : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray distance_atlas : filter_nearest, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D paint : filter_linear_mipmap, repeat_disable;
uniform sampler2D bark : filter_linear_mipmap, repeat_enable;
uniform sampler2D carton : filter_linear_mipmap, repeat_disable;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
uniform sampler2D duff : filter_linear_mipmap, repeat_enable;
uniform sampler2D scree : filter_linear_mipmap, repeat_enable;
uniform sampler2D ambient : filter_linear_mipmap, repeat_disable;
uniform vec4 cu[26];
uniform vec4 cv[26];
uniform vec4 cd[26];
uniform vec4 center[26];
uniform ivec4 maps;
uniform int type = 0;

uniform float light_gain = 1.0;

uniform bool reference_only = false;
uniform bool inspection = false;
uniform vec4 ring = vec4(0.0);
varying vec3 world;
varying vec3 wn;
varying vec3 tint;
varying flat int surface;
vec3 linear_rgb(vec3 c){
    if(OUTPUT_IS_SRGB){return display_output(c);}
    return mix(c/12.92, pow(max((c+0.055)/1.055,vec3(.000001)),vec3(2.4)),step(vec3(.04045),c));
}
void vertex(){
    world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    wn=mat3(MODEL_MATRIX)*NORMAL;
    tint=COLOR.rgb;
    surface=int(floor(255.0*COLOR.a+.5));
}
// Bias toward high spatial resolution for close inspections. Reject occluded samples.
vec4 irradiance(int layer,vec3 N,vec3 eye,vec3 v,float dist,float reach,float street_weight){
    vec4 pos=vec4(world,1.);
    float z=dot(cd[layer],pos);
    vec2 uv=vec2(dot(cu[layer],pos),dot(cv[layer],pos))/max(z,.03);
    vec2 edge=min(uv,1.-uv);
    float inner=min(edge.x,edge.y);
    if(z<.06 || inner<.0001){return vec4(0.);}
    vec3 ray=center[layer].xyz-world;
    float r=length(ray);ray/=max(.0001,r);
    float incidence=abs(dot(ray,N));
    float d=textureLod(distance_atlas,vec3(uv,float(layer)),0.).r;
    float delta=abs(d-z);
    float px=r/center[layer].w;
    float tol=clamp(px*(1.95+1./max(.14,incidence)),.006,.108);
    if(type==3 || type==5){tol*=1.34;}
    float accept=1.-smoothstep(.32,1.,delta/tol);
    if(accept<=0.){return vec4(0.);}
    float facing=smoothstep(-.30,.92,dot(ray,v));
    float perspective=clamp(dist/r*center[layer].w/900.,.18,3.);
    float w=(.22+.78*incidence)*(.155+.845*facing)*perspective*accept;
    w*=smoothstep(.0,.024,inner);
    if(layer==0){w*=street_weight;}else{w*=reach;}
    float lod=clamp(log2(max(.01,perspective))-.88,0.,3.2);
    if(layer==0){lod=0.;}
    vec3 color=textureLod(radiance,vec3(uv,float(layer)),lod).rgb;
    return vec4(color*w,w);
}
void fragment(){
    vec3 eye=CAMERA_POSITION_WORLD;
    if((type==3 || type==5) && world.y>.14 && world.y<5.73 && world.x> -9.754 && world.x<-.12 && world.z> -5.99 && (world.z<-.18 || (world.x< -6.55 && world.z<2.74))){discard;}
    vec3 v=eye-world;
    float dist=length(v);v/=max(.001,dist);
    vec3 normal=normalize(wn);
    vec3 ng=normalize(cross(dFdx(world),dFdy(world)));
    vec3 N=normalize(mix(ng*sign(dot(ng,normal)),normal,.38));
    vec2 planar=abs(N.y)>.58?world.xz:(abs(N.x)>.65?world.zy:world.xy);
    vec3 noise=texture(grain,planar*.436).rgb;
    vec3 col=tint*(.712+.583*noise.r);
    if(surface==1){
        vec3 w=texture(paint,UV).rgb;
        float chips=texture(weather,planar*vec2(.48,1.12)).r;
        col*=mix(.33,1.21,smoothstep(.19,.56,chips+.065*w.r))*mix(.74,1.,w.g);
    }else if(surface==3){
        col*=clamp(texture(bark,UV*1.32).rgb*2.9,vec3(.39),vec3(1.78));
    }else if(surface==4){col=mix(col,texture(carton,UV).rgb*vec3(.269,.352,.357),.84);}
    else if(surface==10 || surface==12){col*=.46+texture(weather,planar.yx*vec2(.45,.84)).r*.98;}
    else if(surface==11){col=vec3(.035,.032,.027);}
    else if(surface==8){col=vec3(.053,.079,.091)*(.78+noise.r*.45);}
    else if(surface==7){col=vec3(.041,.072,.095)*(.69+.65*noise.r);}
    if(type==1 || type==2){
        vec3 ground=texture(grain,world.xz*.29).rgb;
        float pool=smoothstep(.43,.578,ground.g*.75+.25*noise.g);
        if(type==1){col=vec3(.09,.123,.15)*(.576+ground.r*.85+pool*.22);}
        else{col=vec3(.086,.081,.053)*(.47+ground.r*.92+noise.b*.27);}
    }
    vec2 terrain_uv=(world.xz+vec2(20.,12.))/36.;
    float contact=texture(ambient,terrain_uv).r;
    vec3 bed=texture(scree,world.xz*.198).rgb;
    vec3 forest=texture(duff,world.xz*.402).rgb;
    if(type==2){
        float alt=texture(grain,world.xz*.174).g;
        vec3 patch=mix(bed,forest,smoothstep(.32,.72,alt));
        float zone=1.-smoothstep(6.9,9.1,world.z-.106*world.x);
        float hillside=smoothstep(18.,21.,world.z-.106*world.x);
        vec3 outside=patch*vec3(.21,.289,.213)*(.62+.29*noise.r+.37*noise.g);
        outside*=.94-.42*contact;
        outside*=1.-.37*hillside;
        col=mix(col,outside,.92);
    }
    float street_distance=length(eye-center[0].xyz);
    float lock=1.-smoothstep(.25,7.25,street_distance);
    vec4 acc=irradiance(0,N,eye,v,dist,1.,.32+lock*31.);
    if(acc.a<4. || lock<.76){
        for(int i=0;i<4;i++){
            int layer=maps[i];
            if(layer>0){acc+=irradiance(layer,N,eye,v,dist,1.-.91*lock,1.);}
        }
    }
    float weight=acc.a;
    vec3 bake=acc.rgb/max(.000001,weight);
    float coverage=smoothstep(.002,.073,weight);
    float micro=1.+(.15+.17*float(surface==1 || surface==10))*(noise.b-.5)*(1.-smoothstep(.75,6.,dist));
    vec3 result=mix(col,bake*micro,coverage);
    if(type==1){
        vec3 dirt=texture(grain,world.xz*.29).rgb;
        float mask=smoothstep(.422,.685,dirt.g*.78+.22*noise.g);
        vec3 refl=reflect(-v,normalize(vec3(.042*(noise.r-.5),1.,.083+.071*(dirt.b-.5))));
        float fres=pow(max(.01,1.-abs(dot(v,vec3(0.,.995,.1)))),3.72);
        float sky=texture(grain,refl.xz*.41/max(.055,abs(refl.y))+.08*world.xz).g;
        float rr=distance(world.xz,ring.xy);
        float wave=sin(101.*rr-13.*ring.z)*exp(-abs(rr-ring.z*.29)*23.)*clamp(1.-ring.z,0.,1.)*ring.w;
        result+=vec3(.083,.115,.136)*mask*(.4+sky)*(fres*(1.-.83*lock)+.36*wave);
    }
    if(surface==8){result+=vec3(.035,.051,.064)*pow(1.-abs(dot(N,v)),2.)*(1.-lock);}
    if(type==2){result=mix(result,col,smoothstep(16.,20.,world.z-.106*world.x)*.94);}
    if(type==1){result*=(1.-.32*contact*(1.-lock));}
    if(type==3){result=mix(result,vec3(.089,.135,.154),smoothstep(15.,38.,dist)*.56);}
    // Gentle cool skylight in the north and west shadow of the building.
    float shade=max(smoothstep(9.72,10.68,-eye.x),smoothstep(5.3,7.6,-eye.z));
    if(type==6){
        float light=clamp(22.*dot(result,vec3(.23,.69,.08)),0.,1.);
        vec3 bounce=min(col,vec3(.30))*vec3(.41,.515,.59)*(.65+.4*noise.r);
        result+=shade*(bounce*(1.-.67*light)+vec3(.012,.021,.024));
    }
    // Retain the street exposure. Recover flaked fibres, diffuse dirt and shallow wet sheen on approach.
    float near_mix=(1.-lock)*(1.-smoothstep(1.8,9.,dist));
    if(near_mix>.001){
        vec3 pat=texture(weather,planar*vec2(.712,1.133)).rgb;
        vec3 fleck=texture(grain,planar*3.68).rgb;
        if(surface==1 || surface==10 || surface==12){
            float peel=texture(weather,planar.yx*vec2(.74,.52)).r;
            float wear=smoothstep(.04,.35,peel)*smoothstep(.06,.76,pat.r);
            float mark=max(.0,.47-abs(.31-peel)*2.58);
            result*=1.+near_mix*(.29*(pat.r-.47)+.175*(fleck.r-.44)+.19*(wear-.5));
            result+=near_mix*(vec3(.055,.051,.039)*mark+vec3(.019,.023,.022)*wear*pow(1.-abs(dot(N,v)),3.));
        }
        if(type==4 || type==1 || type==2 || surface==3){
            vec3 moss=texture(duff,planar*.573).rgb;
            result*=1.+near_mix*clamp(.38*(fleck.b-.52)+.33*(pat.r-.5)+.18*(moss.g-.39),-.31,.31);
            if(type==4)result+=near_mix*vec3(.043,.057,.071)*pow(1.-abs(dot(N,v)),3.)*smoothstep(.24,.67,pat.r);
        }
    }
    if(surface==1 && type==6){
        float course=fract((world.y+.10)/.12);
        float grime=texture(weather,planar.yx*vec2(.522,.36)).r;
        float lip=mix(.48,1.,smoothstep(.001,.103,course));
        float chip=smoothstep(.25,.54,grime*.7+.36*noise.g);
        result=mix(result,vec3(.074,.117,.137)*(.67+chip*.97),.44)*lip;
    }
    if(surface==7){
        float reflection=.47+.63*noise.g+.17*pow(max(.0,1.-abs(dot(N,v))),2.);
        result=vec3(.073,.119,.139)*reflection;
    }
    if(distance(world,vec3(-8.15,4.05,2.885))<.747 && result.r>result.b*1.09){
        result=min(result.g, .15)*vec3(.62,.83,1.);
    }
    if(inspection){result=vec3(.13,.23,.32)*coverage+vec3(.66,.06,.04)*(1.-coverage);}
    if(reference_only){result=col;}
    float y=dot(result,vec3(.231,.692,.077));
    result=mix(result,vec3(y),.21);
    vec3 moon=result*vec3(.438,.584,.728);
    EMISSION=linear_rgb(clamp(moon*light_gain,vec3(.0),vec3(1.0)));
    vec3 lambert=mix(max(col,vec3(.021)),result,.74);
    float response=.027+.973*smoothstep(.18,1.65,dist);
    ALBEDO=clamp(pow(lambert,vec3(1.37))*1.32,.009,.57)*response;
    ROUGHNESS=(type==1 || surface==8 || surface==7)?.39:.8;
    SPECULAR=((type==1 || surface==8 || surface==7)?.36:.18)*response;
    if(torch_source.w>0.){
        float profile=reflector(beam_radius_squared(world));
        ALBEDO*=profile;
        if(OUTPUT_IS_SRGB)ALBEDO=display_color(ALBEDO);
        SPECULAR*=sqrt(profile);
    }
}