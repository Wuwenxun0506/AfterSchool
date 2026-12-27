shader_type spatial;
render_mode cull_disabled;
uniform sampler2D shade : filter_linear_mipmap,repeat_disable;
uniform sampler2D pave_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
varying vec3 wn;
varying vec4 paint;
uniform float sunset=0.0;
uniform float night=0.0;
uniform float dusk=0.0;
uniform sampler2D sky_day: source_color,filter_linear,repeat_enable;
uniform sampler2D sky_late: source_color,filter_linear,repeat_enable;
uniform float campus_time=0.0;
uniform float high_detail=1.0;
uniform vec3 sun_dir=vec3(0.42,0.74,0.52);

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
 vec2 e=(1.-smoothstep(vec2(size),vec2(size)+fw,f))*clamp(vec2(size*3.)/fw,.15,1.);
 float alias_fade=1.-smoothstep(.08,.35,max(fw.x,fw.y));
 return max(e.x,e.y)*alias_fade;
}
void vertex(){
 float cam_d=distance(CAMERA_POSITION_WORLD,VERTEX);
 float far_sep=smoothstep(12.,85.,cam_d);
 // 1. 地面多层薄片远距高度分离，根治地面 Z-Fighting
 if (VERTEX.y>0.0 && VERTEX.y<.14 && NORMAL.y>.99) {
   VERTEX.y+=VERTEX.y*.78*smoothstep(16.,88.,cam_d);
 }
 // 2. 教学楼立面紧贴薄片（窗格条/玻璃/窗框/内墙粉刷层）分层法线微推，根治教学楼远景一闪一闪穿模
 if (abs(NORMAL.y)<.15 && VERTEX.y>.5 && far_sep>.001) {
   vec3 vc=COLOR.rgb;
   float push=0.0;
   if (vc.r>.92 && vc.g>.92 && vc.b>.90) {
      push=0.030;
   } else if (vc.b>vc.r+.121 && vc.b>vc.g+.035 && vc.r>.15 && vc.r<.53) {
      push=0.020;
   } else if (vc.r>.75 && vc.g>.70 && vc.b>.60) {
      push=0.011;
   }
   if (push>0.0) {
      VERTEX+=NORMAL*(push*far_sep);
   }
 }
 if(VERTEX.y>17.8 && VERTEX.z>64.8 && VERTEX.z<65.4 && COLOR.g<.21 && COLOR.r>.81){
   VERTEX.z+=sin(campus_time*3.7+VERTEX.x*3.)*.154;
 }
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX * NORMAL);
 paint=COLOR;
}
void fragment(){
 // 1. 湖面平面镜像相机位于水面下方（y < 0.02）向上仰视时，剔除湖面平齐及以下地面片元，确保倒影清晰零遮挡！
 if (CAMERA_POSITION_WORLD.y < 0.02 && wp.y < 0.075) discard;

 vec3 c=paint.rgb;
 vec3 a=abs(wn);
 vec2 p=wp.xz;
 // 2. 精准挖穿原版湖心亭水池内的所有水平底板层（缩湖后 18x24m：x∈[33,51], z∈[-53,-29]），彻底露出向下深 1.28m 的真 3D 活水池塘！
 bool in_pond_box = p.x > 33.02 && p.x < 50.98 && p.y > -52.98 && p.y < -29.02;
 if (in_pond_box) {
    if (a.y > 0.96 && wp.y < 0.068) discard;
    bool on_bridge = abs(p.x - 42.0) < 1.95 && p.y > -53.5 && p.y < -28.5;
    bool on_pavilion = length(p - vec2(42.0, -41.0)) < 4.35;
    if (!on_bridge && !on_pavilion && wp.y > 0.055 && wp.y < 0.42) {
       bool is_old_pad = c.g > c.r + 0.08 && c.g > c.b + 0.05;
       bool is_old_bud = c.r > 0.82 && c.b > 0.65 && c.r > c.g + 0.12;
       if (is_old_pad || is_old_bud) discard;
    }
 }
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
 bool west_wing=abs(p.x+112.)<10.64 && p.y>62.54 && p.y<92.48;
 bool south_wing=p.x> -110. && p.x< -58. && abs(p.y-108.5)<4.96;
 school=school || ((west_wing || south_wing) && wp.y<14.4);
 float level=mod(wp.y,3.6);
 bool lantern=abs(wp.y-5.285)<.308 && paint.r>.99 && abs(paint.g-.957)<.007 && abs(paint.b-.671)<.007;
 vec3 radiance=vec3(0.);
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
    float fine=noise2(p*10.5);
    if (c.r>.64 && c.b>.49 && c.g>.54) {
       // 广场暖色地砖：融合 Poly Haven CC0 真实石板微纹理（严格保住原版暖色调）
       vec2 tile=p*vec2(1.1,1.65);
       tile.x+=.5*mod(floor(tile.y),2.);
       c*=.905+.062*hash(floor(tile))-.115*edge(tile,.006)*farfade;
       if(high_detail>.5){
          float pt=dot(texture(pave_tex,p*.22).rgb,vec3(.3,.59,.11));
          float pt2=dot(texture(pave_tex,p*.065+vec2(.31,.17)).rgb,vec3(.3,.59,.11));
          float detail=mix(pt,pt2,.35);
          c*=mix(1.0,0.82+0.36*detail,0.45*farfade+0.15);
       } else {
          c+=(coarse-.5)*.032+(fine-.5)*.024*farfade;
       }
       if(high_detail>.5){
          float seams=edge(tile,.005)*farfade;
          float grain=texture(pave_tex,p*.34).r;
          c*=.91+.19*grain-.047*seams;
          rough=clamp(.72-.22*grain+.25*seams,.48,.95);
          spec_amt=.24;
       } else rough=.76;
       spec_amt=.26;
       if(high_detail>.5 && farfade>.08){
          float bx=noise2(p*5.5+vec2(.05,0.))-noise2(p*5.5-vec2(.05,0.));
          float bz=noise2(p*5.5+vec2(0.,.05))-noise2(p*5.5-vec2(0.,.05));
          bump_w=vec3(bx,0.,bz)*.11*farfade;
       }
    } else if(c.b>c.r+.16 && c.g>c.r+.22 && wp.y>.054 && p.x>30. && p.x<54. && p.y< -26. && p.y> -56.) {
       // 湖心亭真实湖底（水面由独立的实时平面镜面反射节点 lake_water.gd 在 y=0.072 渲染）
       c=vec3(.04,.18,.20)*(.85+.25*coarse);
       rough=.90;
       spec_amt=.05;
    } else if (c.g>c.r+.07) {
       // 校园草坪与球场草皮：融合 Poly Haven CC0 真实航拍草坪多尺度肌理（消除重复感与塑料平感）
       if(high_detail>.5){
          vec3 g1=texture(grass_tex,p*.11).rgb;
          vec3 g2=texture(grass_tex,vec2(-p.y,p.x)*.052).rgb;
          float gl=dot(mix(g1,g2,.40),vec3(.3,.59,.11));
          c*=mix(vec3(.78,.91,.96),vec3(1.03,1.05,.88),coarse);
          c*=mix(0.84,1.16,clamp(gl*1.35,0.0,1.0));
       } else {
          c*=mix(vec3(.77,.91,.98),vec3(1.02,1.04,.88),coarse);
          c*=.92+.12*coarse+.05*noise2(p*3.2)+.04*(fine-.5)*farfade;
       }
       rough=.92;
       spec_amt=.10;
    } else if(c.r<.64) {
       // 柏油马路：融合 Poly Haven CC0 真实沥青颗粒子细节
       if(high_detail>.5){
          float a1=dot(texture(asphalt_tex,p*.19).rgb,vec3(.3,.59,.11));
          float a2=dot(texture(asphalt_tex,p*.06).rgb,vec3(.3,.59,.11));
          float ad=mix(a1,a2,.35);
          c*=vec3(.93,.975,1.02)*(0.76+0.44*ad);
       } else {
          float asphalt=fbm2(p*2.8);
          c*=vec3(.93,.975,1.02);
          c*=.84+.085*coarse+.055*(asphalt-.5)*farfade;
       }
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
       // 写实红砖墙：保住浓郁红砖原色 + 砖块自然色差 + 柔和水泥灰缝 + 楼层檐口自然压暗
       vec2 br=wall*vec2(2.6,5.8);
       br.x+=.5*mod(floor(br.y),2.);
       float brick_var=hash(floor(br));
       float gap=edge(br,.014);
       c*=mix(vec3(.92,.90,.91),vec3(1.05,1.01,.98),brick_var)*farfade + (1.-farfade);
       c*=vec3(.943,.876,.851);
       if(high_detail>.5){
          float clay=noise2(wall*44.)-.5;
          c*=1.+(.12*clay+.045*(brick_var-.5))*farfade;
          c*=.88+.12*smoothstep(.0,.25,3.6-level);
       }
       c=mix(c,vec3(.76,.73,.69),gap*.25*farfade);
       c*=mix(vec3(.80,.72,.72),vec3(1.),bottom);
       c*=.95+.05*smoothstep(0.,.38,level);
       c+=.022*(fbm2(wall*1.4)-.5);
       rough=.88;
       spec_amt=.14;
       if(high_detail>.5 && farfade>.08){
          float bw=(noise2(wall*32.)-.5)*.14;
          vec2 bevel=fract(br)-.5;
          vec2 ridge=sign(bevel)*smoothstep(vec2(.425),vec2(.488),abs(bevel))*(1.-gap)*.32;
          bump_w=(a.z>.5?vec3(ridge,0.):vec3(0.,ridge.y,ridge.x))*farfade;
          bump_w+=(a.z>.5 ? vec3(bw,0.,0.) : vec3(0.,0.,bw))*farfade;
       }
    } else if(c.b>c.r+.121 && c.b>c.g+.035 && c.r>.15 && c.r<.53) {
       // 写实建筑玻璃窗（借鉴 swjtu-3d 建筑窗格绘制层次）：
       // 窗洞纵深渐变 + 随机半拉米灰百叶窗/窗帘 + 清晰细窗框凹影 + 天空反光 + 黄昏教室暖灯
       float h=smoothstep(.6,16.,wp.y);
       vec2 cell_id=floor(wall/vec2(1.45,3.6));
       vec2 cell_uv=fract(wall/vec2(1.45,3.6));
       float room_r=hash(cell_id);
       float win_v=clamp((fract(wp.y/3.6)-0.18)/0.64,0.0,1.0);

       // 1. 窗内深邃纵深渐变（上深下透）与天空柔和倒影
       vec2 uv=wall*vec2(.14,.28);
       float sky=smoothstep(.40,.58,fbm2(uv+VIEW.xy*.35));
       vec3 interior_grad=mix(vec3(.13,.22,.28),vec3(.24,.39,.48),smoothstep(0.0,0.85,win_v));
       vec3 reflected=mix(vec3(.16,.30,.40),vec3(.48,.74,.92),h);
       c=mix(interior_grad,reflected,.56)+.09*sky;

       // 2. 随机 42% 窗户半拉柔和米灰窗帘/百叶窗（打破千窗一面的平面感）
       float has_blind=step(.58,room_r);
       float blind_h=0.35+0.48*fract(room_r*7.3);
       float in_blind=has_blind*step(1.0-blind_h,win_v);
       float slat=0.92+0.08*sin(wp.y*34.0);
       c=mix(c,vec3(.74,.73,.68)*slat,in_blind*0.46*(1.0-sunset*0.6));

       // 3. 窗洞顶部凹陷阴影 + 细窗格铝框与 1px 暗影
       float top_recess=smoothstep(0.76,0.96,win_v);
       c*=mix(1.0,0.72,top_recess);
       float mullion_x=1.0-smoothstep(0.0,0.032,min(cell_uv.x,1.0-cell_uv.x));
       float mullion_y=1.0-smoothstep(0.0,0.025,abs(win_v-0.68));
       float mullion=max(mullion_x,mullion_y)*farfade;
       c=mix(c,vec3(.82,.81,.76),mullion*0.58);

       // 4. 斜向清透玻璃高光带
       float streak=fract(wall.x*.27-wall.y*.16+VIEW.x*.11);
       if(high_detail>.5){
          vec3 wr=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
          vec2 sky_uv=vec2(fract(.5-atan(wr.x,-wr.z)/TAU),acos(clamp(wr.y,-1.,1.))/PI);
          float graz=pow(1.-abs(dot(NORMAL,VIEW)),3.);
          vec3 clouds=mix(texture(sky_day,sky_uv).rgb,texture(sky_late,sky_uv).rgb,dusk);
          float reflection=(.18+.32*graz)*smoothstep(-.16,.35,wr.y);
          c=mix(c*.82,clouds*vec3(.62,.76,.86),reflection);
          radiance+=clouds*reflection*.32*(1.-night);
       } else c+=.055*smoothstep(.88,.91,streak);

       // 5. 黄昏/晚间教学楼与宿舍楼点亮温暖分层的室内灯火
       if(sunset>.001){
          float room_seed=hash(floor(wall/vec2(3.5,3.6)));
          float lit_room=smoothstep(.15+room_seed*.95,.36+room_seed*.95,sunset);
          float lamp_grad=0.68+0.42*smoothstep(.15,.85,win_v);
          vec3 warm_lamp=mix(vec3(1.0,.76,.36),vec3(1.0,.88,.58),fract(room_seed*13.7))*lamp_grad;
          c=mix(c,warm_lamp,lit_room*.80);
          glow=.04+lit_room*.62;
       } else {
          glow=.02;
       }
       rough=.12;
       spec_amt=.58;
    } else if(c.r>.42 && c.r<.6 && c.g<.4) {
       c*=.92+.13*fbm2(wall*2.4)-.12*edge(wall*vec2(.55,1.3),.005)*farfade;
       rough=.86;
    } else if(c.r>.75 && c.g>.70 && c.b>.60) {
       c*=.94+.045*(fbm2(wall*2.2)-.5)*farfade;
       rough=.86;
       spec_amt=.16;
    }
    m*=mix(.82,1.,smoothstep(0.,.65,wp.y));
 } else if (c.g>c.r+.04 && c.g>c.b+.025){
    c*=mix(vec3(.65,.77,.78),vec3(1.12,1.09,.86),.5+.5*wn.y);
    c*=.95+.09*noise2(p*2.);
    m*=.91+.09*bottom;
    rough=.88;
    spec_amt=.16;
 }
 // 教学楼与宿舍楼室内柔和采光与晚间灯管
 if(school){
    float window_dist=abs(p.y-(p.y>10. ? 26. : -3.));
    if(west_wing)window_dist=abs(abs(p.x+112.)-6.1);
    else if(south_wing)window_dist=abs(p.y-108.5);
    float daylight=smoothstep(.1,4.85,window_dist);
    glow+=.205+.27*daylight+.21*sunset;
    if(high_detail>.5){
       float bounce=mix(.94,1.09,daylight);
       if(wn.y>.9)bounce+=.105;
       if(wn.y<-.9)bounce-=.08;
       glow*=bounce;
       if(a.y<.1) c*=.85+.15*smoothstep(.0,.48,min(level,3.6-level));
       if(wn.y>.95 && level>.55 && level<1.18 && c.r>c.b+.085){
          vec2 grain_uv=west_wing ? p.yx : p;
          c*=.95+.1*noise2(grain_uv*vec2(74.,5.));
          rough=.51;
       }
    }
    if (wn.y>.9 && level>.55 && level<1.18) {
       float reflected_sky=.5+.5*cos(wp.x*1.8);
       c*=mix(vec3(1.),vec3(1.08,1.045,.985),daylight*reflected_sky);
    }
    if(wn.y>.98)glow+=.066+.08*sunset;
    c*=mix(vec3(1.03,1.01,.975),vec3(1.07,1.01,.90),sunset);
    if(level>2.88 && level<2.95 && paint.r>.99 && paint.g>.99 && paint.b>.91)radiance+=vec3(1.,.94,.80)*(.58+.38*sunset);
 }
 bool dorm=(abs(p.x+32.)<25.35 && min(abs(p.y+81.),abs(p.y+110.))<7.35)
         || (abs(p.x-28.)<28.55 && min(abs(p.y+79.75),abs(p.y+111.25))<8.10)
         || (abs(p.x-110.)<10.35 && abs(p.y+79.)<8.35);
 if(dorm && wp.y<17.82){
    glow+=.27+.28*sunset;
    c*=mix(vec3(1.),vec3(1.06,1.00,.93),sunset);
    if(level>3.18 && level<3.39 && c.r>.95)glow+=.68+.55*sunset;
 }
 if(west_hall){
    glow+=.32+.24*sunset;
    if(wn.y<-.95 && c.r>.93 && c.g>.93)glow+=.43+.35*sunset;
 }
 if(wp.x>70.2 && wp.x<113.8 && wp.z> -59.8 && wp.z< -22.2 && wp.y<12.42){
    glow+=wp.y<7.22 ? (.29+.20*sunset) : .085;
    if(p.x>79.75 && p.x<89.31 && abs(abs(p.y+41.)-11.6)<2.64 && c.r>.74 && c.b>.72 && c.r<.90){
       vec2 q=vec2(p.x+wp.y*.45,p.y+wp.y*.27);
       float wave=sin(q.x*3.3+q.y*2.2+noise2(q*1.8)*4.+noise2(q*6.)*.52);
       c*=.99+.06*(noise2(q*3.)-.5)-.085*(1.-smoothstep(.015,.15,abs(wave)))*farfade;
       rough=.35;
       spec_amt=.52;
    }
    if(wn.y<-.95 && c.r>.92 && c.g>.91 && c.b<.93)glow+=.48+.30*sunset;
    if(wp.x>110.5 && wp.y>7.8 && abs(wp.z+41.)<16.1)glow+=.28;
 }
 if(lantern)radiance+=vec3(1.,.81,.43)*sunset*1.32;
 if(high_detail>.5 && abs(p.x-42.)<1.71 && abs(p.y+41.)<12.4 && abs(p.y+41.)>3.9 && wp.y<.7 && wn.y>.96){
    vec2 uv=p*vec2(2.,85.);
    c*=.903+.17*noise2(uv+noise2(p*1.6)*3.);
    rough=.52;
 }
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
 EMISSION=c*glow+radiance;
 ROUGHNESS=rough;
 SPECULAR=spec_amt;
 METALLIC=0.0;
}
void light(){
 float ndl=dot(NORMAL,LIGHT);
 float shade_amt=smoothstep(-.15,.65,ndl);
 float f=max(ndl,0.);
 vec3 lit_tint=mix(vec3(.92,.95,1.03),vec3(1.03,1.01,.98),shade_amt);
 DIFFUSE_LIGHT+=LIGHT_COLOR*lit_tint*ATTENUATION*(.24*shade_amt+.76*f)/PI;
 if(SPECULAR_AMOUNT>.22){
    vec3 H=normalize(LIGHT+VIEW);
    float ndh=max(dot(NORMAL,H),0.);
    float shininess=mix(145.,14.,clamp(ROUGHNESS,0.,1.));
    float fresnel=pow(1.-max(dot(NORMAL,VIEW),0.),4.);
    float spec=pow(ndh,shininess)*(1.-ROUGHNESS*.9)*(.11+.59*fresnel)*smoothstep(0.,.18,ndl);
    SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*spec*SPECULAR_AMOUNT*.58;
 }
}
