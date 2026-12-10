package touch;

import flixel.FlxG;
import openfl.Lib;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Graphics;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.TouchEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.ui.Multitouch;
import openfl.ui.MultitouchInputMode;

@:bitmap("source/touch/img/arrow.png") private class ArrowImg extends BitmapData {}
@:bitmap("source/touch/img/accept.png") private class AcceptImg extends BitmapData {}
@:bitmap("source/touch/img/back.png") private class BackImg extends BitmapData {}
@:bitmap("source/touch/img/diff_minus.png") private class DiffMinusImg extends BitmapData {}
@:bitmap("source/touch/img/diff_plus.png") private class DiffPlusImg extends BitmapData {}

private typedef Btn =
{
	var id:String;
	var x:Float;
	var y:Float;
	var w:Float;
	var h:Float;
	var key:Int; // keyCode that gets dispatched while the button is held
	var circle:Bool;
	var color:Int;
	var pressed:Bool;
	var img:Sprite; // menu buttons use the artwork instead of vector shapes (null = vector)
}

/**
 * On-screen controls drawn above the game (plain OpenFL, so they survive state changes).
 *
 * Instead of touching every state, the buttons dispatch real KeyboardEvents on the stage
 * (arrows / ENTER / ESC). Flixel's FlxG.keys, the Controls action set and PlayState's own
 * KEY_DOWN / KEY_UP listeners therefore react exactly as if a keyboard was used.
 *
 * Two modes:
 *  - GAME: while PlayState is running -> 4 lanes (hitbox) or 4 buttons + a pause button.
 *  - MENU: everywhere else          -> D-pad + A (accept) / B (back).
 */
class TouchControls extends Sprite
{
	public static var instance:TouchControls;

	/** Set when the Q / E on-screen button is tapped; Freeplay and Story Mode read it with takeQE(). */
	static var qeTapped:Bool = false;

	public static function takeQE():Bool
	{
		var t = qeTapped;
		qeTapped = false;
		return t;
	}

	/** Set by the options screen to preview/test the gameplay layout. */
	public static var forceGame:Bool = false;

	static inline var KEY_LEFT:Int = 37;
	static inline var KEY_UP:Int = 38;
	static inline var KEY_RIGHT:Int = 39;
	static inline var KEY_DOWN:Int = 40;
	static inline var KEY_ENTER:Int = 13;
	static inline var KEY_ESCAPE:Int = 27;
	static inline var KEY_Q:Int = 81;
	static inline var KEY_E:Int = 69;

	static inline var MODE_GAME:Int = 1;
	static inline var MODE_MENU:Int = 2;

	// hitbox lane colours: left, down, up, right
	static var LANE_COLORS:Array<Int> = [0xE3C5E5, 0xC5D5E5, 0xC7E5C5, 0xE9C1E8];
	static var LANE_KEYS:Array<Int> = [KEY_LEFT, KEY_DOWN, KEY_UP, KEY_RIGHT];

	var points:Map<Int, {x:Float, y:Float}> = new Map();
	var buttons:Array<Btn> = [];
	var down:Map<Int, Bool> = new Map(); // keyCodes that are currently "held" on the stage
	var lastSig:String = "";
	var dirty:Bool = true;
	var mode:Int = MODE_MENU;
	var images:Array<Sprite> = [];
	var wantQE:Bool = false; // Freeplay / Story menu: show the Q and E buttons

	public static function init():Void
	{
		if (instance != null)
			return;
		instance = new TouchControls();
		Lib.current.addChild(instance);
	}

	function new()
	{
		super();
		mouseEnabled = false;
		mouseChildren = false;

		Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;

		var st = Lib.current.stage;
		st.addEventListener(TouchEvent.TOUCH_BEGIN, onTouchBegin);
		st.addEventListener(TouchEvent.TOUCH_MOVE, onTouchMove);
		st.addEventListener(TouchEvent.TOUCH_END, onTouchEnd);
		st.addEventListener(Event.DEACTIVATE, onDeactivate);
		st.addEventListener(Event.ENTER_FRAME, onFrame);
	}

	// ------------------------------------------------------------------ input

	function onTouchBegin(e:TouchEvent):Void
	{
		points.set(e.touchPointID, {x: e.stageX, y: e.stageY});
		refresh();
	}

	function onTouchMove(e:TouchEvent):Void
	{
		if (!points.exists(e.touchPointID))
			return;
		points.set(e.touchPointID, {x: e.stageX, y: e.stageY});
		refresh();
	}

	function onTouchEnd(e:TouchEvent):Void
	{
		points.remove(e.touchPointID);
		refresh();
	}

	function onDeactivate(_):Void
	{
		releaseAll();
	}

	function releaseAll():Void
	{
		points = new Map();
		refresh();
	}

	static function hit(b:Btn, px:Float, py:Float):Bool
	{
		if (b.circle)
		{
			var cx = b.x + b.w / 2;
			var cy = b.y + b.h / 2;
			var r = b.w / 2 * 1.15; // slightly generous so thumbs don't miss
			return (px - cx) * (px - cx) + (py - cy) * (py - cy) <= r * r;
		}
		return px >= b.x && px <= b.x + b.w && py >= b.y && py <= b.y + b.h;
	}

	/** Recomputes which buttons are held and dispatches the matching key events. */
	function refresh():Void
	{
		var want:Map<Int, Bool> = new Map();
		var changed = false;

		for (b in buttons)
		{
			var was = b.pressed;
			b.pressed = false;
			for (p in points)
			{
				if (hit(b, p.x, p.y))
				{
					b.pressed = true;
					break;
				}
			}
			if (b.pressed)
				want.set(b.key, true);
			if (was != b.pressed)
				changed = true;
		}

		var released:Array<Int> = [];
		for (k in down.keys())
			if (!want.exists(k))
				released.push(k);
		for (k in released)
		{
			down.remove(k);
			if (k != KEY_Q && k != KEY_E)
				send(false, k);
		}

		for (k in want.keys())
		{
			if (!down.exists(k))
			{
				down.set(k, true);
				if (k == KEY_Q || k == KEY_E)
					qeTapped = true;
				else
					send(true, k);
				vibrate();
			}
		}

		if (changed)
			dirty = true;
	}

	function send(isDown:Bool, key:Int):Void
	{
		var st = Lib.current.stage;
		if (st == null)
			return;
		st.dispatchEvent(new KeyboardEvent(isDown ? KeyboardEvent.KEY_DOWN : KeyboardEvent.KEY_UP, true, false, 0, key));
	}

	function vibrate():Void
	{
		#if (android || ios)
		if (TouchConfig.haptics)
			lime.ui.Haptic.vibrate(0, 18);
		#end
	}

	// ----------------------------------------------------------------- layout

	function currentMode():Int
	{
		if (forceGame)
			return MODE_GAME;

		var st = FlxG.state;
		if (st != null && Type.getClass(st) == PlayState && st.subState == null)
		{
			var ps = PlayState.instance;
			if (ps != null)
			{
				var cutscene = false;
				@:privateAccess cutscene = ps.inCutscene;
				if (!cutscene)
					return MODE_GAME;
			}
		}
		return MODE_MENU;
	}

	function needsQE():Bool
	{
		var st = FlxG.state;
		return st != null && (Std.isOfType(st, funkin.states.FreeplayState) || Std.isOfType(st, funkin.states.StoryMenuState));
	}

	function onFrame(_):Void
	{
		// the controls must always be the top-most thing on the stage (above the game)
		var par = parent;
		if (par != null && par.getChildIndex(this) != par.numChildren - 1)
			par.setChildIndex(this, par.numChildren - 1);

		var m = currentMode();
		var qe = m == MODE_MENU && needsQE();
		var sw = Lib.current.stage.stageWidth;
		var sh = Lib.current.stage.stageHeight;
		var sig = m + "|" + qe + "|" + sw + "x" + sh + "|" + TouchConfig.signature();

		if (sig != lastSig)
		{
			lastSig = sig;
			releaseAll(); // never leave a key stuck when the layout changes
			mode = m;
			wantQE = qe;
			layout(sw, sh);
			dirty = true;
		}

		if (dirty)
		{
			dirty = false;
			redraw();
		}
	}

	/** Adds an artwork button: the image is scaled to w x h and rotated by `deg` around its centre. */
	function addImg(id:String, x:Float, y:Float, w:Float, h:Float, key:Int, data:BitmapData, deg:Float):Void
	{
		add4(id, x, y, w, h, key, false, 0xFFFFFF);
		var holder = new Sprite();
		var bm = new Bitmap(data, openfl.display.PixelSnapping.NEVER, true);
		bm.x = -data.width / 2;
		bm.y = -data.height / 2;
		holder.addChild(bm);
		holder.scaleX = w / data.width;
		holder.scaleY = h / data.height;
		holder.rotation = deg;
		holder.x = x + w / 2;
		holder.y = y + h / 2;
		addChild(holder);
		images.push(holder);
		buttons[buttons.length - 1].img = holder;
	}

	function add4(id:String, x:Float, y:Float, w:Float, h:Float, key:Int, circle:Bool, color:Int):Void
	{
		buttons.push({
			id: id,
			x: x,
			y: y,
			w: w,
			h: h,
			key: key,
			circle: circle,
			color: color,
			pressed: false,
			img: null
		});
	}

	function layout(sw:Float, sh:Float):Void
	{
		buttons = [];
		for (im in images)
			if (im.parent != null)
				removeChild(im);
		images = [];

		var unit = Math.min(sw, sh);

		if (mode == MODE_GAME)
		{
			// pause button first so it wins over a full-height hitbox
			var ps = unit * 0.10;
			add4("pause", sw - ps - unit * 0.03, unit * 0.03, ps, ps, KEY_ENTER, true, 0xFFFFFF);

			if (TouchConfig.style == TouchConfig.STYLE_HITBOX)
			{
				// the 4 lanes always cover the whole screen
				var w = sw / 4;
				for (i in 0...4)
					add4("lane" + i, i * w, 0, w, sh, LANE_KEYS[i], false, LANE_COLORS[i]);
			}
			else
			{
				var s = unit * 0.26 * TouchConfig.buttonScale;
				var gap = s * 0.12;
				var x0 = (sw - (4 * s + 3 * gap)) / 2;
				var y = sh - s - sh * 0.04;
				for (i in 0...4)
					add4("btn" + i, x0 + i * (s + gap), y, s, s, LANE_KEYS[i], false, LANE_COLORS[i]);
			}
		}
		else if (TouchConfig.menuPad)
		{
			var u = unit * 0.14 * TouchConfig.buttonScale;
			var m = u * 0.4;
			var swap = TouchConfig.swapPad;

			// D-pad: one arrow picture, rotated for each direction
			var cx = swap ? sw - m - 1.5 * u : m + 1.5 * u;
			var cy = sh - m - 1.5 * u;
			addImg("up", cx - u / 2, cy - 1.5 * u, u, u, KEY_UP, arrowImg(), 0);
			addImg("down", cx - u / 2, cy + 0.5 * u, u, u, KEY_DOWN, arrowImg(), 180);
			addImg("left", cx - 1.5 * u, cy - u / 2, u, u, KEY_LEFT, arrowImg(), 270);
			addImg("right", cx + 0.5 * u, cy - u / 2, u, u, KEY_RIGHT, arrowImg(), 90);

			// A (accept) / B (back)
			var d = u * 1.25;
			var ox = swap ? m : sw - m - 2.6 * u;
			var ax = ox + 1.35 * u;
			var ay = sh - m - d;
			var bx = ox;
			var by = ay - 0.75 * u;
			addImg("accept", ax, ay, d, d, KEY_ENTER, acceptImg(), 0);
			addImg("back", bx, by, d, d, KEY_ESCAPE, backImg(), 0);

			// Difficulty + (E) / Difficulty - (Q) in Freeplay and Story Mode, stacked above the A / B cluster
			if (wantQE)
			{
				var qw = 2.6 * u;
				var qh = qw * 191 / 461;
				var gap = u * 0.2;
				var ey = by - gap - qh;
				var qy = ey - gap - qh;
				addImg("keyQ", ox, qy, qw, qh, KEY_Q, diffMinusImg(), 0);
				addImg("keyE", ox, ey, qw, qh, KEY_E, diffPlusImg(), 0);
			}
		}
	}

	static var _arrow:BitmapData;
	static var _accept:BitmapData;
	static var _back:BitmapData;
	static var _diffMinus:BitmapData;
	static var _diffPlus:BitmapData;

	static function arrowImg():BitmapData
		return _arrow != null ? _arrow : (_arrow = new ArrowImg(0, 0));

	static function acceptImg():BitmapData
		return _accept != null ? _accept : (_accept = new AcceptImg(0, 0));

	static function backImg():BitmapData
		return _back != null ? _back : (_back = new BackImg(0, 0));

	static function diffMinusImg():BitmapData
		return _diffMinus != null ? _diffMinus : (_diffMinus = new DiffMinusImg(0, 0));

	static function diffPlusImg():BitmapData
		return _diffPlus != null ? _diffPlus : (_diffPlus = new DiffPlusImg(0, 0));

	// ---------------------------------------------------------------- drawing

	function redraw():Void
	{
		var g = graphics;
		g.clear();
		var a = TouchConfig.opacity;

		for (b in buttons)
		{
			if (b.img != null)
			{
				b.img.visible = a > 0;
				b.img.alpha = b.pressed ? Math.min(1, a + 0.35) : a;
			}
		}
		if (a <= 0)
			return; // fully transparent: buttons keep working, nothing is drawn

		for (b in buttons)
		{
			if (b.img != null)
				continue;

			if (StringTools.startsWith(b.id, "lane"))
			{
				// hitbox lane: flat translucent column with a thin darker edge, so the game stays visible
				g.lineStyle(2, darker(b.color), Math.min(1, a * 0.9));
				g.beginFill(b.color, a * (b.pressed ? 0.55 : 0.28));
				g.drawRect(b.x, b.y, b.w, b.h);
				g.endFill();
				g.lineStyle();
				continue;
			}

			var fillA = a * (b.pressed ? 0.9 : 0.4);
			g.lineStyle(3, b.color, Math.min(1, a * 1.3));
			g.beginFill(b.color, fillA);
			if (b.circle)
				g.drawCircle(b.x + b.w / 2, b.y + b.h / 2, b.w / 2);
			else
				g.drawRoundRect(b.x + 2, b.y + 2, b.w - 4, b.h - 4, b.w * 0.12, b.w * 0.12);
			g.endFill();
			g.lineStyle();

			glyph(g, b, Math.min(1, a * 1.3));
		}
	}

	static function darker(c:Int):Int
	{
		var r = Std.int(((c >> 16) & 0xFF) * 0.75);
		var gr = Std.int(((c >> 8) & 0xFF) * 0.75);
		var bl = Std.int((c & 0xFF) * 0.75);
		return (r << 16) | (gr << 8) | bl;
	}

	function glyph(g:Graphics, b:Btn, alpha:Float):Void
	{
		var cx = b.x + b.w / 2;
		var cy = b.y + b.h / 2;

		switch (b.key)
		{
			case KEY_ENTER if (b.id == "pause"):
				var bw = b.w * 0.12;
				var bh = b.h * 0.42;
				g.beginFill(0xFFFFFF, alpha);
				g.drawRect(cx - bw * 1.6, cy - bh / 2, bw, bh);
				g.drawRect(cx + bw * 0.6, cy - bh / 2, bw, bh);
				g.endFill();
			case KEY_LEFT, KEY_DOWN, KEY_UP, KEY_RIGHT:
				var s = Math.min(b.w, 220) * 0.22;
				// in hitbox mode the arrow sits in the lower part of the (tall) lane
				if (!b.circle && b.h > b.w * 1.4)
					cy = b.y + b.h - b.w * 0.5;
				g.beginFill(0xFFFFFF, alpha);
				switch (b.key)
				{
					case KEY_LEFT:
						tri(g, cx - s, cy, cx + s, cy - s * 1.1, cx + s, cy + s * 1.1);
					case KEY_RIGHT:
						tri(g, cx + s, cy, cx - s, cy - s * 1.1, cx - s, cy + s * 1.1);
					case KEY_UP:
						tri(g, cx, cy - s, cx - s * 1.1, cy + s, cx + s * 1.1, cy + s);
					default:
						tri(g, cx, cy + s, cx - s * 1.1, cy - s, cx + s * 1.1, cy - s);
				}
				g.endFill();
			default:
		}
	}

	static inline function tri(g:Graphics, x1:Float, y1:Float, x2:Float, y2:Float, x3:Float, y3:Float):Void
	{
		g.moveTo(x1, y1);
		g.lineTo(x2, y2);
		g.lineTo(x3, y3);
		g.lineTo(x1, y1);
	}
}
