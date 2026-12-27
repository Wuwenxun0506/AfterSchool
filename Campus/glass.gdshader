shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform sampler2D sky_day: source_color,filter_linear,repeat_enable;
uniform sampler2D sky_late: source_color,filter_linear,repeat_enable;
uniform float dusk=0.;
uniform float night=0.;
uniform float quality=1.;
void fragment(){
 vec3 wr=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
 vec2 uv=vec2(fract(.5-atan(wr.x,-wr.z)/TAU),acos(clamp(wr.y,-1.,1.))/PI);
 vec3 sky=mix(texture(sky_day,uv).rgb,texture(sky_late,uv).rgb,dusk);
 float grazing=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
 float above=smoothstep(-.12,.25,wr.y);
 vec3 tint=mix(vec3(.17,.32,.39),sky*vec3(.86,.97,1.),above);
 ALBEDO=mix(vec3(.56,.81,.94),tint*(1.-night*.6),quality);
 ALPHA=mix(.105,.075+.07*above+.37*grazing,quality);
}
