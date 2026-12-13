extends SceneTree
func _initialize():
    print("DataDir ",OS.get_user_data_dir())
    print("App dir ",OS.get_data_dir())
    print("Path ",ProjectSettings.globalize_path("user://"))
    for path in ["user://","user://logs/","res://../.cache/"]:
        var p=path+"writeprobe_"+str(OS.get_process_id())+".tmp"
        var file=FileAccess.open(p,FileAccess.WRITE)
        var err=FileAccess.get_open_error()
        print(p," ",error_string(err))
        if file!=null:
            file.store_line("Wind Letters")
            file.close()
            print("cleanup ",DirAccess.remove_absolute(ProjectSettings.globalize_path(p)))
    quit()
