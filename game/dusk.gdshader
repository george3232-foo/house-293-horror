shader_type sky;
uniform sampler2D air : filter_linear_mipmap, repeat_enable;
uniform sampler2D horizon : filter_linear_mipmap, repeat_enable;
void sky(){
    vec3 d=EYEDIR;
    vec2 q=d.xz/max(.13,d.y+.085)*.28;
    float a=texture(air,q*.67).g*.68+texture(air,q*1.2).g*.22+texture(air,q*2.8).r*.1;
    float band=smoothstep(-.015,.31,d.y);
    vec3 color=mix(vec3(.30,.386,.421),vec3(.749,.808,.861),band)+.238*(a-.52);
    vec2 ht=vec2(atan(d.z,d.x)/6.2831853+.5,clamp(.686-d.y*1.89,.005,.993));
    vec4 ridge=texture(horizon,ht);
    float limit=1.-smoothstep(.248,.371,d.y);
    color=mix(color,ridge.rgb,ridge.a*limit);
    color=max(color*vec3(.315,.412,.542),vec3(.0));
    COLOR=color;
}
