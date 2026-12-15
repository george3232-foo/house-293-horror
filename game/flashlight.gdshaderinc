// One reflector shared by the shadowed surfaces and the instanced leaves.
// Source.w is the active light energy. Axis.w converts a squared tangent to a beam radius².
global uniform vec4 torch_source;
global uniform vec4 torch_axis;

float beam_radius_squared(vec3 point){
    vec3 ray=point-torch_source.xyz;
    float depth=dot(ray,torch_axis.xyz);
    vec3 side=ray-depth*torch_axis.xyz;
    return depth>0.0 ? dot(side,side)*torch_axis.w/max(depth*depth,.00001) : 16.;
}

float reflector(float r2){
    // A concentrated hotspot, the softer corona and the reflector's outer spill.
    return (.65*exp(-9.1*r2)+.35*exp(-2.45*r2))*(1.-smoothstep(.60,1.,r2));
}
