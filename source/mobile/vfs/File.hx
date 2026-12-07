package mobile.vfs;

import haxe.io.Bytes;

/** Drop-in replacement for the parts of `sys.io.File` the engine uses; reads come from the APK first. */
class File
{
	public static inline function getContent(path:String):String
		return Vfs.getContent(path);

	public static inline function getBytes(path:String):Bytes
		return Vfs.getBytes(path);

	// write side goes to the real disk
	public static inline function saveContent(path:String, content:String):Void
		sys.io.File.saveContent(path, content);

	public static inline function saveBytes(path:String, bytes:Bytes):Void
		sys.io.File.saveBytes(path, bytes);
}
