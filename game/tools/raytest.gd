extends SceneTree
const HEADER="""#version 460
#extension GL_EXT_ray_tracing : require
layout(set=0,binding=0) uniform accelerationStructureEXT scene;
layout(std430,set=0,binding=1) buffer Results { float samples[]; };
"""
const GENERATE="""
layout(location=0) rayPayloadEXT vec4 result;
void main(){
    result=vec4(0);
    traceRayEXT(scene,gl_RayFlagsOpaqueEXT,255,0,0,0,vec3(0,0,4),.001,vec3(0,0,-1),15.,0);
    for(int i=0;i<4;i++)samples[i]=result[i];
}
"""
const HIT="""
layout(location=0) rayPayloadInEXT vec4 result;
hitAttributeEXT vec2 bary;
void main(){result=vec4(1.,gl_HitTEXT,float(gl_PrimitiveID),1.);}
"""
const MISS="""
layout(location=0) rayPayloadInEXT vec4 result;
void main(){result=vec4(0,22.,0,1.);}
"""
var ticks:=0
var rd
var ids=[]
var output:RID
var complete=false
func _initialize():
    RenderingServer.call_on_render_thread(_test)
func _process(_delta):
    ticks+=1
    if ticks==9:RenderingServer.call_on_render_thread(_result)
    return complete or ticks>90
func _test():
    rd=RenderingServer.get_rendering_device()
    if rd==null or not rd.has_feature(RenderingDevice.SUPPORTS_RAY_QUERY):
        print("Ray queries unavailable")
        complete=true
        return
    var src=RDShaderSource.new()
    src.source_raygen=HEADER+GENERATE
    src.source_closest_hit=HEADER+HIT
    src.source_miss=HEADER+MISS
    var spirv=rd.shader_compile_spirv_from_source(src)
    var err=spirv.compile_error_raygen+spirv.compile_error_closest_hit+spirv.compile_error_miss
    if not err.is_empty():
        print("compile failure ",err)
        complete=true
        return
    var s=rd.shader_create_from_spirv(spirv)
    var stage=RDPipelineShader.new()
    stage.shader=s
    var group=RDHitGroup.new()
    group.closest_hit_shader=stage
    var pipe=rd.raytracing_pipeline_create([stage],[stage],[group],1)
    print("Ray pipeline ",pipe)
    if not pipe.is_valid():complete=true;return
    var data=PackedFloat32Array([-1,-1,0,1,-1,0,0,1,0]).to_byte_array()
    var vb=rd.vertex_buffer_create(data.size(),data,RenderingDevice.BUFFER_CREATION_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT | RenderingDevice.BUFFER_CREATION_DEVICE_ADDRESS_BIT)
    var geom=RDAccelerationStructureGeometry.new()
    geom.vertex_buffer=vb
    geom.vertex_count=3
    geom.vertex_stride=12
    geom.vertex_format=RenderingDevice.DATA_FORMAT_R32G32B32_SFLOAT
    geom.flags=RenderingDevice.ACCELERATION_STRUCTURE_GEOMETRY_OPAQUE_BIT
    var bs=rd.blas_create([geom],RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT)
    print("BLAS: ",bs," built ",rd.blas_build(bs))
    var inst=RDAccelerationStructureInstance.new()
    inst.transform=Transform3D.IDENTITY
    inst.mask=255
    var hit_sbt=rd.hit_sbt_create(pipe,1)
    print("hit sbt ",hit_sbt)
    inst.hit_sbt_range=rd.hit_sbt_range_alloc(hit_sbt,1)
    rd.hit_sbt_range_update(hit_sbt,inst.hit_sbt_range,0,PackedInt32Array([0]))
    inst.blas=bs
    inst.flags=RenderingDevice.ACCELERATION_STRUCTURE_INSTANCE_TRIANGLE_FACING_CULL_DISABLE_BIT
    var ts=rd.tlas_create(1,RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT)
    print("TLAS: ",ts," built ",rd.tlas_build(ts,[inst]))
    output=rd.storage_buffer_create(16)
    var env=RDUniform.new()
    env.binding=0
    env.uniform_type=RenderingDevice.UNIFORM_TYPE_ACCELERATION_STRUCTURE
    env.add_id(ts)
    var ss=RDUniform.new()
    ss.binding=1
    ss.uniform_type=RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
    ss.add_id(output)
    var set0=rd.uniform_set_create([env,ss],s,0)
    if not set0.is_valid():
        complete=true
        return
    var cl=rd.raytracing_list_begin()
    rd.raytracing_list_bind_raytracing_pipeline(cl,pipe)
    rd.raytracing_list_bind_uniform_set(cl,set0,0)
    rd.raytracing_list_trace_rays(cl,0,hit_sbt,1,1,1)
    rd.raytracing_list_end()
    ids=[set0,output,ts,bs,vb,hit_sbt,pipe,s]
func _result():
    if not output.is_valid():complete=true;return
    print("Intersection returned 1 / 4.0 / 0 / 1 expected. Actual ",rd.buffer_get_data(output).to_float32_array())
    for rid in ids:rd.free_rid(rid)
    complete=true

