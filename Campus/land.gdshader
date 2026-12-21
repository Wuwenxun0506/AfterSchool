shader_type spatial;
render_mode cull_disabled;
uniform sampler2D shade : filter_linear_mipmap,repeat_disable;
varying vec3 wp;
varying vec3 wn;
varying vec4 paint;
uniform float sunset=0.0;
uniform float campus_time=0.0;
uniform float high_detail=1.0;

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
float fbm2(vec2 p) {
 return noise2(p)*.65+noise2(p*2.13+vec2(7.1,3.7))*.35;
}
float edge(vec2 p,float size) {
 vec2 f=abs(fract(p+.5)-.5);
 vec2 fw=max(fwidth(p),vec2(.001));
 vec2 e=1.-smoothstep(vec2(size),vec2(size)+fw*1.25,f);
 // 远处线条过密时柔和消隐，彻底消除远景砖缝马赛克闪烁
 float alias_fade=1.-smoothstep(.25,.65,max(fw.x,fw.y));
 return max(e.x,e.y)*alias_fade;
}
void vertex(){
 // 强化多层薄地面在远处的高度分离，根治地面叠加闪烁（Z-Fighting）
 if (VERTEX.y>0.0 && VERTEX.y<.14 && NORMAL.y>.99) {
   VERTEX.y+=VERTEX.y*.78*smoothstep(16.,88.,distance(CAMERA_POSITION_WORLD,VERTEX));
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
 float dist_cam=length(VERTEX);
 float farfade=1.-smoothstep(16.,58.,dist_cam);
 float ao=texture(shade,(p+vec2(214.,138.))/vec2(352.,276.)).r;
 float bottom=smoothstep(0.,2.2,wp.y);
 float m=1.;
 float glow=0.;
 float rough=.92;
 float spec_amt=.14;
 vec3 bump_w=vec3(0.);
 bool school=(abs(p.x)<52. && p.y>21.01 && p.y<(abs(p.x)>44. ? 33.04 : 30.99) && wp.y<10.8)
          || (abs(p.x)<56. && p.y> -7.99 && p.y<(abs(p.x)>48. ? 4.04 : 1.99) && wp.y<14.4);
 float level=mod(wp.y,3.6);
 // 球场菱形铁丝网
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
    // 室内干净瓷砖地面：柔和格缝 + 微弱反光质感
    vec2 tile=p/.80;
    m=(.97+.034*hash(floor(tile))-.15*edge(tile,.005)*farfade)*mix(.79,1.,ao);
    rough=.38;
    spec_amt=.48;
 } else if(a.y>.96 && wp.y<.14) {
    m=mix(.58,1.,ao);
    float coarse=fbm2(p*.55);
    // 用平滑连续双线性噪声替代高频像素 hash，彻底告别地面马赛克颗粒闪烁
    float fine=noise2(p*10.5);
    if (c.r>.64 && c.b>.49 && c.g>.54) {
       // 广场暖色地砖：温润石材质感 + 柔和砖缝
       vec2 tile=p*vec2(1.1,1.65);
       tile.x+=.5*mod(floor(tile.y),2.);
       c*=.905+.062*hash(floor(tile))-.115*edge(tile,.006)*farfade;
       c+=(coarse-.5)*.032+(fine-.5)*.024*farfade;
       rough=.76;
       spec_amt=.26;
       if(high_detail>.5 && farfade>.08){
          float bx=noise2(p*5.5+vec2(.05,0.))-noise2(p*5.5-vec2(.05,0.));
          float bz=noise2(p*5.5+vec2(0.,.05))-noise2(p*5.5-vec2(0.,.05));
          bump_w=vec3(bx,0.,bz)*.11*farfade;
       }
    } else if(c.b>c.r+.16 && c.g>c.r+.22 && wp.y>.054 && p.x>30. && p.x<54. && p.y< -26. && p.y> -56.) {
       // 湖心亭清澈动态湖水 + 阳光波光反射
       vec2 water=p*vec2(.95,5.2);
       float val=noise2(water+campus_time*.48)+noise2(water*1.63-vec2(.42,.15)*campus_time)*.5;
       c=mix(vec3(.045,.32,.43),vec3(.19,.65,.65),smoothstep(.2,1.08,val));
       c=mix(c,vec3(.95,1.,.96),smoothstep(1.15,1.24,val)*.53);
       rough=.10;
       spec_amt=1.25;
       if(high_detail>.5){
          float wx=noise2(water+vec2(.09,0.)+campus_time*.48)-noise2(water-vec2(.09,0.)+campus_time*.48);
          float wz=noise2(water+vec2(0.,.09)-campus_time*.34)-noise2(water-vec2(0.,.09)-campus_time*.34);
          bump_w=vec3(wx,0.,wz)*.28;
       }
    } else if (c.g>c.r+.07) {
       // 草坪与球场草皮：柔润自然起伏，无颗粒马赛克
       c*=mix(vec3(.77,.91,.98),vec3(1.02,1.04,.88),coarse);
       c*=.92+.12*coarse+.05*noise2(p*3.2)+.04*(fine-.5)*farfade;
       rough=.92;
       spec_amt=.10;
    } else if(c.r<.64) {
       // 柏油马路：细腻沥青微质感 + 柔和微光泽
       float asphalt=fbm2(p*2.8);
       c*=vec3(.93,.975,1.02);
       c*=.84+.085*coarse+.055*(asphalt-.5)*farfade;
       rough=.78;
       spec_amt=.28;
       if(high_detail>.5 && farfade>.08){
          float ax=noise2(p*8.0+vec2(.04,0.))-noise2(p*8.0-vec2(.04,0.));
          float az=noise2(p*8.0+vec2(0.,.04))-noise2(p*8.0-vec2(0.,.04));
          bump_w=vec3(ax,0.,az)*.09*farfade;
       }
    }
    m*=.98+.04*noise2(p*.22);
 } else if (a.x>.98 || a.z>.98) {
    if(c.r>c.g+.17 && c.g>.285 && c.g<.65 && wp.y>1.05 && c.b>.23 && c.r>.60){
       // 写实红砖墙：保住浓郁红砖色 + 立体砖块明暗差 + 柔和水泥灰缝 + 墙脚扎根阴影
       vec2 br=wall*vec2(2.6,5.8);
       br.x+=.5*mod(floor(br.y),2.);
       float brick_var=hash(floor(br));
       float gap=edge(br,.014);
       c*=mix(vec3(.93,.91,.92),vec3(1.04,1.01,.98),brick_var)*farfade + (1.-farfade);
       c*=vec3(.965,.896,.876);
       c=mix(c,vec3(.76,.73,.69),gap*.24*farfade);
       // 墙脚自然接地压暗 + 楼层腰线下微微阴凉感
       c*=mix(vec3(.80,.72,.72),vec3(1.),bottom);
       c*=.96+.04*smoothstep(0.,.35,level);
       c+=.022*(fbm2(wall*1.4)-.5);
       rough=.88;
       spec_amt=.14;
       if(high_detail>.5 && farfade>.08){
          float bw=(noise2(wall*4.2)-.5)*.12;
          bump_w=(a.z>.5 ? vec3(bw,(gap-.5)*.20,0.) : vec3(0.,(gap-.5)*.20,bw))*farfade;
       }
    } else if(c.b>c.r+.121 && c.b>c.g+.035 && c.r>.15 && c.r<.53) {
       // 优质通透写实玻璃窗：天空渐变倒影 + 云影层次 + 斜向反光 + 太阳镜面高光
       float h=smoothstep(.6,16.,wp.y);
       vec2 uv=wall*vec2(.14,.28);
       float sky=smoothstep(.40,.58,fbm2(uv+VIEW.xy*.35));
       vec3 reflected=mix(vec3(.12,.25,.34),vec3(.42,.69,.88),h);
       c=mix(c,reflected,.62)+.10*sky;
       float streak=fract(wall.x*.27-wall.y*.16+VIEW.x*.11);
       c+=.08*smoothstep(.88,.91,streak);
       // 室内隐约深邃层次，黄昏亮起暖黄教室灯光
       c=mix(c,vec3(.99,.72,.38),sunset*.70*step(.58,hash(floor(wall/vec2(3.5,3.6)))));
       glow=.02+sunset*.25;
       rough=.12;
       spec_amt=1.18;
    } else if(c.r>.42 && c.r<.6 && c.g<.4) {
       c*=.92+.13*fbm2(wall*2.4)-.12*edge(wall*vec2(.55,1.3),.005)*farfade;
       rough=.86;
    } else if(c.r>.75 && c.g>.70 && c.b>.60) {
       // 浅色/米黄墙面与窗台线条：细腻粉刷肌理 + 柔和层间接地压暗
       c*=.94+.045*(fbm2(wall*2.2)-.5)*farfade;
       rough=.86;
       spec_amt=.16;
    }
    // 所有立面底部自然接触压暗，建筑更厚重贴地
    m*=mix(.82,1.,smoothstep(0.,.65,wp.y));
 } else if (c.g>c.r+.04 && c.g>c.b+.025){
    c*=mix(vec3(.65,.77,.78),vec3(1.12,1.09,.86),.5+.5*wn.y);
    c*=.95+.09*noise2(p*2.);
    m*=.91+.09*bottom;
    rough=.88;
    spec_amt=.16;
 }
 // 室内柔和采光与灯管
 if(school){
    float window_dist=abs(p.y-(p.y>10. ? 26. : -3.));
    float daylight=smoothstep(1.0,4.85,window_dist);
    glow+=.30+.24*daylight+.16*sunset;
    if (wn.y>.9 && level>.55 && level<1.18) {
       float reflected_sky=.5+.5*cos(wp.x*1.8);
       c*=mix(vec3(1.),vec3(1.08,1.045,.985),daylight*reflected_sky);
    }
    if(wn.y>.98)glow+=.066;
    c*=vec3(1.03,1.01,.975);
    if(level>2.81 && level<2.89 && c.r>.97 && c.g>.97 && c.b>.9)glow+=.95;
 }
 bool dorm=(abs(p.x+32.)<25.35 && min(abs(p.y+81.),abs(p.y+110.))<7.35)
         || (abs(p.x-28.)<28.55 && min(abs(p.y+79.75),abs(p.y+111.25))<8.10)
         || (abs(p.x-110.)<10.35 && abs(p.y+79.)<8.35);
 if(dorm && wp.y<17.82){
    glow+=.27+.16*sunset;
    c*=mix(vec3(1.),vec3(1.045,1.01,.965),sunset);
    if(level>3.18 && level<3.39 && c.r>.95)glow+=.68;
 }
 if(west_hall){
    glow+=.32+.18*sunset;
    if(wn.y<-.95 && c.r>.93 && c.g>.93)glow+=.43;
 }
 if(wp.x>70.2 && wp.x<113.8 && wp.z> -59.8 && wp.z< -22.2 && wp.y<12.42){
    glow+=wp.y<7.22 ? .29 : .085;
    if(p.x>79.75 && p.x<89.31 && abs(abs(p.y+41.)-11.6)<2.64 && c.r>.74 && c.b>.72 && c.r<.90){
       vec2 q=vec2(p.x+wp.y*.45,p.y+wp.y*.27);
       float wave=sin(q.x*3.3+q.y*2.2+noise2(q*1.8)*4.+noise2(q*6.)*.52);
       c*=.99+.06*(noise2(q*3.)-.5)-.085*(1.-smoothstep(.015,.15,abs(wave)))*farfade;
       rough=.35;
       spec_amt=.52;
    }
    if(wn.y<-.95 && c.r>.92 && c.g>.91 && c.b<.93)glow+=.48;
    if(wp.x>110.5 && wp.y>7.8 && abs(wp.z+41.)<16.1)glow+=.28;
 }
 // Subtle warm sun and cool indirect light; soften bright paving and trim.
 c*=m*.91;
 c/=vec3(1.)+.085*max(c-vec3(.48),vec3(0.));
 if(wn.y>.95 && wp.y<.15 && high_detail>.5){
    float clouds=noise2(wp.xz*.034+vec2(.008,.004)*campus_time);
    c*=mix(vec3(.87,.91,.98),vec3(1.02,1.01,1.),smoothstep(.22,.83,clouds));
 }
 if(high_detail>.5 && length(bump_w)>.0001){
    NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bump_w,0.)).xyz);
 }
 ALBEDO=c;
 EMISSION=c*glow;
 ROUGHNESS=rough;
 SPECULAR=spec_amt;
 METALLIC=0.0;
}
void light(){
 float ndl=dot(NORMAL,LIGHT);
 float shade_amt=smoothstep(-.15,.65,ndl);
 float f=max(ndl,0.);
 // 严格保持原版整体亮度不洗白，同时强化向阳暖/背阴清透的建筑立体层次
 vec3 lit_tint=mix(vec3(.92,.95,1.03),vec3(1.03,1.01,.98),shade_amt);
 DIFFUSE_LIGHT+=LIGHT_COLOR*lit_tint*ATTENUATION*(.24*shade_amt+.76*f)/PI;
 // 仅对玻璃、湖面、光滑地砖赋予清晰柔和的太阳反射高光
 if(SPECULAR_AMOUNT>.22){
    vec3 H=normalize(LIGHT+VIEW);
    float ndh=max(dot(NORMAL,H),0.);
    float shininess=mix(145.,14.,clamp(ROUGHNESS,0.,1.));
    float fresnel=pow(1.-max(dot(NORMAL,VIEW),0.),4.);
    float spec=pow(ndh,shininess)*(1.-ROUGHNESS*.85)*(.30+.70*fresnel);
    SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*spec*SPECULAR_AMOUNT*.58;
 }
}
