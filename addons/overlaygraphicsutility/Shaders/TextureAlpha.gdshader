// A universal shader to be used on a scripted tagged color rect with the functionality of color switch and texture switch.

// GOURAV KADIAN
// VISHWANATH MISHRA


shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

group_uniforms clip_setting;
uniform bool clip = false;

// To propogate modulate
varying vec4 modulate;
void vertex() {
	modulate = COLOR;
}

// ==========================================
// BASE RGB SETTINGS
// ==========================================
group_uniforms texture_settings;
// 0 = Texture, 1 = Solid Color, 2 = Gradient, 3 = Border
// For Border mode: gradient_start = border color, gradient_end = center color
uniform int rgb_mode = 0; 
uniform vec4 solid_color : source_color = vec4(1.0);
uniform vec4 gradient_start : source_color = vec4(1.0);
uniform vec4 gradient_end : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// Bias: 1.0 is linear. > 1.0 pushes towards start color, < 1.0 pushes towards end color
uniform float gradient_bias : hint_range(0.1, 10.0) = 1.0;

uniform float border_left : hint_range(0.0, 1.0) = 0.05;
uniform float border_top : hint_range(0.0, 1.0) = 0.05;
uniform float border_right : hint_range(0.0, 1.0) = 0.05;
uniform float border_bottom : hint_range(0.0, 1.0) = 0.05;

uniform sampler2D tex_rgb: source_color, filter_linear_mipmap, repeat_enable;
uniform float tex_rgb_blur : hint_range(0.0, 5.0) = 0.0;
uniform float tex_rgb_sharpen : hint_range(0.0, 5.0) = 0.0;

uniform vec2 tex_rgb_scale = vec2(1.0);
uniform vec2 tex_rgb_offset = vec2(0.0);
uniform vec2 tex_rgb_speed = vec2(0.0);
uniform float tex_rgb_rotation = 0.0;
uniform float tex_rgb_rotation_speed = 0.0;
uniform vec2 tex_rgb_repeat_delay = vec2(0.0);
uniform bool tex_rgb_clip_x = false;
uniform bool tex_rgb_clip_y = false;
uniform bool tex_rgb_extend_x = false;
uniform bool tex_rgb_extend_y = false;

// ==========================================
// ALPHA MASK 1
// ==========================================
group_uniforms alpha_1_settings;
uniform bool use_alpha1 = true;
// Calculates true luminance for a proper black-and-white mask
uniform bool use_rgb_as_mask_1 = true;
uniform int alpha1_mode = 0; 
uniform vec4 alpha1_solid_color : source_color = vec4(1.0);
uniform vec4 alpha1_gradient_start : source_color = vec4(1.0);
uniform vec4 alpha1_gradient_end : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float alpha1_gradient_bias : hint_range(0.1, 10.0) = 1.0;
uniform float alpha1_border_left : hint_range(0.0, 1.0) = 0.05;
uniform float alpha1_border_top : hint_range(0.0, 1.0) = 0.05;
uniform float alpha1_border_right : hint_range(0.0, 1.0) = 0.05;
uniform float alpha1_border_bottom : hint_range(0.0, 1.0) = 0.05;
uniform sampler2D tex_alpha1: filter_linear_mipmap, repeat_enable;
uniform float tex_alpha1_blur : hint_range(0.0, 5.0) = 0.0;
uniform float tex_alpha1_sharpen : hint_range(0.0, 5.0) = 0.0;

uniform vec2 tex_alpha1_scale = vec2(1.0);
uniform vec2 tex_alpha1_offset = vec2(0.0);
uniform vec2 tex_alpha1_speed = vec2(0.0);
uniform float tex_alpha1_rotation = 0.0;
uniform float tex_alpha1_rotation_speed = 0.0;
uniform vec2 tex_alpha1_repeat_delay = vec2(0.0);
uniform bool tex_alpha1_clip_x = false;
uniform bool tex_alpha1_clip_y = false;
uniform bool tex_alpha1_extend_x = false;
uniform bool tex_alpha1_extend_y = false;

// ==========================================
// ALPHA MASK 2
// ==========================================
group_uniforms alpha_2_settings;
uniform bool use_alpha2 = false;
uniform bool use_rgb_as_mask_2 = true;
uniform int alpha2_mode = 0; 
uniform vec4 alpha2_solid_color : source_color = vec4(1.0);
uniform vec4 alpha2_gradient_start : source_color = vec4(1.0);
uniform vec4 alpha2_gradient_end : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float alpha2_gradient_bias : hint_range(0.1, 10.0) = 1.0;
uniform float alpha2_border_left : hint_range(0.0, 1.0) = 0.05;
uniform float alpha2_border_top : hint_range(0.0, 1.0) = 0.05;
uniform float alpha2_border_right : hint_range(0.0, 1.0) = 0.05;
uniform float alpha2_border_bottom : hint_range(0.0, 1.0) = 0.05;
uniform sampler2D tex_alpha2: filter_linear_mipmap, repeat_enable;
uniform float tex_alpha2_blur : hint_range(0.0, 5.0) = 0.0;
uniform float tex_alpha2_sharpen : hint_range(0.0, 5.0) = 0.0;

uniform vec2 tex_alpha2_scale = vec2(1.0);
uniform vec2 tex_alpha2_offset = vec2(0.0);
uniform vec2 tex_alpha2_speed = vec2(0.0);
uniform float tex_alpha2_rotation = 0.0;
uniform float tex_alpha2_rotation_speed = 0.0;
uniform vec2 tex_alpha2_repeat_delay = vec2(0.0);
uniform bool tex_alpha2_clip_x = false;
uniform bool tex_alpha2_clip_y = false;
uniform bool tex_alpha2_extend_x = false;
uniform bool tex_alpha2_extend_y = false;

// ==========================================
// ALPHA MASK 3
// ==========================================
group_uniforms alpha_3_settings;
uniform bool use_alpha3 = false;
uniform bool use_rgb_as_mask_3 = true;
uniform int alpha3_mode = 0; 
uniform vec4 alpha3_solid_color : source_color = vec4(1.0);
uniform vec4 alpha3_gradient_start : source_color = vec4(1.0);
uniform vec4 alpha3_gradient_end : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float alpha3_gradient_bias : hint_range(0.1, 10.0) = 1.0;
uniform float alpha3_border_left : hint_range(0.0, 1.0) = 0.05;
uniform float alpha3_border_top : hint_range(0.0, 1.0) = 0.05;
uniform float alpha3_border_right : hint_range(0.0, 1.0) = 0.05;
uniform float alpha3_border_bottom : hint_range(0.0, 1.0) = 0.05;
uniform sampler2D tex_alpha3: filter_linear_mipmap, repeat_enable;
uniform float tex_alpha3_blur : hint_range(0.0, 5.0) = 0.0;
uniform float tex_alpha3_sharpen : hint_range(0.0, 5.0) = 0.0;

uniform vec2 tex_alpha3_scale = vec2(1.0);
uniform vec2 tex_alpha3_offset = vec2(0.0);
uniform vec2 tex_alpha3_speed = vec2(0.0);
uniform float tex_alpha3_rotation = 0.0;
uniform float tex_alpha3_rotation_speed = 0.0;
uniform vec2 tex_alpha3_repeat_delay = vec2(0.0);
uniform bool tex_alpha3_clip_x = false;
uniform bool tex_alpha3_clip_y = false;
uniform bool tex_alpha3_extend_x = false;
uniform bool tex_alpha3_extend_y = false;


// =====================================================
// SHADOW SETTINGS
// =====================================================
group_uniforms Shadow;
uniform bool feature_drop_shadow = false;

// 0 = Directional, 1 = All-sides, 2 = Raw offset (Image mode only)
uniform int shadow_mode = 0;
uniform float shadow_angle    = 135.0;
// Distance in texture pixels (Image mode) or alpha-edge units 0..1 (Text mode)
uniform float shadow_distance = 6.0;
uniform vec2 shadow_offset_px = vec2(4.0, 4.0);

uniform vec4  shadow_color    : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float shadow_strength = 0.8;

uniform float shadow_blur : hint_range(0.0, 50.0) = 0.0;
uniform int shadow_samples : hint_range(1, 15) = 2;

uniform bool shadow_inner = false;
uniform bool shadow_only  = false;

// ==========================================
// HELPERS
// ==========================================
vec2 transform_uv(vec2 uv, vec2 scale, vec2 offset, vec2 speed, float rot, float rot_speed, vec2 repeat_delay, float time, out bool clipped, bool clip_x, bool clip_y, bool extend_x, bool extend_y) {
	vec2 current_offset = offset + (speed * time);
	float current_rot = (rot * (PI/180.0)) + ((rot_speed * (PI/180.0)) * time);
	
	vec2 centered_uv = uv - 0.5;
	
	float s = sin(current_rot);
	float c = cos(current_rot);
	mat2 rot_mat = mat2(vec2(c, -s), vec2(s, c));
	centered_uv = rot_mat * centered_uv;
	
	centered_uv /= scale;
	
	vec2 final_uv = centered_uv + 0.5 - current_offset;
	
	clipped = false;
	
	if (extend_x) final_uv.x = clamp(final_uv.x, 0.0, 1.0);
	if (extend_y) final_uv.y = clamp(final_uv.y, 0.0, 1.0);
	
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

vec4 sample_texture_fx(sampler2D tex, vec2 uv, float blur, float sharpen) {
	if (blur > 0.0) {
		// 25-tap software box blur
		vec2 texel = 1.0 / vec2(textureSize(tex, 0));
		vec4 col = vec4(0.0);
		for (int x = -2; x <= 2; x++) {
			for (int y = -2; y <= 2; y++) {
				col += texture(tex, uv + vec2(float(x), float(y)) * texel * blur);
			}
		}
		return col / 25.0;
		
	} else if (sharpen > 0.0) {
		// 5-tap Laplacian sharpen filter
		vec2 px = 1.0 / vec2(textureSize(tex, 0));
		vec4 col = texture(tex, uv);
		vec4 u = texture(tex, uv + vec2(0.0, -px.y));
		vec4 d = texture(tex, uv + vec2(0.0, px.y));
		vec4 l = texture(tex, uv + vec2(-px.x, 0.0));
		vec4 r = texture(tex, uv + vec2(px.x, 0.0));
		
		return clamp(col * (1.0 + 4.0 * sharpen) - (u + d + l + r) * sharpen, 0.0, 1.0);
	}
	// Fallback to standard sample
	return texture(tex, uv);
}

// ==========================================
// CORE EVALUATION
// ==========================================
void get_final_color_and_alpha(vec2 uv, float time, out vec4 out_rgb, out float out_alpha) {
	// --- RGB BASE ---
	bool clipped_rgb = false;
	vec2 uv_rgb = transform_uv(uv, tex_rgb_scale, tex_rgb_offset, tex_rgb_speed, tex_rgb_rotation, tex_rgb_rotation_speed, tex_rgb_repeat_delay, time, clipped_rgb, tex_rgb_clip_x, tex_rgb_clip_y, tex_rgb_extend_x, tex_rgb_extend_y);
	
	vec4 c_rgb = vec4(0.0);
	if (!clipped_rgb) {
		if (rgb_mode == 0) {
			c_rgb = sample_texture_fx(tex_rgb, uv_rgb, tex_rgb_blur, tex_rgb_sharpen);
		} else if (rgb_mode == 1) {
			c_rgb = solid_color;
		} else if (rgb_mode == 2) {
			float t = clamp(uv_rgb.x, 0.0, 1.0);
			t = pow(t, gradient_bias); 
			c_rgb = mix(gradient_start, gradient_end, t);
		} else if (rgb_mode == 3) {
			if (uv_rgb.x < border_left || uv_rgb.x > 1.0 - border_right || uv_rgb.y < border_top || uv_rgb.y > 1.0 - border_bottom) {
				c_rgb = gradient_start;
			} else {
				c_rgb = gradient_end;
			}
		}
	}
	
	float final_alpha = 1.0;
	
	// --- ALPHA 1 ---
	if (use_alpha1) {
		bool clipped_alpha1 = false;
		vec2 uv_alpha1 = transform_uv(uv, tex_alpha1_scale, tex_alpha1_offset, tex_alpha1_speed, tex_alpha1_rotation, tex_alpha1_rotation_speed, tex_alpha1_repeat_delay, time, clipped_alpha1, tex_alpha1_clip_x, tex_alpha1_clip_y, tex_alpha1_extend_x, tex_alpha1_extend_y);
		
		if (clipped_alpha1) {
			final_alpha *= 0.0;
		} else {
			vec4 c_a1 = vec4(0.0);
			if (alpha1_mode == 0) {
				c_a1 = sample_texture_fx(tex_alpha1, uv_alpha1, tex_alpha1_blur, tex_alpha1_sharpen);
			} else if (alpha1_mode == 1) {
				c_a1 = alpha1_solid_color;
			} else if (alpha1_mode == 2) {
				float t = clamp(uv_alpha1.x, 0.0, 1.0);
				t = pow(t, alpha1_gradient_bias);
				c_a1 = mix(alpha1_gradient_start, alpha1_gradient_end, t);
			} else if (alpha1_mode == 3) {
				if (uv_alpha1.x < alpha1_border_left || uv_alpha1.x > 1.0 - alpha1_border_right || uv_alpha1.y < alpha1_border_top || uv_alpha1.y > 1.0 - alpha1_border_bottom) {
					c_a1 = alpha1_gradient_start;
				} else {
					c_a1 = alpha1_gradient_end;
				}
			}
			float a1 = use_rgb_as_mask_1 ? dot(c_a1.rgb, vec3(0.299, 0.587, 0.114)) : c_a1.a;
			final_alpha *= a1;
		}
	}
	
	// --- ALPHA 2 ---
	if (use_alpha2) {
		bool clipped_alpha2 = false;
		vec2 uv_alpha2 = transform_uv(uv, tex_alpha2_scale, tex_alpha2_offset, tex_alpha2_speed, tex_alpha2_rotation, tex_alpha2_rotation_speed, tex_alpha2_repeat_delay, time, clipped_alpha2, tex_alpha2_clip_x, tex_alpha2_clip_y, tex_alpha2_extend_x, tex_alpha2_extend_y);
		
		if (clipped_alpha2) {
			final_alpha *= 0.0;
		} else {
			vec4 c_a2 = vec4(0.0);
			if (alpha2_mode == 0) {
				c_a2 = sample_texture_fx(tex_alpha2, uv_alpha2, tex_alpha2_blur, tex_alpha2_sharpen);
			} else if (alpha2_mode == 1) {
				c_a2 = alpha2_solid_color;
			} else if (alpha2_mode == 2) {
				float t = clamp(uv_alpha2.x, 0.0, 1.0);
				t = pow(t, alpha2_gradient_bias);
				c_a2 = mix(alpha2_gradient_start, alpha2_gradient_end, t);
			} else if (alpha2_mode == 3) {
				if (uv_alpha2.x < alpha2_border_left || uv_alpha2.x > 1.0 - alpha2_border_right || uv_alpha2.y < alpha2_border_top || uv_alpha2.y > 1.0 - alpha2_border_bottom) {
					c_a2 = alpha2_gradient_start;
				} else {
					c_a2 = alpha2_gradient_end;
				}
			}
			float a2 = use_rgb_as_mask_2 ? dot(c_a2.rgb, vec3(0.299, 0.587, 0.114)) : c_a2.a;
			final_alpha *= a2;
		}
	}
	
	// --- ALPHA 3 ---
	if (use_alpha3) {
		bool clipped_alpha3 = false;
		vec2 uv_alpha3 = transform_uv(uv, tex_alpha3_scale, tex_alpha3_offset, tex_alpha3_speed, tex_alpha3_rotation, tex_alpha3_rotation_speed, tex_alpha3_repeat_delay, time, clipped_alpha3, tex_alpha3_clip_x, tex_alpha3_clip_y, tex_alpha3_extend_x, tex_alpha3_extend_y);
		
		if (clipped_alpha3) {
			final_alpha *= 0.0;
		} else {
			vec4 c_a3 = vec4(0.0);
			if (alpha3_mode == 0) {
				c_a3 = sample_texture_fx(tex_alpha3, uv_alpha3, tex_alpha3_blur, tex_alpha3_sharpen);
			} else if (alpha3_mode == 1) {
				c_a3 = alpha3_solid_color;
			} else if (alpha3_mode == 2) {
				float t = clamp(uv_alpha3.x, 0.0, 1.0);
				t = pow(t, alpha3_gradient_bias);
				c_a3 = mix(alpha3_gradient_start, alpha3_gradient_end, t);
			} else if (alpha3_mode == 3) {
				if (uv_alpha3.x < alpha3_border_left || uv_alpha3.x > 1.0 - alpha3_border_right || uv_alpha3.y < alpha3_border_top || uv_alpha3.y > 1.0 - alpha3_border_bottom) {
					c_a3 = alpha3_gradient_start;
				} else {
					c_a3 = alpha3_gradient_end;
				}
			}
			float a3 = use_rgb_as_mask_3 ? dot(c_a3.rgb, vec3(0.299, 0.587, 0.114)) : c_a3.a;
			final_alpha *= a3;
		}
	}
	
	out_rgb = c_rgb;
	out_alpha = c_rgb.a * final_alpha;
}

float get_final_alpha(vec2 uv, float time) {
	vec4 unused_rgb;
	float a;
	get_final_color_and_alpha(uv, time, unused_rgb, a);
	return a;
}

// =====================================================
// SHADOW HELPERS
// =====================================================
vec2 get_shadow_offset(vec2 texel) {
	if (shadow_mode == 2) return shadow_offset_px * texel;
	if (shadow_mode == 1) return vec2(0.0);
	float rad = radians(shadow_angle);
	return vec2(cos(rad), sin(rad)) * shadow_distance * texel;
}

float get_shadow_alpha(vec2 uv, vec2 texel, float time) {
	vec2 offset = get_shadow_offset(texel);
	vec2 base_uv = uv - offset;
	
	if (shadow_blur > 0.0) {
		float a = 0.0;
		int samples = max(1, shadow_samples);
		float total_taps = pow(float(samples * 2 + 1), 2.0);
		float step_size = shadow_blur / float(samples);
		
		for (int x = -15; x <= 15; x++) {
			if (x < -samples) continue;
			if (x > samples) break;
			for (int y = -15; y <= 15; y++) {
				if (y < -samples) continue;
				if (y > samples) break;
				a += get_final_alpha(base_uv + vec2(float(x), float(y)) * texel * step_size, time);
			}
		}
		return a / total_taps;
	}
	
	return get_final_alpha(base_uv, time);
}

vec4 composite_over(vec4 bg, vec4 fg) {
	float out_a = fg.a + bg.a * (1.0 - fg.a);
	vec3  out_rgb = vec3(0.0);
	if (out_a > 0.0001) {
		out_rgb = (fg.rgb * fg.a + bg.rgb * bg.a * (1.0 - fg.a)) / out_a;
	}
	return vec4(out_rgb, out_a);
}

// ==========================================
// FRAGMENT
// ==========================================
void fragment() {
	vec4 main_rgb;
	float main_alpha;
	get_final_color_and_alpha(UV, TIME, main_rgb, main_alpha);
	
	vec4 shadow_col = vec4(0.0);
	if (feature_drop_shadow) {
		vec2 texel = vec2(0.001); // Fixed generic scale for UI rects
		if (rgb_mode == 0) {
			vec2 t_size = vec2(textureSize(tex_rgb, 0));
			if (t_size.x > 1.0 && t_size.y > 1.0) {
				texel = 1.0 / t_size;
			}
		}
		
		float sa = get_shadow_alpha(UV, texel, TIME);
		sa *= shadow_strength * shadow_color.a;
		sa = clamp(sa, 0.0, 1.0);
		
		if (shadow_inner) sa *= main_alpha;
		shadow_col = vec4(shadow_color.rgb, sa);
	}
	
	vec4 sprite_col = shadow_only ? vec4(0.0) : vec4(main_rgb.rgb, main_alpha);
	vec4 col = composite_over(shadow_col, sprite_col);
	
	COLOR = col;
	COLOR *= modulate;
	
	// Clip Settings (Screen Texture blending)
	if (clip) {
		vec4 c = texture(screen_texture, SCREEN_UV);
		COLOR.rgb = c.rgb;
		COLOR.a *= c.a;
	}
}