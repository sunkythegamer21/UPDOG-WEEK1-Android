package funkin.objects.shader;

import flixel.system.FlxAssets.FlxShader;

class ColorSwap
{
	/**
	 * shared = true: instead of owning a shader, the ColorSwap borrows one from a pool keyed by its current
	 * values (hue / saturation / brightness / alpha / flash). Notes with the same values then use the SAME shader
	 * instance, so Flixel can draw them in one batch and no new shader has to be built for every note.
	 */
	public var shared(default, null):Bool = false;

	var _own:ColorSwapShader;
	var _cur:ColorSwapShader;
	var _dirty:Bool = true;

	public var shader(get, never):ColorSwapShader;
	public var hue(default, set):Float = 0;
	public var saturation(default, set):Float = 0;
	public var brightness(default, set):Float = 0;
	public var daAlpha(default, set):Float = 1;
	public var flash(default, set):Float = 0;

	private function set_daAlpha(value:Float)
	{
		if (value != daAlpha)
			_dirty = true;
		daAlpha = value;
		if (!shared)
			_own.daAlpha.value[0] = daAlpha;
		return daAlpha;
	}

	private function set_flash(value:Float)
	{
		if (value != flash)
			_dirty = true;
		flash = value;
		if (!shared)
			_own.flash.value[0] = flash;
		return flash;
	}

	private function set_hue(value:Float)
	{
		if (value != hue)
			_dirty = true;
		hue = value;
		if (!shared)
			_own.uTime.value[0] = hue;
		return hue;
	}

	private function set_saturation(value:Float)
	{
		if (value != saturation)
			_dirty = true;
		saturation = value;
		if (!shared)
			_own.uTime.value[1] = saturation;
		return saturation;
	}

	private function set_brightness(value:Float)
	{
		if (value != brightness)
			_dirty = true;
		brightness = value;
		if (!shared)
			_own.uTime.value[2] = brightness;
		return brightness;
	}

	function get_shader():ColorSwapShader
	{
		if (!shared)
			return _own;
		if (_dirty || _cur == null)
		{
			_cur = acquire();
			_dirty = false;
		}
		return _cur;
	}

	// pool: hue/sat/brightness -> (alpha/flash -> shader)
	static var pool:Map<Int, Map<Int, ColorSwapShader>> = new Map();

	static inline function q(v:Float, scale:Float):Int
	{
		var i = Math.round(v * scale) + 512;
		return i < 0 ? 0 : (i > 1023 ? 1023 : i);
	}

	function acquire():ColorSwapShader
	{
		// hue in whole degrees, saturation / brightness in whole percent: exactly what the options can produce
		var base = q(hue, 360) | (q(saturation, 100) << 10) | (q(brightness, 100) << 20);
		var inner = pool.get(base);
		if (inner == null)
		{
			inner = new Map();
			pool.set(base, inner);
		}

		// alpha and flash in steps of 1/64 (invisible difference)
		var ai = Math.round(Math.min(Math.max(daAlpha, 0), 2) * 64);
		var fi = Math.round(Math.min(Math.max(flash, 0), 2) * 64);
		var key = ai * 129 + fi;

		var sh = inner.get(key);
		if (sh == null)
		{
			sh = new ColorSwapShader();
			sh.uTime.value = [hue, saturation, brightness];
			sh.daAlpha.value = [daAlpha];
			sh.flash.value = [flash];
			sh.awesomeOutline.value = [false];
			inner.set(key, sh);
		}
		return sh;
	}

	public function new(shared:Bool = false)
	{
		this.shared = shared;
		if (shared)
			return;

		_own = new ColorSwapShader();
		_own.uTime.value = [0, 0, 0];
		_own.daAlpha.value = [1];
		_own.flash.value = [0];
		_own.awesomeOutline.value = [false];
	}
}

class ColorSwapShader extends FlxShader
{
	@:glFragmentSource('
		varying float openfl_Alphav;
		varying vec4 openfl_ColorMultiplierv;
		varying vec4 openfl_ColorOffsetv;
		varying vec2 openfl_TextureCoordv;

		uniform bool openfl_HasColorTransform;
		uniform vec2 openfl_TextureSize;
		uniform sampler2D bitmap;

		uniform bool hasTransform;
		uniform bool hasColorTransform;

		vec4 flixel_texture2D(sampler2D bitmap, vec2 coord)
		{
			vec4 color = texture2D(bitmap, coord);
			if (!hasTransform)
			{
				return color;
			}

			if (color.a == 0.0)
			{
				return vec4(0.0, 0.0, 0.0, 0.0);
			}

			if (!hasColorTransform)
			{
				return color * openfl_Alphav;
			}

			color = vec4(color.rgb / color.a, color.a);

			mat4 colorMultiplier = mat4(0);
			colorMultiplier[0][0] = openfl_ColorMultiplierv.x;
			colorMultiplier[1][1] = openfl_ColorMultiplierv.y;
			colorMultiplier[2][2] = openfl_ColorMultiplierv.z;
			colorMultiplier[3][3] = openfl_ColorMultiplierv.w;

			color = clamp(openfl_ColorOffsetv + (color * colorMultiplier), 0.0, 1.0);

			if (color.a > 0.0)
			{
				return vec4(color.rgb * color.a * openfl_Alphav, color.a * openfl_Alphav);
			}
			return vec4(0.0, 0.0, 0.0, 0.0);
		}

		uniform vec3 uTime;
		uniform float daAlpha;
		uniform float flash;
		uniform bool awesomeOutline;

		const float offset = 1.0 / 128.0;
		vec3 normalizeColor(vec3 color)
		{
			return vec3(
				color[0] / 255.0,
				color[1] / 255.0,
				color[2] / 255.0
			);
		}

		vec3 rgb2hsv(vec3 c)
		{
			vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
			vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
			vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));

			float d = q.x - min(q.w, q.y);
			float e = 1.0e-10;
			return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
		}

		vec3 hsv2rgb(vec3 c)
		{
			vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
			vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
			return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
		}

		void main()
		{
			vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);

			if (uTime[0] != 0.0 || uTime[1] != 0.0 || uTime[2] != 0.0)
			{
				vec4 swagColor = vec4(rgb2hsv(vec3(color[0], color[1], color[2])), color[3]);

				// [0] is the hue???
				swagColor[0] = swagColor[0] + uTime[0];
				swagColor[1] = swagColor[1] + uTime[1];
				swagColor[2] = swagColor[2] * (1.0 + uTime[2]);

				if(swagColor[1] < 0.0)
				{
					swagColor[1] = 0.0;
				}
				else if(swagColor[1] > 1.0)
				{
					swagColor[1] = 1.0;
				}

				color = vec4(hsv2rgb(vec3(swagColor[0], swagColor[1], swagColor[2])), swagColor[3]);
			}

			if (awesomeOutline)
			{
				 // Outline bullshit?
				vec2 size = vec2(3, 3);

				if (color.a <= 0.5) {
					float w = size.x / openfl_TextureSize.x;
					float h = size.y / openfl_TextureSize.y;
					
					if (flixel_texture2D(bitmap, vec2(openfl_TextureCoordv.x + w, openfl_TextureCoordv.y)).a != 0.
					|| flixel_texture2D(bitmap, vec2(openfl_TextureCoordv.x - w, openfl_TextureCoordv.y)).a != 0.
					|| flixel_texture2D(bitmap, vec2(openfl_TextureCoordv.x, openfl_TextureCoordv.y + h)).a != 0.
					|| flixel_texture2D(bitmap, vec2(openfl_TextureCoordv.x, openfl_TextureCoordv.y - h)).a != 0.)
						color = vec4(1.0, 1.0, 1.0, 1.0);
				}
			}
			if(flash != 0.0){
				color = mix(color,vec4(1.0,1.0,1.0,1.0),flash) * color.a;
			}
			color *= daAlpha;
			gl_FragColor = color;

			/* 
			if (color.a > 0.5)
				gl_FragColor = color;
			else
			{
				float a = flixel_texture2D(bitmap, vec2(openfl_TextureCoordv + offset, openfl_TextureCoordv.y)).a +
						  flixel_texture2D(bitmap, vec2(openfl_TextureCoordv, openfl_TextureCoordv.y - offset)).a +
						  flixel_texture2D(bitmap, vec2(openfl_TextureCoordv - offset, openfl_TextureCoordv.y)).a +
						  flixel_texture2D(bitmap, vec2(openfl_TextureCoordv, openfl_TextureCoordv.y + offset)).a;
				if (color.a < 1.0 && a > 0.0)
					gl_FragColor = vec4(0.0, 0.0, 0.0, 0.8);
				else
					gl_FragColor = color;
			} */
		}')
	@:glVertexSource('
		attribute float openfl_Alpha;
		attribute vec4 openfl_ColorMultiplier;
		attribute vec4 openfl_ColorOffset;
		attribute vec4 openfl_Position;
		attribute vec2 openfl_TextureCoord;

		varying float openfl_Alphav;
		varying vec4 openfl_ColorMultiplierv;
		varying vec4 openfl_ColorOffsetv;
		varying vec2 openfl_TextureCoordv;

		uniform mat4 openfl_Matrix;
		uniform bool openfl_HasColorTransform;
		uniform vec2 openfl_TextureSize;

		attribute float alpha;
		attribute vec4 colorMultiplier;
		attribute vec4 colorOffset;
		uniform bool hasColorTransform;
		
		void main(void)
		{
			openfl_Alphav = openfl_Alpha;
			openfl_TextureCoordv = openfl_TextureCoord;

			if (openfl_HasColorTransform) {
				openfl_ColorMultiplierv = openfl_ColorMultiplier;
				openfl_ColorOffsetv = openfl_ColorOffset / 255.0;
			}

			gl_Position = openfl_Matrix * openfl_Position;

			openfl_Alphav = openfl_Alpha * alpha;
			if (hasColorTransform)
			{
				openfl_ColorOffsetv = colorOffset / 255.0;
				openfl_ColorMultiplierv = colorMultiplier;
			}
		}')
	public function new()
	{
		super();
	}
}
