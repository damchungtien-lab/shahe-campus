extends SceneTree
func _initialize():
    for s in ClassDB.get_class_list():
        if ("Ray" in s and s.begins_with("RD")) or s in ["RDShaderSource","RDShaderSPIRV"]:
            print("Class ",s)
            for k in ClassDB.class_get_property_list(s,true):print("  ",k.name)
    for k in ClassDB.class_get_integer_constant_list("RenderingDevice"):
        if "STAGE_RAY" in k or "SHADER_STAGE" in k:print(k)
    var rd=RenderingServer.get_rendering_device()
    if rd:print("RT pipeline ",rd.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE))
    quit()
