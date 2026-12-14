extends CompositorEffect
## Godot 4.8 Vulkan hardware ray tracing compositor, on the main camera only.
## Allocation, pipeline setup and destruction happen on the rendering thread.
const FLAGS=RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT
const INPUT=RenderingDevice.BUFFER_CREATION_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT | RenderingDevice.BUFFER_CREATION_DEVICE_ADDRESS_BIT
var rd:RenderingDevice
var rshader:=RID()
var raypipe:=RID()
var cshader:=RID()
var combine:=RID()
var sampler:=RID()
var sbt:=RID()
var tlas:=RID()
var attributes:=RID()
var buffer:=RID()
var buffer_size:=Vector2i.ZERO
var ids:Array[RID]=[]
var active:=false
var failed:=false
var loaded:=false
var trace_count:=0
var debug_mode:=0
var lock=Mutex.new()
var sun=Vector4(0.,1.,0.,0.)
var rain=Vector2.ZERO
var winter:=0.
var near:=.093
var far:=3750.
var temporal:=true
var busy:=false
var shut_down:=false
var leaf_texture:Texture2D
var leaf_image:=RID()
var trees=[]

static func supported()->bool:
    var gpu=RenderingServer.get_rendering_device()
    return gpu!=null and gpu.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE) and gpu.has_feature(RenderingDevice.SUPPORTS_RAY_QUERY)

func _init():
    effect_callback_type=EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT
    needs_normal_roughness=true
    access_resolved_depth=true
    access_resolved_color=true
    enabled=false

func initialize():
    if loaded or busy or failed or not supported():return
    leaf_texture=load("res://art/botany.png")
    busy=true
    RenderingServer.call_on_render_thread(_setup)

func update(sky,c:Camera3D,diagnostic:int=0):
    lock.lock()
    sun=Vector4(sky.sun_dir.x,sky.sun_dir.y,sky.sun_dir.z,sky.darkness)
    rain=Vector2(sky.wet,sky.cloud)
    winter=sky.winter
    near=c.near
    far=c.far
    debug_mode=diagnostic
    lock.unlock()

func error(message):
    failed=true
    busy=false
    push_warning("RT unavailable: "+str(message))

func hold(id:RID)->RID:
    if id.is_valid():ids.push_front(id)
    return id

func _setup():
    rd=RenderingServer.get_rendering_device()
    if not rd:return error("No render device")
    var src=RDShaderSource.new()
    var stages=FileAccess.get_file_as_string("res://shaders/tracer.txt").split("//@stage")
    if stages.size()!=5:return error("Missing shaders")
    src.source_raygen=stages[0]+stages[1]
    src.source_closest_hit=stages[0]+stages[2]
    src.source_miss=stages[0]+stages[3]
    src.source_any_hit=stages[0]+stages[4]
    var spirv=rd.shader_compile_spirv_from_source(src)
    var err=spirv.compile_error_raygen+spirv.compile_error_closest_hit+spirv.compile_error_miss+spirv.compile_error_any_hit
    if not err.is_empty():return error(err)
    rshader=hold(rd.shader_create_from_spirv(spirv))
    if not rshader.is_valid():return error("Ray shader")
    var stage=RDPipelineShader.new()
    stage.shader=rshader
    var group=RDHitGroup.new()
    group.closest_hit_shader=stage
    group.any_hit_shader=stage
    raypipe=hold(rd.raytracing_pipeline_create([stage],[stage],[group],1))
    if not raypipe.is_valid():return error("Ray pipeline")
    var resolve=RDShaderSource.new()
    resolve.source_compute=FileAccess.get_file_as_string("res://shaders/resolve.txt")
    var compute=rd.shader_compile_spirv_from_source(resolve)
    if not compute.compile_error_compute.is_empty():return error(compute.compile_error_compute)
    cshader=hold(rd.shader_create_from_spirv(compute))
    combine=hold(rd.compute_pipeline_create(cshader))
    if not combine.is_valid():return error("Resolve pipeline")
    var smp=RDSamplerState.new()
    smp.min_filter=RenderingDevice.SAMPLER_FILTER_NEAREST
    smp.mag_filter=RenderingDevice.SAMPLER_FILTER_NEAREST
    sampler=hold(rd.sampler_create(smp))
    var file=FileAccess.open("res://world/tracing.bin",FileAccess.READ)
    if not file or file.get_buffer(4).get_string_from_ascii()!="RTX2":return error("Missing RT scene")
    var counts=[]
    var structs=[]
    for i in file.get_32():counts.append(file.get_32())
    leaf_image=RenderingServer.texture_get_rd_texture(leaf_texture.get_rid())
    var instances:Array[RDAccelerationStructureInstance]=[]
    sbt=hold(rd.hit_sbt_create(raypipe,1))
    if not sbt.is_valid():return error("SBT")
    var heap=rd.hit_sbt_range_alloc(sbt,1)
    if rd.hit_sbt_range_update(sbt,heap,0,PackedInt32Array([0]))!=OK:return error("SBT range")
    var offset=0
    for i in counts.size():
        var data=file.get_buffer(counts[i]*36)
        if data.size()!=counts[i]*36:return error("Corrupted vertex buffer")
        var vb=hold(rd.vertex_buffer_create(data.size(),data,INPUT))
        var geo=RDAccelerationStructureGeometry.new()
        geo.vertex_buffer=vb
        geo.vertex_count=counts[i]*3
        geo.vertex_stride=12
        geo.vertex_format=RenderingDevice.DATA_FORMAT_R32G32B32_SFLOAT
        geo.flags=RenderingDevice.ACCELERATION_STRUCTURE_GEOMETRY_OPAQUE_BIT if i==0 else 0
        var bs=hold(rd.blas_create([geo],FLAGS))
        if not bs.is_valid() or rd.blas_build(bs)!=OK:return error("BLAS build")
        structs.append([bs,offset])
        offset+=counts[i]
    for j in range(-1,trees.size()):
        var inst=RDAccelerationStructureInstance.new()
        var typ=0
        if j<0:
            inst.transform=Transform3D.IDENTITY
            inst.mask=1
        else:
            var tree=trees[j]
            typ=int(tree[2])+1
            inst.transform=Transform3D(Basis(Vector3.UP,tree[4]).scaled(Vector3.ONE*tree[3]),Vector3(tree[0],0.,tree[1]))
            inst.mask=2
        inst.hit_sbt_range=heap
        inst.id=structs[typ][1]
        inst.blas=structs[typ][0]
        inst.flags=RenderingDevice.ACCELERATION_STRUCTURE_INSTANCE_TRIANGLE_FACING_CULL_DISABLE_BIT
        instances.append(inst)
    tlas=hold(rd.tlas_create(instances.size(),FLAGS))
    if not tlas.is_valid() or rd.tlas_build(tlas,instances)!=OK:return error("TLAS build")
    var attr=file.get_buffer(offset*8)
    if attr.size()!=offset*8:return error("Corrupted material buffer")
    attributes=hold(rd.storage_buffer_create(attr.size(),attr))
    file.close()
    if not attributes.is_valid():return error("Attributes")
    busy=false
    loaded=true
    print("VULKAN RT: ",offset," unique triangles x ",instances.size()," structures. Raygen, alpha test, hit, miss and resolve ready.")

func target(size:Vector2i):
    if size==buffer_size:return
    if buffer.is_valid():rd.free_rid(buffer)
    buffer_size=size
    var fmt=RDTextureFormat.new()
    fmt.texture_type=RenderingDevice.TEXTURE_TYPE_2D
    fmt.format=RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
    fmt.width=size.x
    fmt.height=size.y
    fmt.usage_bits=RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
    buffer=rd.texture_create(fmt,RDTextureView.new(),[])

func bind(kind:int,index:int,target_id:RID):
    var u=RDUniform.new()
    u.binding=index
    u.uniform_type=kind
    if kind==RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE:u.add_id(sampler)
    u.add_id(target_id)
    return u

func _render_callback(phase:int,data):
    if phase!=EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT or not loaded or failed or shut_down:return
    var buffers:RenderSceneBuffersRD=data.get_render_scene_buffers()
    if not buffers or buffers.get_view_count()!=1:return
    var size=buffers.get_internal_size()
    if size.x<4 or size.y<4:return
    var low=Vector2i((size.x+1)/2,(size.y+1)/2)
    target(low)
    var ctx=data.get_render_scene_data()
    var ct=ctx.get_cam_transform()
    var proj=ctx.get_cam_projection()
    var c=ct.origin
    var x=ct.basis.x/absf(proj.x.x)
    var y=ct.basis.y/absf(proj.y.y)
    var z=-ct.basis.z
    var color=buffers.get_color_layer(0)
    var depth=buffers.get_depth_layer(0)
    if not buffers.has_texture("forward_clustered","normal_roughness"):return
    var normal=buffers.get_texture("forward_clustered","normal_roughness")
    const TEX=RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
    const IMG=RenderingDevice.UNIFORM_TYPE_IMAGE
    var uniforms=[
        bind(RenderingDevice.UNIFORM_TYPE_ACCELERATION_STRUCTURE,0,tlas),
        bind(TEX,1,depth),bind(TEX,2,normal),bind(IMG,3,buffer),
        bind(RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,4,attributes),bind(TEX,5,leaf_image)]
    var pass0=UniformSetCacheRD.get_cache(rshader,0,uniforms)
    var pass1=UniformSetCacheRD.get_cache(cshader,0,[bind(IMG,0,color),bind(TEX,1,depth),bind(TEX,2,normal),bind(TEX,3,buffer)])
    if not pass0.is_valid() or not pass1.is_valid():return error("Descriptor set")
    lock.lock()
    var pc=PackedFloat32Array([
        c.x,c.y,c.z,near,x.x,x.y,x.z,winter,y.x,y.y,y.z,0.,z.x,z.y,z.z,far,
        sun.x,sun.y,sun.z,sun.w,rain.x,rain.y,float(trace_count%16) if temporal else 0.,float(debug_mode),
        0.,0.,1./size.x,1./size.y]).to_byte_array()
    lock.unlock()
    var rt=rd.raytracing_list_begin()
    rd.raytracing_list_bind_raytracing_pipeline(rt,raypipe)
    rd.raytracing_list_bind_uniform_set(rt,pass0,0)
    rd.raytracing_list_set_push_constant(rt,pc,pc.size())
    rd.raytracing_list_trace_rays(rt,0,sbt,low.x,low.y,1)
    rd.raytracing_list_end()
    var cl=rd.compute_list_begin()
    rd.compute_list_bind_compute_pipeline(cl,combine)
    rd.compute_list_bind_uniform_set(cl,pass1,0)
    rd.compute_list_dispatch(cl,ceili(size.x/8.),ceili(size.y/8.),1)
    rd.compute_list_end()
    trace_count+=1
    if trace_count==2:print("VULKAN RT: dispatched ",low," for ",size," internal, eye ",c)

func shutdown():
    enabled=false
    shut_down=true
    if rd:RenderingServer.call_on_render_thread(_dispose)
func _dispose():
    if buffer.is_valid():rd.free_rid(buffer)
    for id in ids:rd.free_rid(id)
    buffer=RID()
    ids.clear()
    loaded=false

