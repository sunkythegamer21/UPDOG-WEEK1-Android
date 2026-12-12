package funkin.objects;

import flixel.FlxG;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.util.FlxColor;
import funkin.states.PlayState;
import funkin.huds.SusHUD;

/**
 * Optional silly extras. Everything here is purely visual / audio flavor and is off by default.
 * Nothing touches charts, songs, timing or scoring.
 */
class SillyFX
{
	static var missText:FlxText = null;
	static var missTween:FlxTween = null;
	static var t:Float = 0;
	static var swaying:Bool = false;

	static inline function hud(g:PlayState):Null<SusHUD>
	{
		return (g.playHUD != null && Std.isOfType(g.playHUD, SusHUD)) ? cast g.playHUD : null;
	}

	/** call when PlayState is created */
	public static function reset():Void
	{
		missText = null;
		missTween = null;
		t = 0;
		swaying = false;
	}

	public static function update(g:PlayState, elapsed:Float):Void
	{
		t += elapsed;
		if (ClientPrefs.sillyHudSway)
		{
			g.camHUD.angle = Math.sin(t * 1.6) * 1.4;
			swaying = true;
		}
		else if (swaying)
		{
			g.camHUD.angle = 0;
			swaying = false;
		}

		var h = hud(g);
		if (h != null) h.sillyTablet(ClientPrefs.sillyRainbowTablet ? FlxColor.fromHSB((t * 90) % 360, 0.6, 1) : FlxColor.WHITE);
	}

	public static function beat(g:PlayState, beat:Int):Void
	{
		if (!ClientPrefs.sillyIconSpin) return;
		var h = hud(g);
		if (h != null) h.sillyIcons((beat % 2 == 0) ? 360 : -360);
	}

	public static function hit(g:PlayState):Void
	{
		if (ClientPrefs.sillyHitPunch) FlxG.camera.zoom += 0.012;
	}

	public static function miss(g:PlayState):Void
	{
		if (!ClientPrefs.sillyNotImpostor) return;
		if (missText == null)
		{
			missText = new FlxText(0, FlxG.height * 0.35, FlxG.width, 'You were not The Impostor.', 40);
			missText.setFormat(Paths.font("bahn.ttf"), 40, FlxColor.RED, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			missText.borderSize = 3;
			missText.scrollFactor.set();
			missText.cameras = [g.camHUD];
			missText.alpha = 0;
			g.add(missText);
		}
		if (missTween != null) missTween.cancel();
		missText.alpha = 1;
		missTween = FlxTween.tween(missText, {alpha: 0}, 0.6, {startDelay: 0.5, ease: FlxEase.quadIn});
	}

	public static function hitsound(s:Dynamic):Void
	{
		if (ClientPrefs.sillyPitchHits && s != null) s.pitch = FlxG.random.float(0.7, 1.5);
	}
}
