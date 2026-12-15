shader_type spatial;
render_mode cull_disabled,ambient_light_disabled,specular_schlick_ggx;
#include "res://flashlight.gdshaderinc"
#include "res://color.gdshaderinc"
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D slope : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D reflection : filter_linear, repeat_disable;
uniform bool polished=false;
uniform sampler2D patina : filter_linear_mipmap, repeat_enable;
uniform sampler2D ingress : filter_linear_mipmap, repeat_disable;
uniform sampler2D erosion : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool textiles;
uniform bool evidence;
uniform bool relic;
uniform bool touched;
uniform bool furnishing;
uniform bool almirah;
uniform bool inner_door;
uniform sampler2D marks : filter_linear_mipmap, repeat_disable;
uniform bool joinery;
uniform bool enamel;
uniform bool plaster;
uniform bool flooring;
// The bake stores each mesh relative to its authored origin. Keep weathering in
// that rest frame even when an inspection viewport recentres and spins a copy.
uniform vec3 rest_origin=vec3(0.);
varying vec3 rest_normal;
varying vec3 world_pos;
varying vec3 wn;
varying float cavity;
uniform bool mapped=false;
uniform int kind=0;
uniform float energy=1.;
varying vec3 lit;
varying vec3 tint;
varying vec3 pos;
float noise(vec2 uv){return fract(52.982*fract(dot(uv,vec2(.06711056,.00583715))));}
void vertex(){
    lit=COLOR.rgb*COLOR.rgb*2.;
    tint=CUSTOM0.rgb;
    wn=normalize(mat3(MODEL_MATRIX)*NORMAL);
    cavity=COLOR.a;
    pos=VERTEX+rest_origin;
    rest_normal=NORMAL;
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec3 paint_color=texture(paint,UV).rgb;
    if(OUTPUT_IS_SRGB)paint_color=linear_color(paint_color);
    vec3 col=paint_color*pow(max(vec3(.01),tint),vec3(1.8));
    vec3 orm=texture(arm,UV).rgb;
    float ao=mix(.38,1.,orm.r);
    vec3 grain=texture(slope,UV).rgb;
    float facing=clamp(abs(dot(NORMAL,VIEW)),0.,1.);
    vec3 n=normalize(rest_normal+vec3(.0001));
    vec3 eye=normalize(CAMERA_POSITION_WORLD-world_pos);
    vec2 planar=abs(n.y)>.67?pos.xz:(abs(n.z)>.61?pos.xy:pos.zy);
    vec3 stain=texture(patina,planar*vec2(.41,.293)).rgb;
    vec3 flake=texture(patina,planar*vec2(1.84,2.18)).rgb;
    vec3 rub=texture(patina,planar*vec2(3.64,.538)).rgb;
    float y=pos.y<2.82?pos.y:pos.y-2.85;
    float edge=pow(clamp(1.-y*.92,0.,1.),1.45);
    vec3 base=col*ao;
    if(joinery){
        base=col*mix(.67,1.,ao)*1.82;
        base=mix(base,vec3(.26,.24,.18),.29*smoothstep(.678,.77,rub.g+.41*(flake.r-.42)));
    }
    if(polished){
        float pat=clamp(.81+col.g*.4-.47*smoothstep(.57,.82,stain.r+.21*flake.b),.22,1.);
        base=pow(tint,vec3(1.81))*pat;
        if(!enamel)base*=vec3(.62,.59,.54);
    }
    if(plaster || joinery || flooring){
        float damp=smoothstep(.48,.85,stain.r+.27*(rub.g-.51)+.37*(flake.g-.57)+edge*.13);
        base*=mix(vec3(1.),vec3(.44,.492,.4),damp);
        base*=.73+.47*flake.b+.2*(rub.g-.5);
    }
    if(plaster){
        float worn_edge=smoothstep(.245,.315,(.452-stain.b)+.51*(flake.r-.39)+.26*(rub.r-.5));
        base=mix(base,vec3(.138,.116,.081)*(.37+.87*flake.g),.79*worn_edge);
    }
    // Wall stains, dark fasteners and settled deposits share the same two-storey moisture field.
    vec2 plan=(pos.xz+vec2(10.,6.5))*.1;
    plan.y=plan.y*.5+.5*step(2.838,pos.y);
    vec3 seep=texture(ingress,plan).rgb;
    vec3 veins=texture(erosion,planar*vec2(.72,.81)+vec2(.39,.026)).rgb;
    vec3 detail=texture(erosion,planar*vec2(1.62,1.46)).rgb;
    vec3 streak=texture(erosion,planar*vec2(2.42,.167)+vec2(.01,.19)).rgb;
    float floor_h=pos.y-2.85*step(2.838,pos.y);
    float up=smoothstep(.39,.97,n.y);
    float is_wall=1.-smoothstep(.56,.84,abs(n.y));
    float scale=seep.r;
    float rough=.49*(veins.r-.44)+.36*(detail.b-.51)+.28*(flake.g-.51);
    float wetline=floor_h-.072-.37*scale-.11*veins.b-.161*rough;
    float rise=1.-smoothstep(-.059,.02,wetline);
    float tide=(1.-smoothstep(.008,.042,abs(wetline)))*(.27+.73*scale);
    float wash=scale*.78+.13-.115*sin(floor_h*1.93)+rough+is_wall*(.34*(streak.r-.48)+.33*(streak.b-.46));
    float film=smoothstep(.395,.794,wash+.19*rise);
    float pool=smoothstep(.55,.82,wash+.13*rise);
    float blooms=smoothstep(.508,.75,veins.r*.61+detail.g*.52+.18*rough+.14*seep.r);
    float freckles=smoothstep(.588,.714,detail.g+.15*veins.b-.043);
    float soot=clamp((.23*blooms+.67*freckles+.62*smoothstep(.59,.79,veins.r+.14*detail.b))*(.17+.91*film+.19*rise),0.,1.);
    float settled=up*clamp((.106+seep.g*.48+rough*.57+.26*(1.-cavity))*(1.-.96*seep.b),.0,.82);
    float scraped=seep.b*up;
    float dry=1.-smoothstep(.11,.72,scale);
    soot*=.89-.48*dry;
    if(joinery)soot*=.74;
    float cover=1.;
    if (evidence)cover=.21;
    if (plaster || joinery || flooring || textiles || enamel) {
        float damp=clamp(film*.64+.27*rise+.22*pool,0.,1.);
        base*=mix(vec3(1.),vec3(.44,.315,.218),damp);
        vec3 edge_colour=vec3(.274,.202,.118)*(.55+veins.r*.58);
        base=mix(base,edge_colour,.27*tide*is_wall);
        base*=1.-.37*is_wall*smoothstep(.76,.94,streak.r+.31*streak.b)*film;
        if(plaster){
            float chip=smoothstep(.55,.622,veins.b*.47+detail.r*.39+.44*rough+.24*film+.094*rise);
            base=mix(base,vec3(.116,.082,.048)*(.48+1.08*detail.r),chip*.8);
            float bloom=smoothstep(.69,.81,detail.b+.12*veins.g)*film;
            base=mix(base,vec3(.28,.246,.184),bloom*.52);
        }
        if(joinery){
            float split=smoothstep(.684,.766,.73*streak.r+.34*veins.b+.11*film+.23*rough);
            base=mix(base,vec3(.162,.129,.088)*(.58+.66*detail.r),.65*split);
            base*=vec3(.76,.82,.854);
        }
    }
    if (textiles){
        float soil=smoothstep(.18,.71,.53*film+.36*veins.r+.43*rough+.19*freckles);
        base=mix(base,vec3(dot(base,vec3(.255,.54,.205))),.42)*vec3(.76,.713,.613);
        base*=mix(vec3(.78,.79,.76),vec3(.31,.239,.138),soil);
        base*=1.-.61*freckles*soil;
    }
    if (polished){
        float rust=smoothstep(.574,.657,detail.r*.48+veins.b*.45+.29*streak.b+.181*film+.15*rough-.128);
        base=mix(base,vec3(.112,.053,.018)*(.26+1.07*detail.b),rust*.88);
        if(enamel)base*=.59;
    }
    if (relic)base*=vec3(.35,.34,.32);
    base*=mix(vec3(1.),vec3(.119,.128,.087),soot*cover);
    base*=1.-cover*(.14*(1.-cavity)+.089*film);
    vec3 powder=vec3(.241,.212,.17)*(.44+.57*veins.b+.24*detail.g);
    base=mix(base,powder,settled*(floor_h<.029?.29:.47)*cover);
    base*=1.-.84*scraped;
    if(floor_h<.029 && up>.8 && pos.y>2.84){
        base=mix(base,vec3(.207,.176,.131)*(.52+.6*detail.b),.47*seep.g*(1.-scraped));
    }
    if(kind==6){
        vec2 screen_uv=vec2((pos.z-1.305)/.435+.5,(1.185-pos.y)/.32+.5);
        float in_glass=1.-smoothstep(.451,.48,max(abs(screen_uv.x-.5),abs(screen_uv.y-.5)));
        in_glass*=1.-smoothstep(-7.18,-7.145,pos.x);
        vec3 print_dust=texture(marks,screen_uv).rgb;
        float cleared=touched?clamp(print_dust.g+.94*print_dust.r,0.,1.):0.;
        float grime=clamp(.41+.33*rough+.28*detail.g+.13*veins.r-.95*cleared,0.,1.);
        base=mix(base,vec3(.002,.003,.0035)+vec3(.023,.021,.018)*grime,in_glass);
    }
    if(furnishing && !almirah){
        // The original varnish has its own grain, nicks and joints. Vary wear
        // with those features instead of painting a second pattern over them.
        float wear=smoothstep(.55,.80,veins.r*.43+detail.g*.30+streak.r*.26+.18*film);
        float relief=clamp(length(grain.xy-.5)*3.4+.30*(1.-ao),0.,1.);
        float faded=wear*(.18+.62*relief);
        float stain_density=dot(col,vec3(.213,.715,.072));
        float dark_wood=1.-smoothstep(.015,.065,stain_density);
        base*=mix(vec3(.81,.83,.78),vec3(1.13,1.18,1.21),dark_wood);
        vec3 exposed=mix(base,vec3(.079,.052,.028)*(.41+.86*detail.b),.57);
        base=mix(base,exposed,faded);
        base*=1.-smoothstep(.49,.74,detail.g+.21*rough)*.21;
    }
    if(almirah){
        // Veneer dries out on the raised mouldings. Along the window side
        // damp tracks down through the failed lacquer to the plinth.
        float window_side=smoothstep(-.24,.68,-pos.z-2.055);
        float foot=1.-smoothstep(.09,.65,y-.21*(veins.b-.45));
        float beading=clamp(3.7*length(grain.xy-.5)+.52*(1.-ao),0.,1.);
        vec2 face=vec2(-pos.z+.43*pos.x,y);
        vec3 fibres=texture(erosion,face*vec2(14.3,1.08)).rgb;
        vec3 chips=texture(erosion,planar*vec2(4.12,3.15)+.314).rgb;
        float rain=.62*window_side+.54*foot+.12*film-.15*up;
        float track=.32*streak.r+.25*fibres.r+.23*veins.b+.20*rub.r;
        float saturation=smoothstep(.37,.81,track+.27*rain+.14*(veins.r-.5));
        float decay=.42*veins.r+.27*detail.b+.21*chips.g+.13*fibres.r;
        float sheltered=1.-smoothstep(-9.5,-9.27,pos.x);
        float lift=decay+.139*rain+.18*beading+.079*saturation-.083*sheltered;
        float peel=smoothstep(.697,.765,lift);
        float fray=smoothstep(.637,.69,lift)*(1.-peel);
        float fleck=smoothstep(.51,.89,chips.b+.27*(fibres.g-.45));
        float grain_light=clamp(.42+.61*fibres.b+.33*chips.r+.24*(ao-.65),.22,1.32);
        vec3 dry_wood=vec3(.145,.094,.058)*grain_light;
        vec3 wet_wood=vec3(.058,.051,.037)*grain_light;
        vec3 exposed=mix(dry_wood,wet_wood,saturation*.82);
        vec3 varnish=mix(col*vec3(.92,1.,1.05),vec3(.053,.041,.029)*grain_light,.28+.4*saturation);
        varnish*=1.-.54*saturation-.23*fleck;
        varnish=mix(varnish,vec3(.168,.123,.073)*grain_light,.53*fray*fleck);
        vec3 stripped=mix(varnish,exposed,peel);
        float rot=smoothstep(.53,.79,.47*veins.g+.33*detail.g+.31*chips.r+.27*rain);
        stripped*=mix(vec3(1.),vec3(.092,.139,.088),rot*.87);
        float split=smoothstep(.82,.935,fibres.r+.14*streak.g)*smoothstep(.44,.69,track);
        stripped*=1.-.68*split;
        float runoff=smoothstep(.475,.685,.51*streak.g+.29*streak.b+.23*fibres.r);
        stripped*=1.-.46*runoff*is_wall*(.46+.54*saturation);
        float metal=smoothstep(.4,.76,orm.b);
        vec3 oxide=mix(vec3(.086,.039,.016),vec3(.022,.068,.048),smoothstep(.41,.7,detail.r+.14*rain));
        vec3 brass=mix(col*.38,oxide,.57+.43*smoothstep(.25,.69,chips.r+.21*saturation));
        base=mix(stripped,brass,metal)*ao*(.51+.49*cavity);
        float dust=up*clamp(.26+.31*fleck+.42*veins.b+.26*(1.-cavity)-.32*rot,0.,.89);
        base=mix(base,powder*vec3(.76,.76,.74)*ao,dust);
        grain.xy+=vec2(chips.g-.5,fibres.r-.5)*(.034+.125*fray+.055*peel);
        settled=max(settled,.31+.32*peel+.31*dust+.16*rot);
    }
    if(inner_door){
        float scab=smoothstep(.36,.666,.439*streak.r+.31*veins.r+.29*detail.b+.21*rise);
        base=mix(base*.79,vec3(.094,.063,.04)*(.38+.62*streak.r),scab*.88);
    }
    // Keep the same exposure as the hand nears a receiver.
    float distance_to_eye=length(CAMERA_POSITION_WORLD-world_pos);
    float response=.036+.964*smoothstep(.10,1.395,distance_to_eye);
    ALBEDO=base*response*mix(.74,1.,cavity);
    NORMAL_MAP=grain;
    NORMAL_MAP_DEPTH=.78;
    METALLIC=polished?.41:0.;
    ROUGHNESS=polished?.36:(mapped?clamp(orm.g,.26,.97):.83);
    ROUGHNESS=mix(ROUGHNESS,.53,.43*pool*cover);
    ROUGHNESS=mix(ROUGHNESS,.964,clamp(settled+.48*soot,0.,1.)*cover);
    SPECULAR=response*(polished?.36:.18)*(1.-.63*settled);
    if(kind==6){ROUGHNESS=clamp(ROUGHNESS+.17,.51,.88);SPECULAR*=.37;}
    vec3 radiance=lit*base*energy*2.09*vec3(.88,1.,1.16);
    vec3 reflected=reflect(-eye,normalize(wn+.21*(grain.xyy-.5)));
    vec3 viewkey=normalize(vec3(-.27,.52,-.43));
    float fresnel=.025+.975*pow(1.-facing,4.);
    float exponent=polished?37.:(flooring?19.:7.);
    float sheen=pow(max(0.,dot(reflected,viewkey)),exponent);
    vec3 skyshine=vec3(.38,.59,.74)*sheen;
    float strength=polished?1.3:(flooring?.63:(joinery?.42:.144));
    vec3 highlight=skyshine*min(.14,lit.b*4.);
    radiance+=highlight*energy*strength*(.08+fresnel)*(.55+.64*flake.g)*cavity;
    radiance*=.73+.64*cavity;
    radiance+=vec3(.00116,.00215,.00312)*(.18+.82*cavity)*smoothstep(.003,.085,dot(base,vec3(1.)));
    radiance+=.013*lit*pow(1.-facing,3.)*(1.-ROUGHNESS);
    if(kind==3){
        vec2 q=vec2(1.-UV.x,UV.y);
        vec3 mirror=texture(reflection,q).rgb;
        if(OUTPUT_IS_SRGB)mirror=linear_color(mirror);
        float dust=noise(floor(UV*500.));
        radiance=mirror*vec3(.61,.76,.75)*(.73+.27*dust)+vec3(.0006,.0009,.0013)*dust;
        vec2 d=min(UV,vec2(1.)-UV);
        float edge_loss=1.-smoothstep(.008,.131,min(d.x,d.y)+.152*(veins.r-.43)+.083*(detail.b-.5));
        float pit=smoothstep(.68,.81,.5*detail.r+.45*veins.g+.19*veins.r);
        float lost=clamp(edge_loss+pit,0.,1.);
        radiance*=1.-.93*lost;
        ALBEDO=response*(vec3(.056,.035,.017)*lost*(.43+.76*detail.r)+vec3(.018,.019,.016)*(.56*film+.38*streak.r));
        float scratch=texture(marks,UV).b;
        ALBEDO=ALBEDO*.59+vec3(.22,.206,.17)*scratch*response;
        radiance*=1.-.84*scratch;
        SPECULAR=.027;
    }
    if(kind==4){radiance=vec3(.0002,.0003,.0004);ALBEDO*=.04;}
    if(kind==5){
        vec3 stain=texture(paint,vec2(pos.x+pos.z,pos.y)*.76).rgb;
        if(OUTPUT_IS_SRGB)stain=linear_color(stain);
        float rot=smoothstep(.32,.68,streak.r*.44+veins.r*.39+detail.b*.27+.24*rise);
        ALBEDO=mix(stain*vec3(.32,.46,.41),vec3(.071,.044,.024)*(.24+.85*detail.r),rot*.84)*response*(1.-.75*soot-.18*rise);
        radiance=ALBEDO*vec3(.012,.021,.038);
    }
    if(any(isnan(radiance)) || any(isinf(radiance))){radiance=vec3(.0002,.0003,.0004);}
    // The reflected camera sees bit 4 and the player's camera sees bit 8.
    // The separate item viewer has its own light and sees only bits 1 and 2.
    bool carried=(CAMERA_VISIBLE_LAYERS & 12u)!=0u && torch_source.w>0.;
    if(carried){
        float r2=beam_radius_squared(world_pos);
        float profile=reflector(r2);
        // Approximate a small amount of warm diffuse return from nearby surfaces.
        // Cavity and distance keep it local to the lit part of the room.
        float room=.103/(1.+.115*distance_to_eye*distance_to_eye);
        float return_light=room*(.39+.61*exp(-.75*r2))*(.40+.60*cavity);
        vec3 diffuse=kind==3 ? ALBEDO : base;
        radiance+=(diffuse+vec3(.018,.018,.017))*vec3(1.,.906,.787)*return_light;
        ALBEDO*=profile;
        // The additive target is LDR. Compress bright, close receivers before
        // the spotlight can saturate a pale note, enamel or a window reveal.
        float closest=max(.2,length(world_pos-torch_source.xyz));
        float drive=max(max(ALBEDO.r,ALBEDO.g),ALBEDO.b)*torch_source.w/closest;
        ALBEDO/=1.+.73*max(0.,drive-.30);
        SPECULAR*=sqrt(profile);
    }
    if(OUTPUT_IS_SRGB){
        ALBEDO=display_color(ALBEDO);
        EMISSION=display_output(display_color(radiance));
    }else{
        EMISSION=radiance;
    }
}
