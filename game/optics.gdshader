shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
#include "res://color.gdshaderinc"
uniform sampler2D frame : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_buffer : hint_depth_texture, filter_nearest, repeat_disable;
uniform float interior=0.;
uniform float travel=0.;
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
float zview(vec2 coord, mat4 inv){
    float d=textureLod(depth_buffer,coord,0.).r;
    if(OUTPUT_IS_SRGB)d=d*2.-1.;
    return 1./max(.0001,inv[2][3]*d+inv[3][3]);
}
void fragment(){
    vec2 uv=SCREEN_UV;
    vec2 px=1./VIEWPORT_SIZE;
    vec3 col=textureLod(frame,uv,0.).rgb;
    float z=zview(uv,INV_PROJECTION_MATRIX);
    vec3 blur=textureLod(frame,uv,1.5).rgb;
    vec3 spread=textureLod(frame,uv,3.25).rgb;
    vec3 soft=textureLod(frame,uv,5.25).rgb;
    float obstruction=0.;
    float divot=0.;
    if(interior>.001 && z<12.){
        float r=clamp(.038*PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y/max(z,.22),4.,70.);
        vec2 dir=vec2(.788,.615);
        for(int i=0;i<10;i++){
            dir=mat2(vec2(-.737,.676),vec2(-.676,-.737))*dir;
            vec2 step_uv=px*dir*(.08+.091*float(i))*r;
            float a=z-zview(uv+step_uv,INV_PROJECTION_MATRIX);
            float b=z-zview(uv-step_uv,INV_PROJECTION_MATRIX);
            float near_scale=.0028+.0045*float(i);
            float shade_a=smoothstep(.001,near_scale,a)*(1.-smoothstep(.045,.218,abs(a)));
            float shade_b=smoothstep(.001,near_scale,b)*(1.-smoothstep(.045,.218,abs(b)));
            obstruction+=(shade_a+shade_b)*smoothstep(.0008,.018,a+b);
            divot+=clamp((a+b)*3.,-.05,.05)*(1.-smoothstep(.024,.174,max(abs(a),abs(b))));
        }
        col*=1.-interior*clamp(obstruction*.035+divot*.18,0.,.32);
    }
    // Lens response in linear light. Preserve the shape of the moonlit room
    // below the shoulder and retain local contrast in the hotspot.
    vec3 c=linear_color(col);
    vec3 local=linear_color(blur);
    vec3 halo=linear_color(spread);
    vec3 veil=linear_color(soft);
    c+=clamp(c-local,-.28*c,.32*c)*(.045+.04*travel);
    c+=interior*(.084*max(vec3(0.),halo-.040)+.094*max(vec3(0.),veil-.015));
    float luma=dot(c,vec3(.2126,.7152,.0722));
    c=mix(c,vec3(luma),.123*interior);
    // Recover detail from low light without washing out direct reflections.
    c*=1.+interior*(.31+1.12/(1.+11.*luma));
    // Gentle highlight compression. Keep warm and cool detail in the whites.
    vec3 excess=max(c-.31,vec3(0.));
    c=min(c,vec3(.31))+excess/(1.+1.18*excess);
    vec2 off=(uv-.5)*vec2(1.14,1.);
    c*=1.-travel*.32*smoothstep(.06,.64,dot(off,off));
    col=display_color(c);
    float grain=fract(52.982*fract(dot(FRAGCOORD.xy+fract(TIME)*3.71,vec2(.06711056,.00583715))));
    col+=(grain-.5)*(.003+.011*sqrt(max(.0,luma)))*interior;
    ALBEDO=display_output(col);
}
