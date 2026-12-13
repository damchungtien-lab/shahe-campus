extends SceneTree
# Offline pack, not part of the runtime.
func _initialize():
    var path := ProjectSettings.globalize_path("res://../.cache/maps/")
    var sizes = JSON.parse_string(FileAccess.get_file_as_string(path+"sizes.json"))
    for key in ["albedo","surface"]:
        var layers: Array[Image] = []
        for i in sizes.size():
            var img := Image.load_from_file(path+"%s_%02d.png"%[key,i])
            img.convert(Image.FORMAT_RGBA8)
            img.generate_mipmaps()
            # Use BC7 across all array layers, including AO in alpha.
            var err = img.compress(Image.COMPRESS_BPTC)
            if err != OK:
                push_error(error_string(err))
                quit(1)
                return
            layers.append(img)
        var tex := Texture2DArray.new()
        var status = tex.create_from_images(layers)
        if status != OK:
            push_error(error_string(status))
            quit(1)
            return
        print("pack ",key,": ",tex.get_layers()," layers, format ",tex.get_format())
        var code = ResourceSaver.save(tex,"res://art/"+key+".res")
        if code != OK:
            push_error(error_string(code))
            quit(1)
            return
    quit()

