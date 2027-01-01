// One live scene. Keep the SDK's retained renderer in charge of the camera,
// visibility, shadow commands, mesh selection and instance packing.
global qm_lib=0;
global qm_device=0;
global qm_draw=0;
global qm_free=0;
global qm_cpu=0;

fn qm_close() {
    if qm_device {ffi_call(qm_free,qm_device,0,0,0,0,0);qm_device=0;ffi_close(qm_lib);qm_lib=0;}
    return 1;
}
fn qm_open(e) {
    if qm_cpu || !platform_macos() || engine_backend(e)!=ENGINE_SOFTWARE {return 0;}
    let lib=ffi_open("@executable_path/Frameworks/FlexMetal.dylib");
    if !lib {qm_cpu=1;return 0;}
    let create=ffi_symbol(lib,"flex_metal_create");
    qm_draw=ffi_symbol(lib,"flex_metal_draw");
    qm_free=ffi_symbol(lib,"flex_metal_free");
    if create && qm_draw && qm_free {qm_device=ffi_call(create,1280,720,load64(e),0,0,0);}
    qm_lib=lib;
    if !qm_device {ffi_close(lib);qm_lib=0;qm_cpu=1;return 0;}
    return engine_resize(e,1280,720);
}
fn qm_effects(e) {
    // The Metal bridge accepts shadow and colour commands, but not the
    // SDK's separate depth and post passes. Scale the shadow map on F4.
    let light=qv_exposure(qv_get(QV_LIGHT));
    if qm_device {
        engine_effects(e,ENGINE_SHADOW,1024+1024*qv_get(QV_QUALITY),light);
        return engine_profile(e,ENGINE_FULL,16667);
    }
    engine_effects(e,ENGINE_SHADOW|ENGINE_POST,512,light);
    if qv_get(QV_QUALITY) {return engine_profile(e,ENGINE_FULL,16667);}
    return engine_profile(e,ENGINE_FAST,16667);
}
fn qm_frame(e) {
    if qm_device {
        let start=en_clock(e);
        if !en_plan(e) {return 0;}
        let pixels=ffi_call(qm_draw,qm_device,engine_packet(e),0,0,0,0);
        if pixels {engine_timing(e,en_clock(e)-start);return pixels;}
        h_print(2,"Metal failed, switching to software\n");
        qm_close();qm_cpu=1;engine_fit(e,1280,720);qm_effects(e);en_reproject(e,15);
    }
    if !engine_render(e) {return 0;}
    if q_capture {
        while engine_refining(e) {if !engine_render(e) {return 0;}}
    }
    return engine_rgba(e);
}
