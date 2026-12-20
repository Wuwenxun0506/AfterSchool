shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D shade : filter_linear_mipmap,repeat_disable;
varying vec3 wp;
varying vec3 wn;
varying vec4 paint;
uniform float sunset=0.0;
uniform float campus_time=0.0;

float hash(vec2 p) {
 vec3 p3=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 p3+=dot(p3,p3.yzx+33.33);
 return fract((p3.x+p3.y)*p3.z);
}
float noise2(vec2 p) {
 vec2 t=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(t),hash(t+vec2(1.,0.)),f.x),mix(hash(t+vec2(0.,1.)),hash(t+1.),f.x),f.y);
}
float edge(vec2 p,float size) {
 vec2 f=abs(fract(p+.5)-.5);
 vec2 e=1.-smoothstep(vec2(size),vec2(size)+fwidth(p),f);
 return max(e.x,e.y);
}
void vertex(){
 if (VERTEX.y>0.0 && VERTEX.y<.095 && NORMAL.y>.99) {
   VERTEX.y+=VERTEX.y*.61*smoothstep(20.,98.,distance(CAMERA_POSITION_WORLD,VERTEX));
 }
 if(VERTEX.y>17.8 && VERTEX.z>64.8 && VERTEX.z<65.4 && COLOR.g<.21 && COLOR.r>.81){
   VERTEX.z+=sin(campus_time*3.7+VERTEX.x*3.)*.154;
 }
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX * NORMAL);
 paint=COLOR;
}
void fragment(){
 vec3 c=paint.rgb;
 vec3 a=abs(wn);
 vec2 p=wp.xz;
 vec2 wall=vec2(a.z>.5?wp.x:wp.z,wp.y);
 float farfade=1.-smoothstep(13.,55.,length(VERTEX));
 float ao=texture(shade,(p+vec2(214.,138.))/vec2(352.,276.)).r;
 float bottom=smoothstep(0.,2.4,wp.y);
 float m=1.;
 float glow=0.;
 bool school=(abs(p.x)<52. && p.y>21.01 && p.y<(abs(p.x)>44. ? 33.04 : 30.99) && wp.y<10.8)
          || (abs(p.x)<56. && p.y> -7.99 && p.y<(abs(p.x)>48. ? 4.04 : 1.99) && wp.y<14.4);
 float level=mod(wp.y,3.6);
 // The court's diamond mesh uses a dedicated vertex colour. Derivatives
 // thin out distant wire instead of letting the fence alias into a solid wall.
 if (c.r<.004 && c.g>.60 && c.g<.61 && c.b>.435 && c.b<.444) {
    vec2 cell=vec2(wall.x+wall.y,wall.x-wall.y)*5.7;
    vec2 gap=abs(fract(cell+.5)-.5);
    vec2 footprint=fwidth(cell);
    vec2 line=step(gap,vec2(.024)+min(footprint*.11,vec2(.03)));
    if(max(line.x,line.y)<.5 || min(footprint.x,footprint.y)>.94)discard;
    c=vec3(.033,.275,.146);
 }
 bool west_hall=abs(p.x+83.)<18.66 && abs(p.y+40.)<17.86 && wp.y<7.28;
 if((school || west_hall) && wn.y>.98 && level>.047 && level<.079 && c.r>.72 && c.g>.69){
    vec2 tile=p/.80;
    m=(.97+.038*hash(floor(tile))-.16*edge(tile,.005)*farfade)*mix(.79,1.,ao);
 } else if(a.y>.96 && wp.y<.14) {
    m=mix(.59,1.,ao);
    float coarse=noise2(p*.66);
    float fine=hash(floor(p*58.));
    if (c.r>.64 && c.b>.49 && c.g>.54) {
       vec2 tile=p*vec2(1.1,1.65);
       tile.x+=.5*mod(floor(tile.y),2.);
       c*=.95+.06*hash(floor(tile))-.122*edge(tile,.006)*farfade;
       c+=(coarse-.5)*.035+(fine-.5)*.045*farfade;
    } else if(c.b>c.r+.16 && c.g>c.r+.22 && wp.y>.054 && p.x>30. && p.x<54. && p.y< -26. && p.y> -56.) {
       vec2 water=p*vec2(.95,5.5);
       float val=noise2(water+campus_time*.51)+noise2(water*1.63-vec2(.45,.15)*campus_time)*.5;
       c=mix(vec3(.085,.46,.52),vec3(.32,.78,.74),smoothstep(.2,1.08,val));
       c=mix(c,vec3(.95,1.,.94),smoothstep(1.14,1.23,val)*.86);
    } else if (c.g>c.r+.07) {
       c*=.91+.14*coarse+.065*noise2(p*4.)+.09*(fine-.5)*farfade;
    } else if(c.r<.64) {
       c*=.835+.094*coarse+.063*hash(floor(p*22.))*farfade;
    }
    m*=.98+.04*noise2(p*.22);
 } else if (a.x>.98 || a.z>.98) {
    if(c.r>c.g+.17 && c.g>.285 && c.g<.65 && wp.y>1.05 && c.b>.23 && c.r>.60){
       vec2 br=wall*vec2(2.6,5.8);
       br.x+=.5*mod(floor(br.y),2.);
       float gap=edge(br,.014);
       c*=.973+(.043*hash(floor(br))+.087*gap)*farfade;
       c*=mix(vec3(.83,.73,.73),vec3(1.),bottom);
       c+=.022*(noise2(wall*1.9)-.5);
    } else if(c.b>c.r+.121 && c.b>c.g+.035 && c.r>.15 && c.r<.53) {
       float h=smoothstep(.6,16.,wp.y);
       vec2 uv=wall*vec2(.14,.3);
       float sky=smoothstep(.42,.56,noise2(uv+VIEW.xy*.37));
       vec3 reflected=mix(vec3(.15,.29,.35),vec3(.41,.68,.83),h);
       c=mix(c,reflected,.54)+.07*sky;
       float streak=fract(wall.x*.29-wall.y*.17+VIEW.x*.12);
       c+=.069*smoothstep(.89,.91,streak);
       c=mix(c,vec3(.99,.71,.39),sunset*.67*step(.61,hash(floor(wall/vec2(3.5,3.6)))));
       glow=.025+sunset*.22;
    } else if(c.r>.42 && c.r<.6 && c.g<.4) {
       c*=.92+.146*noise2(wall*3.)-.13*edge(wall*vec2(.55,1.3),.005)*farfade;
    }
    m*=mix(.85,1.,smoothstep(0.,.52,wp.y));
 } else if (c.g>c.r+.04 && c.g>c.b+.025){
    c*=mix(vec3(.65,.77,.78),vec3(1.13,1.1,.86),.5+.5*wn.y);
    c*=.95+.1*noise2(p*2.);
    m*=.91+.09*bottom;
 }
 // Soft daylight from the two window walls and warm fluorescent light at dusk.
 if(school){
    float window_dist=abs(p.y-(p.y>10. ? 26. : -3.));
    float daylight=smoothstep(1.0,4.85,window_dist);
    glow+=.27+.20*daylight+.16*sunset;
    if(wn.y>.98)glow+=.066;
    c*=vec3(1.04,1.015,.973);
    if(level>2.81 && level<2.89 && c.r>.97 && c.g>.97 && c.b>.9)glow+=.95;
 }
 bool dorm=(abs(p.x+32.)<25.35 && min(abs(p.y+81.),abs(p.y+110.))<7.35)
         || (abs(p.x-28.)<28.55 && min(abs(p.y+79.75),abs(p.y+111.25))<8.10)
         || (abs(p.x-110.)<10.35 && abs(p.y+79.)<8.35);
 if(dorm && wp.y<17.82){
    glow+=.25+.16*sunset;
    if(level>3.18 && level<3.39 && c.r>.95)glow+=.68;
 }
 if(west_hall){
    glow+=.32+.18*sunset;
    if(wn.y<-.95 && c.r>.93 && c.g>.93)glow+=.43;
 }
 // Indirect light inside the east dining rooms, dimmer around the auditorium.
 if(wp.x>70.2 && wp.x<113.8 && wp.z> -59.8 && wp.z< -22.2 && wp.y<12.42){
    glow+=wp.y<7.22 ? .29 : .085;
    // Pale marble treads and half-landings inside the two dining stairwells.
    if(p.x>79.75 && p.x<89.31 && abs(abs(p.y+41.)-11.6)<2.64 && c.r>.74 && c.b>.72 && c.r<.90){
       vec2 q=vec2(p.x+wp.y*.45,p.y+wp.y*.27);
       float wave=sin(q.x*3.3+q.y*2.2+noise2(q*1.8)*4.+noise2(q*6.)*.52);
       c*=.99+.065*(noise2(q*3.)-.5)-.09*(1.-smoothstep(.015,.15,abs(wave)))*farfade;
    }
    if(wn.y<-.95 && c.r>.92 && c.g>.91 && c.b<.93)glow+=.48;
    if(wp.x>110.5 && wp.y>7.8 && abs(wp.z+41.)<16.1)glow+=.28;
 }
 c*=m*.91;
 ALBEDO=c;
 EMISSION=c*glow;
 ROUGHNESS=.95;
}
void light(){
 float shade_amt=smoothstep(-.15,.65,dot(NORMAL,LIGHT));
 float f=max(dot(NORMAL,LIGHT),0.);
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(.24*shade_amt+.76*f)/PI;
}
