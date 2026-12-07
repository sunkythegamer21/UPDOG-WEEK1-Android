package mobile.vfs;

/** Drop-in replacement for the parts of `sys.FileSystem` the engine uses (read side), backed by the APK. */
class FileSystem
{
	public static inline function exists(path:String):Bool
		return Vfs.exists(path);

	public static inline function isDirectory(path:String):Bool
		return Vfs.isDirectory(path);

	public static inline function readDirectory(path:String):Array<String>
		return Vfs.readDirectory(path);

	// write-side helpers just go to the real disk
	public static inline function createDirectory(path:String):Void
		sys.FileSystem.createDirectory(path);

	public static inline function deleteFile(path:String):Void
		sys.FileSystem.deleteFile(path);
}
