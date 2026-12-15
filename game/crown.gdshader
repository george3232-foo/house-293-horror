shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://flashlight.gdshaderinc"
#include "res://color.gdshaderinc"
uniform int type;
uniform float gain=1.;
uniform float wind=1.;
uniform sampler2D light : filter_linear_mipmap,repeat_disable;
uniform sampler2D depth_map : filter_nearest,repeat_disable;
uniform vec4 cu;
uniform vec4 cv;
uniform vec4 cd;
uniform vec3 origin;
uniform vec4 eu[26];
uniform vec4 ev[26];
uniform vec4 ed[26];
uniform vec4 ec[26];
uniform ivec2 selected;
uniform sampler2DArray near_light : filter_linear_mipmap,repeat_disable;
uniform sampler2DArray near_depth : filter_nearest,repeat_disable;
uniform float beam=0.;

varying vec3 wpos;
varying vec3 leaf_colour;
varying float vein;
vec3 linear_rgb(vec3 c){
    if(OUTPUT_IS_SRGB){return display_output(c);}
    return mix(c/12.92,pow((c+0.055)/1.055,vec3(2.4)),step(vec3(.04045),c));
}
void vertex(){
    vec3 base=MODEL_MATRIX[3].xyz;
    float phase=TIME*.98+base.x*.71+base.z*.55;
    float motion=sin(phase)*.38+sin(phase*1.713+base.z)*.28+sin(.62*phase+base.y)*.34;
    float travel=(type==1?.024*UV.x*UV.x:((type==2 || type==3)?.018*length(VERTEX):(type==4?.003*UV.x:0.)));
    VERTEX.x+=motion*travel*wind;
    wpos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 n=normalize(mat3(MODEL_MATRIX)*NORMAL);
    vec3 L=normalize(vec3(.62,.91,.41));
    float d=dot(n,L);
    float variance=.68+.46*abs(d)+.27*max(0.,d);
    vec3 I=clamp(INSTANCE_CUSTOM.rgb,vec3(.002),vec3(.58));
    if(any(isnan(I)) || any(isinf(I)))I=vec3(.076,.132,.081);
    vec3 a=COLOR.rgb;
    float avg=dot(a,vec3(.24,.7,.06));
    vec3 hue=a/max(avg,.035);
    vec3 branch=mix(vec3(1.),hue,.38);
    float ratio=(type==1?3.8:(type==2?3.3:(type==3?2.35:(type==4?2.8:2.15))));
    leaf_colour=I*mix(vec3(1.),branch,.71)*variance*clamp(ratio*avg,.21,2.35);
    if(type==2){
        float glint=pow(max(0.,dot(reflect(-L,n),normalize(CAMERA_POSITION_WORLD-wpos))),16.);
        leaf_colour+=vec3(.14,.221,.28)*glint*(.42+INSTANCE_CUSTOM.a);
    }
    if(type==1){leaf_colour*=vec3(1.33,1.274,1.245);}
    if(type==2){leaf_colour*=vec3(.748,.648,.827);}
    if(type==3){leaf_colour*=vec3(.91,.85,.824);}
    if(type==0){leaf_colour*=vec3(.72,.77,.87);}
    vein=UV.x;
}
void fragment(){
    if(wpos.y>-.04 && wpos.y<5.69 && wpos.x> -9.81 && wpos.x<-.12 && wpos.z> -6.07 && (wpos.z<-.12 || (wpos.x< -6.48 && wpos.z<2.81))){discard;}
    float range=distance(wpos,CAMERA_POSITION_WORLD);
    if(type==2 && range<.29){discard;}
    vec3 c=leaf_colour*gain;
    vec4 p=vec4(wpos,1.);float z=dot(cd,p);
    vec2 uv=vec2(dot(cu,p),dot(cv,p))/max(.01,z);
    if(min(uv.x,uv.y)>.0 && max(uv.x,uv.y)<1. && z>.05){
        float dist=z;
        float delta=abs(textureLod(depth_map,uv,0.).r-dist);
        float valid=1.-smoothstep(.016,.034+z*.0038,delta);
        float blend=1.-smoothstep(.28,10.,length(CAMERA_POSITION_WORLD-origin));
        vec3 sample_col=textureLod(light,uv,0.).rgb;
        if(type!=3 && sample_col.g>.58){valid*=.052;}
        c=mix(c,sample_col,valid*(.25+.71*blend));
    }
    vec3 look=normalize(CAMERA_POSITION_WORLD-wpos);

    float roam=smoothstep(.65,8.,length(CAMERA_POSITION_WORLD-origin));
    if (roam>.01){
        vec3 cast=vec3(0.);float weights=0.;
        for (int j=0;j<2;j++){
            int k=selected[j];
            vec3 q=vec3(dot(eu[k],p),dot(ev[k],p),dot(ed[k],p));
            vec2 tc=q.xy/max(.002,q.z);
            float edge=min(min(tc.x,tc.y),min(1.-tc.x,1.-tc.y));
            if(edge>.001 && q.z>.1){
                float d=textureLod(near_depth,vec3(tc,float(k)),0.).r;
                float ok=1.-smoothstep(.013,.046+q.z*.004,abs(q.z-d));
                if(ok>0.){
                    vec3 sample_col=textureLod(near_light,vec3(tc,float(k)),.28).rgb;
                    float facing=dot(look,normalize(ec[k].xyz-wpos));
                    float w=ok*smoothstep(-.42,.93,facing)*smoothstep(.003,.061,edge);
                    w*=1.-smoothstep(.41,.681,sample_col.g);
                    cast+=sample_col*w;weights+=w;
                }
            }
        }
        c=mix(c,cast/max(.001,weights),.86*roam*min(1.,weights));
    }
    if(type==4){c*=.84+.18*smoothstep(.1,.5,vein);}
    c=mix(c,vec3(.143,.187,.224),.42*smoothstep(18.,37.,range));
    float luma=dot(c,vec3(.224,.685,.091));
    vec3 night=mix(c,vec3(luma),.22)*vec3(.418,.555,.696);
    // The mobile path evaluates the flashlight on the leaves with a local falloff.
    if(beam>0.){
        float r2=beam_radius_squared(wpos);
        float f=reflector(r2);
        float diffuse=clamp(.16+luma*2.18,.13,.71);
        vec3 flash=diffuse*mix(vec3(.49,.51,.38),c*1.67,.61);
        float fade=1.-smoothstep(8.,16.,range);
        night=display_color(linear_color(night)+flash*(f*beam*fade*1.28/(1.+.65*range*range)));
    }
    if(any(isnan(night)) || any(isinf(night)))night=vec3(.024,.046,.039);
    ALBEDO=linear_rgb(clamp(night,vec3(.001),vec3(.92)));
}
