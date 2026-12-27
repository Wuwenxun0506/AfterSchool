shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// 融合「参考视频治愈系 3D 清澈透底池塘」+「西南交大实时平面镜面倒影」的写实活水水面着色器：
// - 俯视近看：清澈半透明水体，柔和翠碧深度吸收，清晰透见水下 3D 鹅卵石、阳光焦散光网、摇曳水草与游动锦鲤
// - 平视远望：Schlick 物理菲涅尔自然增强实时镜像倒影，清晰映出湖心亭红柱金瓦、小桥、红砖楼与蓝天/晚霞
// - 动态细节：12波周期无缝微澜法线 + 多点自然扩散水面涟漪光环 + 细碎阳光高光

uniform sampler2D reflect_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform mat4 reflect_vp;
uniform float water_time = 0.0;
uniform float sunset = 0.0;
uniform float night=0.;
uniform float has_reflection = 1.0;
uniform vec3 sun_dir = vec3(0.42, 0.74, 0.52);

varying vec3 wp;

// 多个水面自然扩圈涟漪（像鱼儿吐泡或花瓣落水）
float water_ripples(vec2 xz, float t) {
	float sum = 0.0;
	vec2 centers[5] = vec2[5](
		vec2(36.2, -34.5),
		vec2(47.8, -37.0),
		vec2(35.0, -47.2),
		vec2(48.6, -49.5),
		vec2(45.2, -31.0)
	);
	for (int i = 0; i < 5; i++) {
		float ph = fract(t * 0.28 + float(i) * 0.213);
		float d = length(xz - centers[i]);
		float r = ph * 2.6;
		float ring = exp(-pow((d - r) * 9.5, 2.0)) * sin((d - r) * 24.0) * (1.0 - ph) * smoothstep(0.0, 0.08, ph);
		sum += ring;
	}
	return sum;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 view_w = normalize(CAMERA_POSITION_WORLD - wp);
	float dist_cam = length(CAMERA_POSITION_WORLD - wp);
	float wave_fade = 1.0 - smoothstep(14.0, 82.0, dist_cam);

	// 1. 双层错向微风波纹法线 + 局部扩圈涟漪扰动
	vec2 uv1 = wp.xz * 0.16 + vec2(water_time * 0.036, -water_time * 0.025);
	vec2 uv2 = wp.xz * 0.28 + vec2(-water_time * 0.030, water_time * 0.041);
	vec3 n1 = texture(normal_map, uv1).rgb * 2.0 - 1.0;
	vec3 n2 = texture(normal_map, uv2).rgb * 2.0 - 1.0;
	float rip = water_ripples(wp.xz, water_time) * wave_fade;
	vec2 slope = (n1.xy * 0.55 + n2.xy * 0.45) * (0.35 + 0.65 * wave_fade);
	vec3 wnorm = normalize(vec3(slope.x * 0.48 + rip * 0.14, 1.0, slope.y * 0.48 + rip * 0.14));

	// 2. 屏幕空间折射采样水下 3D 世界（鹅卵石、焦散光网、水草、游动锦鲤！）
	vec2 refr_uv = clamp(SCREEN_UV + (slope * 0.014 + vec2(rip * 0.006)) * wave_fade, vec2(0.002), vec2(0.998));
	vec3 underwater = texture(screen_tex, refr_uv).rgb;

	// 岸边浅水更清透，湖心略带柔和翡翠青绿水体吸收
	float sx = min(wp.x - 33.0, 51.0 - wp.x);
	float sz = min(wp.z + 53.0, -29.0 - wp.z);
	float shore = smoothstep(0.0, 3.6, min(sx, sz));
	vec3 tint_day = mix(vec3(0.84, 0.96, 0.92), vec3(0.54, 0.80, 0.78), shore);
	vec3 tint_dusk = mix(vec3(0.76, 0.76, 0.82), vec3(0.46, 0.56, 0.68), shore);
	vec3 deep_tint = mix(tint_day, tint_dusk, sunset);
	vec3 refracted = underwater * deep_tint + mix(vec3(0.02, 0.08, 0.09), vec3(0.02, 0.04, 0.07), sunset) * shore;

	// 3. 实时平面镜面反射（倒映湖心亭、小桥、红砖楼、天空云朵与黄昏灯火）
	vec4 clip = reflect_vp * vec4(wp, 1.0);
	vec2 ndc = clip.xy / max(clip.w, 0.0001);
	vec2 base_uv = vec2(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5);
	vec2 dist_uv = clamp(base_uv + (slope * 0.014 + vec2(rip * 0.012)) * (0.35 + 0.65 * wave_fade), vec2(0.004), vec2(0.996));
	vec3 refl_sample = texture(reflect_tex, dist_uv).rgb;

	vec3 rdir = reflect(-view_w, wnorm);
	float sky_h = clamp(rdir.y * 1.4, 0.0, 1.0);
	vec3 fallback_day = mix(vec3(0.60, 0.80, 0.94), vec3(0.25, 0.54, 0.86), pow(sky_h, 0.65));
	vec3 fallback_dusk = mix(vec3(0.92, 0.62, 0.42), vec3(0.26, 0.30, 0.52), pow(sky_h, 0.55));
	vec3 reflection = mix(mix(fallback_day, fallback_dusk, sunset), refl_sample, has_reflection);

	// 4. 真实水体 Schlick 菲涅尔平衡：
	//    低头俯视（ndv 高）-> fres 低 (~0.18)，清澈透底看见鹅卵石、焦散和锦鲤！
	//    远看平视（ndv 低）-> fres 高 (~0.78)，镜面般映出湖心亭、红砖楼与蓝天晚霞！
	float ndv = clamp(dot(wnorm, view_w), 0.0, 1.0);
	float fres = clamp(0.13 + 0.78 * pow(1.0 - ndv, 2.3), 0.14, 0.84);
	vec3 col = mix(refracted, reflection * mix(vec3(0.90, 0.96, 0.98), vec3(0.95, 0.90, 0.88), sunset), fres);

	// 5. 扩圈涟漪高光丝线 + 细腻阳光碎金闪烁
	float rip_ring = max(0.0, rip) * 0.24;
	vec3 sdir = normalize(sun_dir);
	vec3 H = normalize(sdir + view_w);
	float spec_sharp = pow(max(dot(wnorm, H), 0.0), 210.0);
	float spec_soft = pow(max(dot(wnorm, H), 0.0), 32.0) * 0.11;
	vec3 sun_col = mix(vec3(1.0, 0.98, 0.90), vec3(1.0, 0.78, 0.46), sunset);
	col += sun_col * (spec_sharp * 0.95 + spec_soft)*(1.-night) + vec3(0.88, 0.96, 0.96) * rip_ring;

	// 池岸湿润接触微暗
	float wet_rim = 1.-smoothstep(0.0, 0.24, min(sx, sz));
	col *= mix(1.0, 0.88, wet_rim);

	ALBEDO = vec3(0.0);
	EMISSION = col;
	ROUGHNESS = 0.06;
	SPECULAR = 0.5;
	METALLIC = 0.0;
}
