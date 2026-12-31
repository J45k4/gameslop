// The game uses an SDL canvas for text, primitives and input. On Windows,
// share the SDK's offscreen colour texture with SDL's OpenGL renderer so
// composing the HUD does not require reading and uploading a whole frame.
// The regular SDK pixel path also works without WGL or texture sharing.
import "engine";

global q_context=0;
global q_read_fbo=0;

fn q_canvas_context(w) {
    gui__gl_current=0;
    return gui__int("SDL_GL_MakeCurrent",load64(gui__record(w)),q_context,0,0,0,0)==0;
}
fn q_gl_canvas(e,w,driver) {
    let p=gui__record(w);let d=load64(e+40);
    if !render_live(d) {return 0;}
    // Test sharing with a sync object, whose name can't alias a texture
    // in the renderer's private namespace if the driver ignored sharing.
    let probe=render_gl(d,"glFenceSync",0x9117,0,0,0,0,0);
    if !probe {return 0;}
    let check=gui_gl_cached_proc(load64(d),"glIsSync");
    let gen=gui_gl_cached_proc(load64(d),"glGenFramebuffers");
    let renderer=0;
    if gui__int("SDL_GL_SetAttribute",22,1,0,0,0,0)==0 {
        renderer=gui__call("SDL_CreateRenderer",load64(p),driver,0,0,0,0);
        gui__int("SDL_GL_SetAttribute",22,0,0,0,0,0);
    }
    gui__gl_current=0;
    if renderer {
        q_context=gui__call("SDL_GL_GetCurrentContext",0,0,0,0,0,0);
        if q_context && check && gen && (ffi_call(check,probe,0,0,0,0,0)&255) {
            gui__int("SDL_GL_SetSwapInterval",0,0,0,0,0,0);
            store64(gui__scratch,0);ffi_call(gen,1,gui__scratch,0,0,0,0);
            q_read_fbo=load64(gui__scratch);
        }
        if !q_read_fbo {
            gui__call("SDL_DestroyRenderer",renderer,0,0,0,0,0);q_context=0;
        }
    }
    render_gl(d,"glDeleteSync",probe,0,0,0,0,0);
    if !q_read_fbo {return 0;}
    store64(p+8,renderer);
    return q_canvas_context(w) && gui__dimensions(p);
}
fn q_canvas_open(e,w) {
    if platform_windows() && engine_backend(e)==ENGINE_GL {
        let count=gui__int("SDL_GetNumRenderDrivers",0,0,0,0,0,0);let i=0;
        while i<count {
            if gui__int("SDL_GetRenderDriverInfo",i,gui__scratch,0,0,0,0)==0 &&
               h_equal(load64(gui__scratch),"opengl") && q_gl_canvas(e,w,i) {return 1;}
            i=i+1;
        }
    }
    return gui_canvas_open(w,engine_backend(e)==ENGINE_GL);
}
// FBOs belong to a context, textures to a share group. A map switch
// replaces the engine and needs a fresh share group for the same window.
fn q_canvas_release(w) {
    if !q_context {return 1;}
    let p=gui__record(w);
    gui__call("SDL_DestroyRenderer",load64(p+8),0,0,0,0,0);
    store64(p+8,0);store64(p+16,0);q_context=0;q_read_fbo=0;gui__gl_current=0;
    return 1;
}
fn q_blit(e,w,width,height) {
    // The pinned native SDK keeps its colour and post targets in the
    // device record. Resolve them anew after each fit or effects change.
    let d=load64(e+40);let window=load64(d);let device=e+10240;
    let target=load64(device+56);
    if load64(engine_packet(e)+112) {target=load64(device+72);}
    let texture=render_target_texture(target);
    let bind=gui_gl_cached_proc(window,"glBindFramebuffer");
    let attach=gui_gl_cached_proc(window,"glFramebufferTexture2D");
    let check=gui_gl_cached_proc(window,"glCheckFramebufferStatus");
    let blit=gui_gl_cached_proc(window,"glBlitFramebuffer");
    let finish=gui_gl_cached_proc(window,"glFinish");
    let error=gui_gl_cached_proc(window,"glGetError");
    if !texture || !bind || !attach || !check || !blit || !finish || !error || !q_canvas_context(w) {return 0;}
    ffi_call(bind,0x8ca8,q_read_fbo,0,0,0,0);
    ffi_call(attach,0x8ca8,0x8ce0,0x0de1,texture,0,0);
    let ready=(ffi_call(check,0x8ca8,0,0,0,0,0)&0xffffffff)==0x8cd5;
    if ready {
        let args=gui__zero(gui__scratch,80);
        store64(args+16,engine_width(e));store64(args+24,engine_height(e));
        store64(args+48,width);store64(args+56,height);
        store64(args+64,0x4000);store64(args+72,0x2601);
        ffi_call_words(blit,args);
    }
    // The SDK finishes its offscreen writes before returning. Complete
    // the read before the next engine frame can reuse or resize the target.
    ffi_call(attach,0x8ca8,0x8ce0,0x0de1,0,0,0);
    ffi_call(bind,0x8ca8,0,0,0,0,0);ffi_call(finish,0,0,0,0,0,0);
    return !(ffi_call(error,0,0,0,0,0,0)&0xffffffff) && ready;
}
fn q_background(e,w,width,height) {
    if q_read_fbo && engine_backend(e)==ENGINE_GL && engine_preview_method(e)==ENGINE_RASTERIZED {
        if q_blit(e,w,width,height) {return 1;}
        q_read_fbo=0;
    }
    let x=engine_width(e);let y=engine_height(e);let pixels=engine_rgba(e);
    if q_context && !q_canvas_context(w) {return 0;}
    return pixels && gui_clear(w,0x05101b) && gui_pixels(w,pixels,x,y,x*4,x*y*4);
}
