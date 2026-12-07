package touch;

import flixel.FlxG;
import flixel.text.FlxText;
import flixel.util.FlxColor;

/**
 * Settings screen for the on-screen controls.
 * Works with the touch D-pad (UP/DOWN select, LEFT/RIGHT change, A = enter, B = back),
 * with direct taps on a row / on the < > arrows, and with a physical keyboard.
 */
class TouchOptionsState extends MusicBeatState
{
	static inline var ROW_H:Int = 46;
	static inline var TOP:Int = 95;
	static inline var VALUE_ROWS:Int = 8; // rows 0-7 are values, the last two are actions

	var labels:Array<String> = [
		'Screen Size',
		'Control Style',
		'Opacity',
		'Hitbox Height',
		'Button Size',
		'Vibration',
		'Menu Pad',
		'Menu Pad Side',
		'Test Controls',
		'Reset to Default'
	];

	var names:Array<FlxText> = [];
	var values:Array<FlxText> = [];
	var lefts:Array<FlxText> = [];
	var rights:Array<FlxText> = [];
	var curSelected:Int = 0;
	var testing:Bool = false;
	var testText:FlxText;
	var cx:Float;
	var wait:Float = 0.3; // ignore the keypress that opened this screen

	function mkText(x:Float, y:Float, w:Float, text:String, size:Int, align:FlxTextAlign):FlxText
	{
		var t = new FlxText(x, y, w, text, size);
		t.setFormat(Paths.font('bahn.ttf'), size, FlxColor.WHITE, align, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		t.antialiasing = true;
		return t;
	}

	override function create()
	{
		var bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF0B0F1A);
		add(bg);

		cx = FlxG.width / 2;

		var title = mkText(0, 24, FlxG.width, 'MOBILE CONTROLS', 46, FlxTextAlign.CENTER);
		add(title);

		for (i in 0...labels.length)
		{
			var y = TOP + i * ROW_H;
			var n = mkText(cx - 330, y, 330, labels[i], 30, FlxTextAlign.LEFT);
			var l = mkText(cx + 20, y, 70, '<', 34, FlxTextAlign.CENTER);
			var v = mkText(cx + 90, y, 160, '', 28, FlxTextAlign.CENTER);
			var r = mkText(cx + 250, y, 70, '>', 34, FlxTextAlign.CENTER);
			// the last two rows are actions, not values
			l.visible = r.visible = i < VALUE_ROWS;
			names.push(n);
			values.push(v);
			lefts.push(l);
			rights.push(r);
			add(n);
			add(l);
			add(v);
			add(r);
		}

		testText = mkText(0, FlxG.height / 2 - 70, FlxG.width, 'Tap the lanes / buttons to try them.\nPress the pause button (top right) to go back.', 34,
			FlxTextAlign.CENTER);
		testText.visible = false;
		add(testText);

		refreshValues();
		super.create();
	}

	function refreshValues():Void
	{
		values[0].text = Math.round(TouchConfig.screenScale * 100) + '%';
		values[1].text = TouchConfig.style == TouchConfig.STYLE_HITBOX ? 'HITBOX' : 'BUTTONS';
		values[2].text = Math.round(TouchConfig.opacity * 100) + '%';
		values[3].text = Math.round(TouchConfig.hitboxHeight * 100) + '%';
		values[4].text = Math.round(TouchConfig.buttonScale * 100) + '%';
		values[5].text = TouchConfig.haptics ? 'ON' : 'OFF';
		values[6].text = TouchConfig.menuPad ? 'ON' : 'OFF';
		values[7].text = TouchConfig.swapPad ? 'RIGHT' : 'LEFT';

		for (i in 0...names.length)
		{
			var sel = i == curSelected;
			names[i].color = sel ? FlxColor.YELLOW : FlxColor.WHITE;
			values[i].color = sel ? FlxColor.YELLOW : FlxColor.WHITE;
			names[i].alpha = sel ? 1 : 0.7;
		}
	}

	function select(i:Int):Void
	{
		if (i < 0)
			i = labels.length - 1;
		if (i >= labels.length)
			i = 0;
		curSelected = i;
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		refreshValues();
	}

	function change(dir:Int):Void
	{
		switch (curSelected)
		{
			case 0:
				TouchConfig.screenScale = TouchConfig.screenScale + dir * 0.05;
				applyScreenScale();
			case 1:
				TouchConfig.style = TouchConfig.style == TouchConfig.STYLE_HITBOX ? TouchConfig.STYLE_BUTTONS : TouchConfig.STYLE_HITBOX;
			case 2:
				TouchConfig.opacity = TouchConfig.opacity + dir * 0.05;
			case 3:
				TouchConfig.hitboxHeight = TouchConfig.hitboxHeight + dir * 0.05;
			case 4:
				TouchConfig.buttonScale = TouchConfig.buttonScale + dir * 0.1;
			case 5:
				TouchConfig.haptics = !TouchConfig.haptics;
			case 6:
				TouchConfig.menuPad = !TouchConfig.menuPad;
			case 7:
				TouchConfig.swapPad = !TouchConfig.swapPad;
			default:
				return;
		}
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		refreshValues();
	}

	function activate():Void
	{
		switch (curSelected)
		{
			case 8:
				setTesting(true);
			case 9:
				TouchConfig.reset();
				applyScreenScale();
				refreshValues();
			default:
				change(1);
		}
	}

	/** Re-runs the scale mode so the new game area size is applied right away. */
	function applyScreenScale():Void
	{
		@:privateAccess
		FlxG.game.onResize(null);
	}

	function setTesting(on:Bool):Void
	{
		testing = on;
		TouchControls.forceGame = on;
		testText.visible = on;
		for (i in 0...names.length)
		{
			names[i].visible = !on;
			values[i].visible = !on;
			lefts[i].visible = !on && i < VALUE_ROWS;
			rights[i].visible = !on && i < VALUE_ROWS;
		}
	}

	function leave():Void
	{
		TouchControls.forceGame = false;
		FlxG.switchState(new funkin.data.options.OptionsState());
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (wait > 0)
		{
			wait -= elapsed;
			return;
		}

		if (testing)
		{
			// the pause button sends ENTER, the Android back button sends ESCAPE
			if (FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.ESCAPE)
				setTesting(false);
			return;
		}

		if (FlxG.keys.justPressed.UP)
			select(curSelected - 1);
		if (FlxG.keys.justPressed.DOWN)
			select(curSelected + 1);
		if (FlxG.keys.justPressed.LEFT)
			change(-1);
		if (FlxG.keys.justPressed.RIGHT)
			change(1);
		if (FlxG.keys.justPressed.ENTER)
			activate();
		if (FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.BACKSPACE)
		{
			leave();
			return;
		}

		// direct taps
		if (FlxG.mouse.justPressed)
		{
			var mx = FlxG.mouse.screenX;
			var my = FlxG.mouse.screenY;
			var row = Math.floor((my - TOP) / ROW_H);
			if (row >= 0 && row < labels.length && my >= TOP && mx >= cx - 250 && mx < cx + 330)
			{
				curSelected = row;
				if (row < VALUE_ROWS && mx >= cx + 10 && mx < cx + 100)
					change(-1);
				else if (row < VALUE_ROWS && mx >= cx + 240 && mx < cx + 330)
					change(1);
				else if (row >= VALUE_ROWS)
					activate();
				else
					refreshValues();
			}
		}
	}

	override function destroy()
	{
		TouchControls.forceGame = false;
		super.destroy();
	}
}
