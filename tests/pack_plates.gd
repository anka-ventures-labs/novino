extends SceneTree
# Packs the sheet of plates that tools/parody_plates.py drew for the graphics card, at a quarter of the memory. Put the picture at tests/plates.png first, then
#   sh tools/mac.sh draw build/parody tests/pack_plates.gd        and copy build/parody/signs.bin to game/data/novino/signs.bin

const Pictures := preload("res://addons/anka_world/pictures.gd")


func _initialize() -> void:
	var image := Image.load_from_file("res://tests/plates.png")
	image.convert(Image.FORMAT_RGBA8)
	image.generate_mipmaps()
	var packed := Pictures.encode_image(image, Image.COMPRESS_BPTC)
	var back := Pictures.decode_image(packed)
	print("%s %d mipmaps, %d bytes in the file, %d on the card, format %d" % [image.get_size(), image.get_mipmap_count(), packed.size(), back.get_data().size() if back else 0, back.get_format() if back else -1])
	var file := FileAccess.open(OS.get_environment("OUT").path_join("signs.bin"), FileAccess.WRITE)
	file.store_buffer(packed)
	file.close()
	quit(0 if packed.size() > 16 else 1)
