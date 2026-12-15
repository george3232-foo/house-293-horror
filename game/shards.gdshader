shader_type spatial;
render_mode cull_disabled,depth_draw_always,ambient_light_disabled,specular_schlick_ggx;
#include "res://flashlight.gdshaderinc"
#include "res://color.gdshaderinc"

uniform sampler2D erosion : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 point;
varying vec3 face;
void vertex(){
    point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    face=mat3(MODEL_MATRIX)*NORMAL;
}
void fragment(){
    vec3 view=normalize(CAMERA_POSITION_WORLD-point);
    float facing=abs(dot(normalize(face),view));
    float grazing=pow(max(0.,1.-facing),3.);
    vec3 grime=texture(erosion,UV*vec2(2.73,1.7)+point.xz*.67).rgb;
    vec3 streak=texture(erosion,UV*vec2(9.,.93)+.51).rgb;
    float bloom=smoothstep(.24,.9,.46*grime.r+.31*grime.g+.41*streak.b);
    float film=clamp(.12+.69*bloom+.21*streak.r,0.,1.);
    float chip=smoothstep(.14,.62,COLOR.r);
    float range_m=length(point-CAMERA_POSITION_WORLD);
    float response=.036+.964*smoothstep(.1,1.395,range_m);
    float beam=torch_source.w>0. ? reflector(beam_radius_squared(point)) : 0.;
    // Dark backing seen in the cloudy plate glass. Its cut edges scatter light.
    vec3 glass=mix(vec3(.023,.046,.044),vec3(.102,.115,.103),film);
    // Deposits dull most of a fracture. Only clean facets catch a glint.
    float glint=smoothstep(.42,.79,grime.b*.53+streak.r*.56+.19*grazing);
    float edge=chip*(.24+.57*glint);
    vec3 scatter=vec3(.245,.323,.294)*(.42+.72*grime.g);
    vec3 base=mix(glass,scatter,edge)*(.61+.49*grime.b+.30*grazing);
    float opacity=clamp(.39+.39*film+.31*grazing+edge,0.,1.);
    ROUGHNESS=clamp(.16+.29*film+.16*chip,.16,.64);
    SPECULAR=.23;
    if(COLOR.b>.8){
        base=vec3(.245,.212,.172)*(.34+.81*grime.r);
        opacity=.13+.28*grime.g;
        ROUGHNESS=.87;
        SPECULAR=.054;
    }else if(COLOR.r>.86){
        // The ripped substrate is paler than the remains of the lacquer.
        float fibre=texture(erosion,UV*vec2(1.04,23.)).b;
        base=mix(vec3(.048,.021,.010),vec3(.142,.085,.041),.64*COLOR.g+.39*bloom)*(.36+1.09*fibre);
        opacity=1.;
        ROUGHNESS=.87;
        SPECULAR=.069;
    }
    if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
    SPECULAR*=response*sqrt(beam);
    ALPHA=opacity;
    vec3 indirect=base*vec3(.014,.022,.036)*(.59+.81*grazing+.77*chip);
    indirect+=(base+.018)*vec3(1.,.906,.787)*beam*.093/(1.+.115*range_m*range_m);
    vec3 diffuse=base*response*beam;
    ALBEDO=OUTPUT_IS_SRGB ? display_color(diffuse) : diffuse;
    EMISSION=OUTPUT_IS_SRGB ? display_output(display_color(indirect)) : indirect;
}
