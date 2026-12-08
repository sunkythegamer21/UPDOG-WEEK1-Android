package mobile.vfs;

import haxe.io.Bytes;
import lime.utils.Assets;
import openfl.display.BitmapData;
import openfl.media.Sound;

using StringTools;

/**
 * Read-only "virtual file system" on top of the assets packed inside the APK.
 *
 * On Android the `content/` and `assets/` folders do not exist on disk, they live inside the APK
 * (lime asset manifest). The engine was written against `sys.FileSystem` / `sys.io.File`, so on mobile
 * `import.hx` swaps those two classes for `mobile.vfs.FileSystem` / `mobile.vfs.File`, which resolve
 * paths here: first against the packed assets, then (as a fallback) against the real disk.
 *
 * On every other target this class just forwards to the normal functions.
 */
class Vfs
{
	static var built:Bool = false;
	static var fileSet:Map<String, String> = new Map(); // normalised path -> real asset id (may carry a "library:" prefix)
	static var dirs:Map<String, Array<String>> = new Map();
	static var lower:Map<String, String> = new Map(); // lowercase path -> real path (the APK is case sensitive, the mod was made on Windows)

	/** Normalises a path so it matches the ids in the asset manifest. */
	public static function norm(p:String):String
	{
		if (p == null)
			return '';
		p = p.replace('\\', '/');
		// "library:path" ids
		var colon = p.indexOf(':');
		if (colon > 0)
			p = p.substr(colon + 1);
		while (p.startsWith('./'))
			p = p.substr(2);
		while (p.length > 1 && p.endsWith('/'))
			p = p.substr(0, p.length - 1);
		return p;
	}

	/** Returns the path as it is really spelled inside the APK (exact match first, then ignoring case). */
	static function resolve(p:String):String
	{
		if (fileSet.exists(p) || dirs.exists(p))
			return p;
		var l = lower.get(p.toLowerCase());
		return l != null ? l : p;
	}

	static function addChild(parent:String, name:String):Void
	{
		var arr = dirs.get(parent);
		if (arr == null)
		{
			arr = [];
			dirs.set(parent, arr);
		}
		if (arr.indexOf(name) == -1)
			arr.push(name);
	}

	static function build():Void
	{
		if (built)
			return;
		built = true;

		for (rawId in Assets.list())
		{
			var id = norm(rawId);
			if (id == '')
				continue;
			fileSet.set(id, rawId);

			var parts = id.split('/');
			var parent = '';
			for (i in 0...parts.length)
			{
				addChild(parent, parts[i]);
				parent = (parent == '') ? parts[i] : parent + '/' + parts[i];
				if (!lower.exists(parent.toLowerCase()))
					lower.set(parent.toLowerCase(), parent);
			}
		}
	}

	public static function isPacked(path:String):Bool
	{
		build();
		return fileSet.exists(resolve(norm(path)));
	}

	public static function exists(path:String):Bool
	{
		build();
		var p = resolve(norm(path));
		if (fileSet.exists(p) || dirs.exists(p))
			return true;
		return sys.FileSystem.exists(path);
	}

	public static function isDirectory(path:String):Bool
	{
		build();
		var p = resolve(norm(path));
		if (dirs.exists(p))
			return true;
		if (fileSet.exists(p))
			return false;
		return sys.FileSystem.exists(path) && sys.FileSystem.isDirectory(path);
	}

	public static function readDirectory(path:String):Array<String>
	{
		build();
		var p = resolve(norm(path));
		var out:Array<String> = [];
		var packed = dirs.get(p);
		if (packed != null)
			out = packed.copy();

		if (sys.FileSystem.exists(path) && sys.FileSystem.isDirectory(path))
		{
			for (f in sys.FileSystem.readDirectory(path))
				if (out.indexOf(f) == -1)
					out.push(f);
		}
		return out;
	}

	public static function getBytes(path:String):Bytes
	{
		build();
		var p = resolve(norm(path));
		if (fileSet.exists(p))
			return Assets.getBytes(fileSet.get(p));
		return sys.io.File.getBytes(path);
	}

	public static function getContent(path:String):String
	{
		build();
		var p = resolve(norm(path));
		if (fileSet.exists(p))
			return Assets.getText(fileSet.get(p));
		return sys.io.File.getContent(path);
	}

	/** BitmapData from a packed asset (or a real file). */
	public static function bitmap(path:String):BitmapData
	{
		#if mobile
		build();
		var p = resolve(norm(path));
		if (fileSet.exists(p))
		{
			var img = lime.graphics.Image.fromBytes(Assets.getBytes(fileSet.get(p)));
			return BitmapData.fromImage(img);
		}
		#end
		return BitmapData.fromFile(path);
	}

	/** Sound from a packed asset (or a real file). */
	public static function sound(path:String):Sound
	{
		#if mobile
		build();
		var p = resolve(norm(path));
		if (fileSet.exists(p))
			return Sound.fromAudioBuffer(lime.media.AudioBuffer.fromBytes(Assets.getBytes(fileSet.get(p))));
		#end
		return Sound.fromFile(path);
	}

	/**
	 * Returns a path that really exists on disk. Needed by native players (libVLC) that cannot read
	 * from inside the APK: the file is copied once to the app's cache folder.
	 */
	public static function real(path:String):String
	{
		#if mobile
		build();
		var p = resolve(norm(path));
		if (!fileSet.exists(p))
			return path;

		var target = haxe.io.Path.join([lime.system.System.applicationStorageDirectory, 'cache', p]);
		if (!sys.FileSystem.exists(target))
		{
			var dir = haxe.io.Path.directory(target);
			if (!sys.FileSystem.exists(dir))
				sys.FileSystem.createDirectory(dir);
			sys.io.File.saveBytes(target, Assets.getBytes(fileSet.get(p)));
		}
		return target;
		#else
		return path;
		#end
	}
}
