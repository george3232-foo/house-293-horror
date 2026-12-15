// Compatibility samples image colors in display space and converts ALBEDO and
// EMISSION to linear lighting internally. Work in linear light between the two.
vec3 linear_color(vec3 c){
    return mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),step(vec3(.04045),c));
}
vec3 display_color(vec3 c){
    c=max(vec3(0.),c);
    return mix(c*12.92,1.055*pow(c,vec3(1./2.4))-.055,step(vec3(.0031308),c));
}
// Inverse of the near-black loss through Godot 4.7's GLES3 sRGB approximations.
// Applied to emitted/unshaded values only, never to reflectance or data maps.
vec3 display_output(vec3 c){
    c=max(c,vec3(0.));
    return c+.02565*exp(-c*(7.18+23.36*c));
}
