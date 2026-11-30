shader_type canvas_item;
render_mode unshaded;
uniform vec2 camera_ground;
uniform vec2 camera_right = vec2(1.0,0.0);
uniform vec2 camera_forward = vec2(0.0,1.0);
uniform vec2 city_center = vec2(-47.0,39.0);
uniform float focal = 900.0;
uniform float camera_height = 14.0;
uniform float horizon = 245.0;
uniform float bend = 0.0014;
uniform float camera_lead = 28.0;
uniform float world_time = 0.0;
uniform bool grid = false;
uniform float river_z = 85.0;
uniform float river_wave = 8.0;
uniform float river_rate = 0.03;
uniform float river_half = 4.8;
uniform vec2 bridge_center;
uniform float bridge_half = 5.5;
uniform float bridge_half_length = 7.6;
uniform vec2 millrace_start;
uniform vec2 millrace_end;
uniform float millrace_half = 0.0;
uniform vec4 layout_bounds;
uniform sampler2D layout_mask : filter_linear_mipmap, repeat_disable;
uniform sampler2D road_detail : filter_linear_mipmap, repeat_disable;
uniform sampler2D packed_earth : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D shell_gravel : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D limestone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D worn_stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D curb_stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_decals : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D stone_layout : filter_linear, repeat_disable;
uniform sampler2D regional_water : filter_linear, repeat_disable;
uniform bool has_regional_water = false;
uniform vec4 terrain_tint = vec4(1.0);
uniform vec4 haze_color = vec4(.66,.79,.67,1.0);
uniform float night_weight = 0.0;

float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){
 vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
vec3 painted_stone(vec2 p, vec2 layout_uv, float depth){
 vec4 wear=texture(road_detail,layout_uv);
 vec2 field=texture(stone_layout,layout_uv).rg;
 vec3 regular=texture(limestone,p/6.0).rgb;
 vec3 worn=texture(worn_stone,p/6.0).rgb;
 // The two paintings share the same stone layout, so weathering blends cleanly.
 vec3 stone=mix(regular,worn,smoothstep(.28,.75,noise(p*.14))*wear.g);
 float side=abs(field.r);
 float junction=1.0-smoothstep(.15,.80,wear.a);
 // Arc length repeats the hand-painted curb along the route, not screen axes.
 vec3 curb=texture(curb_stone,vec2(field.g/6.0,clamp((side-.77)/.23,0.0,1.0))).rgb;
 float border=smoothstep(.77,.86,side)*junction;
 stone=mix(stone,curb,border);
 // Sparse handmade cracks/chips/moss from the transparent four-cell atlas.
 vec2 cell=floor(p/5.0);
 vec2 local=(fract(p/5.0)-.5)*3.0+.5;
 if(side<.72 && depth<100.0 && hash(cell+vec2(13.4,8.7))>.58 && all(greaterThanEqual(local,vec2(0.0))) && all(lessThanEqual(local,vec2(1.0)))){
  float variant=floor(hash(cell+vec2(5.6,71.2))*4.0);
  vec2 atlas_uv=(local+vec2(mod(variant,2.0),floor(variant/2.0)))*.5;
  vec4 detail=texture(stone_decals,atlas_uv);
  stone=mix(stone,detail.rgb,detail.a*wear.g*.65*(1.0-smoothstep(55.0,100.0,depth)));
 }
 return stone*(.92+noise(p*.3)*.10);
}
void fragment(){
 vec2 pixel=UV*vec2(1920,1080);
 float t=(pixel.y-horizon)/focal;
 float slope=(pixel.x-960.0)/focal;
 float effective_height=camera_height-bend*camera_lead*camera_lead;
 float disc=t*t-4.0*bend*(1.0+slope*slope)*effective_height;
 if(t<=0.0 || disc<=0.0){COLOR=vec4(0);}else{
  float depth=2.0*effective_height/(t+sqrt(disc));
  if(depth>360.0){COLOR=vec4(0);}else{
   vec2 p=camera_ground+camera_right*((pixel.x-960.0)*depth/focal)+camera_forward*depth;
   float n=noise(p*.22)*.65+noise(p*.7)*.22+noise(p*2.7)*.13;
   vec3 grass=mix(vec3(.32,.51,.25),vec3(.67,.75,.37),n);
   grass+=sin(p.x*.045+p.y*.031)*.025;
   float forest=smoothstep(130.0,240.0,p.y)*(1.0-smoothstep(50.0,125.0,p.x));
   grass=mix(grass,grass*vec3(.77,.88,.79),forest*.65);
   float ridge=1.0-smoothstep(30.0,80.0,length(p-vec2(-135.0,155.0)));
   grass=mix(grass,vec3(.65,.70,.36)+n*.08,ridge*.5);
   float coast=198.0+sin(p.y*.02)*7.0;
   float shore=p.x-coast;
   float coast_region=smoothstep(100.0,116.0,p.y);
   grass=mix(grass,vec3(.86,.80,.58)+n*.04,smoothstep(-22.0,-4.0,shore)*coast_region);
   vec3 soil=mix(vec3(.66,.53,.33),vec3(.88,.77,.51),n);
   vec3 col=grass;
   vec2 layout_uv=(p-layout_bounds.xy)/layout_bounds.zw;
   vec4 surfaces=vec4(0.0);
   if(all(greaterThanEqual(layout_uv,vec2(0.0))) && all(lessThan(layout_uv,vec2(1.0)))){
    surfaces=texture(layout_mask,layout_uv);
    // Sharper coverage with small ground-space edge breaks, never screen noise.
    float grain=noise(p*4.6)-.5;
    vec4 coverage=smoothstep(vec4(.18),vec4(.82),surfaces+grain*1.1*surfaces*(1.0-surfaces));
    float earth_coverage=max(coverage.r,coverage.a);
    if(earth_coverage>.002){
     vec4 wear=texture(road_detail,layout_uv);
     float junction=1.0-smoothstep(.15,.85,wear.a);
     vec3 earth=texture(packed_earth,p/9.0).rgb;
     // Reuse the painted kit, with broad color changes to hide repeated tiles.
     earth=mix(earth,soil,.18)*(.91+noise(p*.34)*.13);
     earth=mix(earth,earth*vec3(.81,.84,.79),coverage.a*.65);
     float rut=wear.r*junction*(.6+.4*noise(p*1.3));
     earth*=1.0-rut*.24;
     float grass_center=wear.g*junction*smoothstep(.49,.73,noise(p*1.55))*.42;
     float grass_shoulders=wear.b*junction*smoothstep(.36,.68,noise(p*4.1))*.48;
     earth=mix(earth,grass*.96,max(grass_center,grass_shoulders));
     col=mix(col,earth,earth_coverage);
    }
    if(coverage.g>.002){col=mix(col,texture(shell_gravel,p/8.0).rgb*(.8+n*.2),coverage.g);}
    if(coverage.b>.002){col=mix(col,painted_stone(p,layout_uv,depth),coverage.b);}
   }
   // The city painting already contains its plaza. A second projected circle
   // appeared outside the cutout as the player moved past the town.
   float waterline=abs(p.y-(river_z+sin(p.x*river_rate)*river_wave));
   col=mix(col,vec3(.76,.73,.48),1.0-smoothstep(river_half,river_half+1.3,waterline));
   float water=1.0-smoothstep(river_half-.45,river_half,waterline);
   float pool_distance=32.0;
   float pool_water=0.0;
   if(has_regional_water && all(greaterThanEqual(layout_uv,vec2(0.0))) && all(lessThan(layout_uv,vec2(1.0)))){
    pool_distance=texture(regional_water,layout_uv).r;
    // Distance and shore shape come from the same resource as foot collision.
    float bank=1.0-smoothstep(.10,1.6,pool_distance);
    vec3 bank_soil=mix(grass*.86,soil*vec3(.82,.86,.79),.38+noise(p*1.8)*.18);
    col=mix(col,bank_soil,bank);
    pool_water=1.0-smoothstep(-.16,.12,pool_distance);
    water=max(water,pool_water);
   }
   if(millrace_half>0.0){
    vec2 axis=millrace_end-millrace_start;
    float along=clamp(dot(p-millrace_start,axis)/max(dot(axis,axis),.001),0.0,1.0);
    float race_distance=length(p-(millrace_start+axis*along));
    float bank=1.0-smoothstep(millrace_half+.20,millrace_half+.55,race_distance);
    col=mix(col,texture(limestone,p/4.0).rgb*.82,bank*(1.0-water));
    water=max(water,1.0-smoothstep(millrace_half-.08,millrace_half+.08,race_distance));
   }
   vec3 blue=mix(vec3(.18,.48,.54),vec3(.38,.72,.72),n);
   float ripple=pow(max(0.0,sin(p.y*2.7+sin(p.x*.85)*1.8+noise(p*.5)*2.0-world_time*1.7)),22.0);
   blue+=ripple*.075;
   blue=mix(blue,blue*vec3(.72,.88,.92),pool_water*smoothstep(.35,3.0,-pool_distance)*.65);
   col=mix(col,blue,water);
   float lake=length((p-vec2(145.0,205.0))/vec2(30.0,38.0));
   col=mix(col,vec3(.76,.74,.51),1.0-smoothstep(.99,1.08,lake));
   float lake_water=1.0-smoothstep(.97,1.0,lake);
   col=mix(col,blue*vec3(.87,1.02,1.02),lake_water);
   float sea=smoothstep(-.5,.8,shore)*coast_region;
   col=mix(col,blue*vec3(.78,.98,1.06),sea);
   float foam=(1.0-smoothstep(0.0,1.0,abs(shore-1.4-sin(p.y*.45+world_time)*.4)))*coast_region;
   col=mix(col,vec3(.85,.91,.80),foam*.6);
   vec2 bridge_offset=p-bridge_center;
   vec2 bridge_extents=vec2(bridge_half,bridge_half_length);
   if(max(abs(bridge_offset).x-bridge_half,abs(bridge_offset).y-bridge_half_length)<1.3){
    vec2 shadow_edge=abs(bridge_offset-vec2(.25,-.12))-bridge_extents;
    float shadow=1.0-smoothstep(-.15,1.0,max(shadow_edge.x,shadow_edge.y));
    col=mix(col,col*vec3(.56,.63,.61),shadow*mix(.42,.73,water));
   }
   vec2 tuft=fract(p*3.0)-.5;
   float speck=step(.95,hash(floor(p*3.0)))*(1.0-smoothstep(.1,.34,length(tuft*vec2(1.2,.8))))*(1.0-smoothstep(45.0,110.0,depth));
   col=mix(col,vec3(.94,.87,.55),speck*(1.0-max(water,max(lake_water,sea)))*(1.0-max(max(surfaces.r,surfaces.g),max(surfaces.b,surfaces.a)))*.5);
   if(grid){
    vec2 cell=abs(fract(p/10.0-.5)-.5)*10.0;
    float line=1.0-smoothstep(.03,.12,min(cell.x,cell.y));
    col=mix(col,vec3(.17,.32,.27),line*.5);
   }
   col*=terrain_tint.rgb;
   // A soft moon reflection keeps water readable without brightening the shore.
   if(night_weight>.001){
    float reflection=pow(max(0.0,sin(p.y*1.2+sin(p.x*.5)*.7-world_time*.4)),14.0);
    col+=vec3(.12,.17,.23)*reflection*max(water,max(lake_water,sea))*night_weight;
   }
   float haze=smoothstep(90.0,340.0,depth);
   col=mix(col,haze_color.rgb,haze*.8);
   COLOR=vec4(col,1.0-smoothstep(320.0,360.0,depth));
  }
 }
}
