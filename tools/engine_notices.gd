extends SceneTree
## Take the copyright text from the exact Godot binary used for export.
func _init():
    var path=OS.get_cmdline_user_args()[0]
    var file=FileAccess.open(path,FileAccess.WRITE)
    if file==null:
        quit(1)
        return
    file.store_line("Godot Engine "+Engine.get_version_info().string)
    file.store_line(Engine.get_license_text())
    for part in Engine.get_copyright_info():
        file.store_line("\n"+part.name)
        for group in part.parts:
            for row in group.copyright:file.store_line(row)
            file.store_line(group.license)
    var licenses=Engine.get_license_info()
    for key in licenses:
        file.store_line("\n"+key)
        file.store_line(licenses[key])
    file.close()
    quit(0)
