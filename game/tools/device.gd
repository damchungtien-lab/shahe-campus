extends SceneTree
func _initialize():
    var device=RenderingServer.get_rendering_device()
    for k in ClassDB.class_get_integer_constant_list("RenderingDevice"):
        if "RAY_" in k or "ACCELERATION_STRUCTURE" in k:
            var v=ClassDB.class_get_integer_constant("RenderingDevice",k)
            print(k," ",v," ",device.has_feature(v) if k.begins_with("SUPPORTS") else "")
    for method in ClassDB.class_get_method_list("RenderingDevice"):
        if "acceleration_structure" in method.name:
            print(method.name," ",method.args.map(func(a):return a.name))
    quit()

