shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
void vertex() { POSITION=vec4(VERTEX.xy,1.0,1.0); }

// Reconstruct view-space positions with the Compatibility renderer's [-1,1] clip range.
vec3 view_pos(vec2 uv, mat4 invp, float d) {

 vec4 q=invp*vec4(vec3(uv,d)*2.-1.,1.);
 return q.xyz/q.w;
}
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 px=1./VIEWPORT_SIZE;
 vec3 p=view_pos(uv,INV_PROJECTION_MATRIX,textureLod(depth_map,uv,0.).r);
 float z=-p.z;
 if(z>55.) discard;
 vec3 r=view_pos(uv+vec2(px.x,0.),INV_PROJECTION_MATRIX,textureLod(depth_map,uv+vec2(px.x,0.),0.).r)-p;
 vec3 l=p-view_pos(uv-vec2(px.x,0.),INV_PROJECTION_MATRIX,textureLod(depth_map,uv-vec2(px.x,0.),0.).r);
 vec3 u=view_pos(uv+vec2(0.,px.y),INV_PROJECTION_MATRIX,textureLod(depth_map,uv+vec2(0.,px.y),0.).r)-p;
 vec3 d=p-view_pos(uv-vec2(0.,px.y),INV_PROJECTION_MATRIX,textureLod(depth_map,uv-vec2(0.,px.y),0.).r);
 vec3 n=normalize(cross(abs(r.z)<abs(l.z)?r:l,abs(u.z)<abs(d.z)?u:d));
 if(dot(n,p)>0.)n=-n;
 float radius=clamp(z*.1,.43,1.25);
 float screen_radius=min(.13,.5*radius*PROJECTION_MATRIX[1][1]/z);
 float bias=.009+z*.0015;
 float sum=0.;
 // Pair opposite directions so a shallow slope cannot darken a flat surface.
 vec2 dir=vec2(.956,.293);
 for(int i=0;i<8;i++){
  float f=(float(i)+.65)/8.;
  vec2 off=dir*vec2(px.x/px.y,1.)*max(1.5*px.y,screen_radius*f*f);
  for(int j=-1;j<=1;j+=2){
   vec2 sample_uv=uv+round(off/px)*px*float(j);
   vec3 ray=view_pos(sample_uv,INV_PROJECTION_MATRIX,textureLod(depth_map,sample_uv,0.).r)-p;
   float len=max(.001,length(ray));
   sum+=max(0.,(dot(ray,n)-bias)/len-.04)*(1.-smoothstep(radius*.15,radius,len));
  }
  dir=mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737))*dir;
 }
 ALBEDO=vec3(.018,.015,.012);
 ALPHA=min(.31,sum*.08)*(1.-smoothstep(23.,55.,z));
}
