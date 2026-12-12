package funkin.data.options;

using StringTools;

class MiscSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Misc';
		rpcTitle = 'Miscellaneous Menu'; // for Discord Rich Presence

		var option:Option = new Option('Rich Presence', 'When enabled, shows the real song name (DEV)',
		'disc_rpc', 'bool', true);
		addOption(option);

		#if !mobile
		var option:Option = new Option('FPS Counter', 'If unchecked, hides FPS Counter.', 'showFPS', 'bool', true);
		addOption(option);
		option.onChange = onChangeFPSCounter;
		#end
		



		// var maxThreads:Int = Std.parseInt(Sys.getEnv("NUMBER_OF_PROCESSORS"));
		// if (maxThreads > 1)
		// {
		// 	var option:Option = new Option('Multi-thread Loading', // Name
		// 		'--INCOMPLETE-- If checked, the mod can use multiple threads to speed up loading times on some songs.\nRecommended to leave on, unless it causes crashing', // Description
		// 		'multicoreLoading', // Save data variable name
		// 		'bool', // Variable type
		// 		true); // Default value
		// 	addOption(option);

		// 	var option:Option = new Option('Loading Threads', // Name
		// 		'--INCOMPLETE-- How many threads the game can use to load graphics when using Multi-thread Loading.\nThe maximum amount of threads depends on your processor', // Description
		// 		'loadingThreads', // Save data variable name
		// 		'int', // Variable type
		// 		Math.floor(maxThreads / 2)); // Default value

		// 	option.minValue = 1;
		// 	option.maxValue = Std.parseInt(Sys.getEnv("NUMBER_OF_PROCESSORS"));
		// 	option.displayFormat = '%v';

		// 	addOption(option);
		// }

		var option:Option = new Option('GPU Caching', 'If checked, GPU caching will be enabled.', 'gpuCaching', 'bool', false);
		addOption(option);

		// ---- silly options (visual only, songs and charts are never touched) ----
		var option:Option = new Option('Drunk HUD', 'The whole HUD slowly sways like you ejected from a vent.', 'sillyHudSway', 'bool', false);
		addOption(option);

		var option:Option = new Option('Icon Party', 'Health icons do a flip on every beat.', 'sillyIconSpin', 'bool', false);
		addOption(option);

		var option:Option = new Option('Rainbow Tablet', 'The health bar tablet cycles through every crewmate color.', 'sillyRainbowTablet', 'bool', false);
		addOption(option);

		var option:Option = new Option('Hit Punch', 'The camera gives a little punch every time you hit a note.', 'sillyHitPunch', 'bool', false);
		addOption(option);

		var option:Option = new Option('Not The Impostor', 'Missing a note tells you that you were not The Impostor.', 'sillyNotImpostor', 'bool', false);
		addOption(option);

		var option:Option = new Option('Silly Hitsounds', 'Every hitsound plays at a random pitch (needs hitsound volume above 0).', 'sillyPitchHits', 'bool', false);
		addOption(option);

		super();
	}
	#if !mobile
	function onChangeFPSCounter()
	{
		if (Main.fpsVar != null) Main.fpsVar.visible = ClientPrefs.showFPS;
	}
	#end
}
