extends SceneTree
func _initialize():
    var rd=RenderingServer.get_rendering_device()
    var names=["RenderingDevice","RDAccelerationStructureGeometry","RDAccelerationStructureInstance","RenderData","RenderSceneData","RenderSceneBuffersRD","CompositorEffect","RDUniform","RenderingServer","Viewport","RDShaderSource"]
    for name_ in names:
        if not ClassDB.class_exists(name_):continue
        print(name_)
        for prop in ClassDB.class_get_property_list(name_,true):
            if name_ in ["RDAccelerationStructureGeometry","RDAccelerationStructureInstance","CompositorEffect"]:
                print("  property ",prop.name," ",prop.class_name)
        for m in ClassDB.class_get_method_list(name_,true):
            var f=String(m.name)
            var good=not (name_ in ["RenderingDevice","RenderingServer","Viewport"])
            for sel in ["blas","tlas","acceleration","ray_query","sbt","raytrac","buffer_create","shader_compile","compute_list_set_push","render_thread","ssao_quality","screen_space_rough","scaling_3d","window_set_vsync","shadow_quality"]:
                if sel in f:good=true
            if not good:continue
            var args=[]
            for p in m.args:args.append(p.name+":"+str(p.class_name if p.class_name else type_string(p.type)))
            print("  ",f,"(",", ".join(args),") => ",type_string(m.return.type))
        for s in ClassDB.class_get_integer_constant_list(name_,true):
            for sel in ["ACCELERATION","RAYTRAC","RAY_QUERY","USAGE_AS","BLAS_","TLAS_","SCALING_3D","CREATION","EFFECT_CALLBACK","VRS_UPDATE"]:
                if sel in s:print("  ",s," ",ClassDB.class_get_integer_constant(name_,s))
    if rd:print("HW ", rd.has_feature(RenderingDevice.SUPPORTS_RAY_QUERY))
    for s in ProjectSettings.get_property_list():
        if "file_logging" in s.name or "shader_cache" in s.name or "certificates" in s.name:print(s.name)
    quit()

