shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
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
        col*=1.-interior*clamp(obstruction*.076+divot*.37,0.,.59);
    }
    float contrast=dot(col,vec3(.23,.68,.09));
    col+=clamp(col-blur,-.15*col,.24*col)*(.09+.25*travel);
    col+=interior*(.19*max(vec3(0),soft-.05)+.113*max(vec3(0),spread-.16));
    col=mix(col,vec3(contrast),.16*interior);
    col=col/(vec3(1.)+.48*max(col-.14,vec3(0.)));
    vec2 off=(uv-.5)*vec2(1.14,1.);
    col*=1.-travel*.28*smoothstep(.045,.64,dot(off,off));
    float grain=fract(52.982*fract(dot(FRAGCOORD.xy+fract(TIME)*3.71,vec2(.06711056,.00583715))));
    col+=(grain-.5)*.017*sqrt(max(vec3(.0002),col))*interior;
    if(OUTPUT_IS_SRGB){
        col=max(col,vec3(0.));
        col=mix(col,pow(col,vec3(.776)),interior);
    }
    ALBEDO=max(col,vec3(.0));
}
