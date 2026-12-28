shader_type canvas_item;

uniform sampler2D tex1: source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 tex1_scale = vec2(1.0);
uniform vec2 tex1_offset = vec2(0.0);
uniform vec2 tex1_speed = vec2(0.0);
uniform float tex1_rotation = 0.0;
uniform float tex1_rotation_speed = 0.0;
uniform vec2 tex1_repeat_delay = vec2(0.0);
uniform bool tex1_clip_x = false;
uniform bool tex1_clip_y = false;

uniform sampler2D tex2: source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 tex2_scale = vec2(1.0);
uniform vec2 tex2_offset = vec2(0.0);
uniform vec2 tex2_speed = vec2(0.0);
uniform float tex2_rotation = 0.0;
uniform float tex2_rotation_speed = 0.0;
uniform vec2 tex2_repeat_delay = vec2(0.0);
uniform bool tex2_clip_x = false;
uniform bool tex2_clip_y = false;

// 0: Mix, 1: Multiply, 2: Add, 3: Screen
uniform int blend_mode = 0;
uniform float blend_amount = 1.0;

vec2 transform_uv(vec2 uv, vec2 scale, vec2 offset, vec2 speed, float rot, float rot_speed, vec2 repeat_delay, float time, out bool clipped, bool clip_x, bool clip_y) {
	vec2 current_offset = offset + (speed * time);
	float current_rot = rot + (rot_speed * time);
	
	vec2 centered_uv = uv - 0.5;
	
	float s = sin(current_rot);
	float c = cos(current_rot);
	mat2 rot_mat = mat2(vec2(c, -s), vec2(s, c));
	centered_uv = rot_mat * centered_uv;
	
	centered_uv /= scale;
	
	vec2 final_uv = centered_uv + 0.5 - current_offset;
	
	clipped = false;
	
	if (repeat_delay.x > 0.0) {
		final_uv.x = mod(final_uv.x, 1.0 + repeat_delay.x);
		if (final_uv.x > 1.0) clipped = true;
	}
	if (repeat_delay.y > 0.0) {
		final_uv.y = mod(final_uv.y, 1.0 + repeat_delay.y);
		if (final_uv.y > 1.0) clipped = true;
	}
	
	if (clip_x && (final_uv.x < 0.0 || final_uv.x > 1.0)) clipped = true;
	if (clip_y && (final_uv.y < 0.0 || final_uv.y > 1.0)) clipped = true;
	
	return final_uv;
}

void fragment() {
	bool clipped1 = false;
	vec2 uv1 = transform_uv(UV, tex1_scale, tex1_offset, tex1_speed, tex1_rotation, tex1_rotation_speed, tex1_repeat_delay, TIME, clipped1, tex1_clip_x, tex1_clip_y);
	
	bool clipped2 = false;
	vec2 uv2 = transform_uv(UV, tex2_scale, tex2_offset, tex2_speed, tex2_rotation, tex2_rotation_speed, tex2_repeat_delay, TIME, clipped2, tex2_clip_x, tex2_clip_y);
	
	vec4 c1 = clipped1 ? vec4(0.0) : texture(tex1, uv1);
	vec4 c2 = clipped2 ? vec4(0.0) : texture(tex2, uv2);
	
	vec4 out_color = c1;
	
	if (blend_mode == 0) {
		out_color = mix(c1, c2, c2.a * blend_amount);
	} else if (blend_mode == 1) {
		out_color = mix(c1, c1 * c2, blend_amount);
	} else if (blend_mode == 2) {
		out_color = mix(c1, min(c1 + c2, vec4(1.0)), blend_amount);
	} else if (blend_mode == 3) {
		out_color = mix(c1, vec4(1.0) - (vec4(1.0) - c1) * (vec4(1.0) - c2), blend_amount);
	}
	
	COLOR = out_color;
}
