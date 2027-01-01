// Laituri 09 — solo practice and direct multiplayer in a cargo terminal.
import "engine";
import "transport.flex";
import "play.flex";
import "sdl.flex";
import "graphics-menu.flex";
import "metal.flex";
import "presentation.flex";

global q_capture=0;
fn q_device_effects(e,flags) {
    if platform_macos() && engine_backend(e)==ENGINE_SOFTWARE {return qm_effects(e);}
    return engine_effects(e,flags,qv_shadow_size(qv_get(QV_SHADOW)),qv_exposure(qv_get(QV_LIGHT)));
}
fn q_device_open(e) {
    if platform_macos() && engine_backend(e)==ENGINE_SOFTWARE {
        if !qm_open(e) {engine_fit(e,1280,720);}
    }else {
        if engine_backend(e)==ENGINE_SOFTWARE {engine_fit(e,1280,720);}
        engine_profile(e,ENGINE_FULL,16667);
    }
    return q_effects(e);
}
fn q_device_close() {
    let shared=q_context!=0;
    if shared {q_text_reset();h_assert(q_canvas_release(q_window),"could not release the HUD");}
    qm_close();return shared;
}
fn q_device_reopen(e) {
    h_assert(q_canvas_open(e,q_window),"could not reopen the HUD");
    q_canvas=load64(gui__record(q_window)+8);
    gui__int("SDL_SetRenderDrawBlendMode",q_canvas,1,0,0,0,0);
    q_layout();
    return 1;
}
fn q_sdl_input(ev) {
    let kind=gui_event_kind(ev);
    if kind==GUI_RENDER_RESET {q_text_reset();return q_layout();}
    if kind==GUI_RESIZE && gui_event_window(ev)==q_window {return q_layout();}
    return q_input(ev);
}
// Fit before setting the camera, including the first frame after a map change.
fn q_draw(e) {
    if !q_canvas_begin(e,q_window) {return 0;}
    // The Metal adapter owns a fixed-size render target. All other
    // backends fit the scene to the drawable before updating the camera.
    if !qm_device && !engine_fit(e,q_frame_w,q_frame_h) {return 0;}
    if !q_view(e) {return 0;}
    if qm_device {
        let p=qm_frame(e);let w=engine_width(e);let h=engine_height(e);
        if !p || !gui_clear(q_window,0x05101b) || !gui_pixels(q_window,p,w,h,w*4,w*h*4) {return 0;}
    }else {
        if !engine_render(e) {return 0;}
        if q_capture {
            while engine_refining(e) {if !engine_render(e) {return 0;}}
        }
        if !q_background(e,q_window,q_screen_w,q_screen_h) {return 0;}
    }
    q_overlay();
    if q_capture {
        let data=engine_buffer(1280*720*4);
        let ok=gui_read_pixels(q_window,data,1280*4,1280*720*4) && comp_png(q_capture,data,1280,720);
        engine_buffer_free(data,1280*720*4);q_capture=0;
        if !ok {return 0;}
    }
    return gui_present(q_window);
}
fn q_run(e) {
    let ev=gui_event();let last=en_clock(e);let carry=0;
    q_fps_since=last;let deadline=last;
    while !q_exit {
        while gui_poll(ev) {q_sdl_input(ev);}
        if q_exit {return 1;}
        let now=en_clock(q_live_scene);
        carry=carry+render__limit(now-last,0,160000);last=now;
        let dt=carry/1000;carry=carry%1000;
        q_advance(now,dt);qs_mix();
        if !q_draw(q_live_scene) {return 0;}
        let end=en_clock(q_live_scene);
        q_count_frame(end);
        // Carry fractional milliseconds across frames. Input can wake
        // the idle menu early, but must not defeat the gameplay FPS cap.
        let cap=qv_fps(qv_get(QV_CAP));
        if q_mode!=1 && (qn_phase!=4 || qn_offline) {
            let wait=(28000-(end-now))/1000;if wait>0 {gui_wait(wait);}
            deadline=end;
        }else if cap {
            deadline=en_max(end,deadline+1000000/cap);
            let wait=(deadline-end)/1000;if wait>0 {gui_delay(wait);}
        }else {deadline=end;}
    }
    return 1;
}
fn main(argc,argv) {
    h_environment(argc,argv);let menu=0;let aim=0;let mute=0;let bench=0;let fast=0;
    qv_defaults();let i=1;
    while i<argc {
        let a=load64(argv+i*8);
        if h_equal(a,"--capture") && i+1<argc {i=i+1;q_capture=load64(argv+i*8);}
        if h_equal(a,"--menu") {menu=1;}
        if h_equal(a,"--field") && i+1<argc {
            i=i+1;q_live_field=render__limit(h_number(load64(argv+i*8)),0,Q_RANGE);
            if q_training() {q_solo_mode=Q_TRAINING;}
            else if q_live_field>=3 {q_aim_choice=q_live_field;q_solo_mode=3;}
            else {q_solo_mode= -1;q_field_choice=q_live_field;}
        }
        if h_equal(a,"--training") {q_solo_mode=Q_TRAINING;q_live_field=Q_RANGE;}
        if h_equal(a,"--m4") {q_weapon=1;}
        if h_equal(a,"--aim") {aim=1;}
        if h_equal(a,"--software") {qm_cpu=1;}
        if h_equal(a,"--mute") {mute=1;}
        if h_equal(a,"--benchmark") {bench=1;}
        if h_equal(a,"--quality") {qv_override=1;}
        if h_equal(a,"--fast") {fast=1;}
        i=i+1;
    }
    if q_capture {qv_override=1;}
    if fast {qv_override=0;}
    let test=q_capture || bench;
    if !test {qv_load();}
    let e=engine_create(1280,720,4096,ENGINE_AUTO);h_assert(e,"renderer initialization");
    h_assert(q_world(e),"scene initialization");
    let w=gui_open("Laituri 09",1280,720,GUI_HIDDEN|GUI_RESIZABLE);
    h_assert(w && q_canvas_open(e,w),"SDL window");
    h_assert(q_hud_open(w) && qn_ui_init(),"SDL2_ttf fonts");
    if test {
        if !menu {q_mode=1;}q_aim=aim*1000;
        h_assert(q_draw(e),"capture");
        if qm_device {h_print(1,"Preview uses raster\nEngine backend is Metal 1280x720\n");}
        else {
            h_print(1,h_cat("Preview uses ",engine_preview_method_name(e)));
            if engine_preview_method(e)==ENGINE_RAY_TRACED {
                let samples=engine_preview_samples(e);
                if samples==1 {h_print(1," (1 sample)");}
                else {h_print(1,h_cat3(" (",h_int(samples)," samples)"));}
            }else if engine_preview_reason(e) {
                h_print(1,h_cat3(" (",engine_preview_reason_name(e),")"));
            }
            h_print(1,h_cat3("\nEngine backend is ",engine_backend_name(e),"\n"));
        }
        if bench {
            let t=gui_ticks();i=0;
            while i<60 {
                q_look(1,0);q_tick(16,0,0,0);h_assert(q_draw(e),"live frame");i=i+1;
            }
            h_print(1,h_cat3("60 frames in ",h_int(gui_ticks()-t)," ms\n"));
        }
    }else {
        qs_muted=mute;qs_open();
        h_assert(q_draw(e),"first frame");gui_show(w,1);
        if qv_get(QV_FULL) && !qv_fullscreen(1) {qv_put(QV_FULL,0);}
        let ok=q_run(e);q_release();qs_close();h_assert(ok,"drawing failed");
    }
    qnet_stop();q_hud_close();q_canvas_drain(w);gui_close(w);qm_close();engine_close(q_live_scene);gui_quit();return 0;
}
