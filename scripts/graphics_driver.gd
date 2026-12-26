class_name GraphicsDriver
## Some graphics cards crash on Vulkan. On those the game starts itself again on
## Direct3D 12, before it has loaded anything.

## Radeon RX 7000: AMD's Vulkan driver for Windows can lose the card ("Vulkan device was
## lost"). See godotengine/godot#126699.
const CRASHES_ON_VULKAN := "RX 7\\d\\d\\d"
## Tells the second start that it is one. If there is no Direct3D 12, that one is on Vulkan
## again and has to stay there.
const SECOND := "second-start"


static func has_to_change() -> bool:
	return OS.has_feature("template") and OS.get_name() == "Windows" and RenderingServer.get_current_rendering_driver_name() == "vulkan" \
			and SECOND not in OS.get_cmdline_user_args() and RegEx.create_from_string(CRASHES_ON_VULKAN).search(RenderingServer.get_video_adapter_name()) != null


## False if that didn't work, and the game goes on as it is.
static func change() -> bool:
	return OS.create_process(OS.get_executable_path(), ["--rendering-driver", "d3d12", "--", SECOND]) > 0
