// แดดแบบภาพวาด ใส่ต่อจาก painted.gdshaderinc ในทุก shader ที่รับแสง
// ด้านโดนแดดกับด้านเงาแยกกันชัดแต่รอยต่อนุ่ม ในเงาเหลือแต่แสงฟ้าที่ Daylight.SHADE ตั้งไว้

// เมฆลอยผ่าน เงาของเมฆเป็นหย่อมกว้างบนทุ่งและหลังคา
global uniform sampler2D cloud_map : filter_linear, repeat_enable;
// xy ลอยไปแล้วเท่าไร z เมฆมากแค่ไหน 0 ฟ้าใส 1 ครึ้ม
global uniform vec3 clouds;

// ใต้เมฆยังเหลือแดดเท่านี้ น้ำสว่างกว่าพื้นเพราะสะท้อนฟ้า
#ifndef UNDER_CLOUD
#define UNDER_CLOUD 0.30
#endif

// 1 แดดเต็ม 0 ใต้เมฆ
float open_sky(vec3 at) {
	vec2 spot = at.xz - sun_way.xz * at.y / max(sun_way.y, 0.2) - clouds.xy;
	float cloud = textureLod(cloud_map, spot * 0.0052, 0.0).r * 0.78 + textureLod(cloud_map, spot.yx * 0.017 + 0.3, 0.0).r * 0.22;
	float edge = mix(0.72, 0.40, clouds.z);
	return 1.0 - smoothstep(edge - 0.045, edge + 0.055, cloud);
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		// โปรแกรมบวกแสงของดวงอาทิตย์ทีหลังบนสีที่ตาเห็นแล้ว ยกกำลังสองจึงไล่จากสว่างไปเงาเท่าๆ กัน
		vec4 seen = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, FRAGCOORD.z) * 2.0 - 1.0, 1.0);
		// ภาพหน้าคนและโต๊ะแผนที่มีไฟของตัวเอง ไม่มีเมฆ
		bool is_sun = dot((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz, sun_way) > 0.9995;
		float sky = is_sun ? open_sky((INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz) : 1.0;
		float lit = smoothstep(-0.12, 0.52, facing) * ATTENUATION * mix(UNDER_CLOUD, 1.0, sky);
		DIFFUSE_LIGHT += LIGHT_COLOR * lit * lit / PI;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * max(facing + 1.0, 0.0) * 0.25 / PI;
	}
}
