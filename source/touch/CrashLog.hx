package touch;

import haxe.CallStack;
import openfl.Lib;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.UncaughtErrorEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;

/**
 * Catches uncaught Haxe exceptions (on Android they would otherwise close the app silently),
 * saves them to `crash.log` in the app storage folder and shows them on screen.
 * Tap the message to dismiss it.
 */
class CrashLog
{
	static var overlay:TextField;
	static var inited:Bool = false;

	public static function init():Void
	{
		if (inited)
			return;
		inited = true;

		var li = Lib.current.loaderInfo;
		if (li != null && li.uncaughtErrorEvents != null)
			li.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaught);
	}

	static function onUncaught(e:UncaughtErrorEvent):Void
	{
		e.preventDefault(); // keep the app alive so the message can be read
		e.stopImmediatePropagation();

		var msg:String;
		try
			msg = Std.string(Reflect.hasField(e.error, "message") ? Reflect.field(e.error, "message") : e.error)
		catch (_)
			msg = "unknown error";

		var stack:String = "";
		try
			stack = CallStack.toString(CallStack.exceptionStack())
		catch (_) {}

		var state:String = "?";
		try
			state = Type.getClassName(Type.getClass(flixel.FlxG.state))
		catch (_) {}

		var text = "ERROR in " + state + "\n" + msg + "\n" + stack;
		save(text);
		show(text);
	}

	static function save(text:String):Void
	{
		try
		{
			var dir = lime.system.System.applicationStorageDirectory;
			if (!sys.FileSystem.exists(dir))
				sys.FileSystem.createDirectory(dir);
			sys.io.File.saveContent(haxe.io.Path.join([dir, "crash.log"]), Date.now().toString() + "\n" + text + "\n");
		}
		catch (_) {}
	}

	static function show(text:String):Void
	{
		try
		{
			if (overlay == null)
			{
				overlay = new TextField();
				overlay.multiline = true;
				overlay.wordWrap = true;
				overlay.selectable = false;
				overlay.background = true;
				overlay.backgroundColor = 0x000000;
				overlay.defaultTextFormat = new TextFormat(null, 18, 0xFF6B6B);
				overlay.addEventListener(MouseEvent.CLICK, function(_)
				{
					if (overlay.parent != null)
						overlay.parent.removeChild(overlay);
				});
			}
			var st = Lib.current.stage;
			overlay.width = st.stageWidth;
			overlay.height = st.stageHeight;
			overlay.text = text + "\n\n(tap to close)";
			Lib.current.addChild(overlay); // above everything
		}
		catch (_) {}
	}
}
