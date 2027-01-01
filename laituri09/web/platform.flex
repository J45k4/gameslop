// Browser device hooks for the shared 1280 x 720 overlay and GUI event ABI.
// Only the canvas primitives and device lifecycle cross into the page.
import "../flexscript/scripts/lib/host.flex";
import "../flexscript/lib/ffi.flex";

global GUI_QUIT=1;
global GUI_CLOSE=2;
global GUI_FOCUS=4;
global GUI_KEY_DOWN=5;
global GUI_KEY_UP=6;
global GUI_TEXT=7;
global GUI_MOUSE_MOVE=8;
global GUI_MOUSE_DOWN=9;
global GUI_MOUSE_UP=10;
global GUI_WHEEL=11;
global qw_ev=0;
global qw_focus=1;
global qw_now=0;
global qw_light=0;
global qw_slow=0;
global qv_visible=0;

fn gui__zero(p,n) {return h_zero(p,n);}
fn gui__u32(p) {return load8(p)|(load8(p+1)<<8)|(load8(p+2)<<16)|(load8(p+3)<<24);}
fn gui__i32(p) {let n=gui__u32(p);if n&0x80000000 {return n-0x100000000;}return n;}
fn gui_event_kind(ev) {return load64(ev);}
fn gui_event_window(ev) {return load64(ev+8);}
fn gui_event_code(ev) {return load64(ev+16);}
fn gui_event_x(ev) {return load64(ev+24);}
fn gui_event_y(ev) {return load64(ev+32);}
fn gui_event_dx(ev) {return load64(ev+40);}
fn gui_event_dy(ev) {return load64(ev+48);}
fn gui_event_button(ev) {return load64(ev+56);}
fn gui_event_repeat(ev) {return load64(ev+64);}
fn gui_event_modifiers(ev) {return load64(ev+72);}
fn gui_event_text(ev) {return ev+80;}
fn gui_ticks() {return qw_now/1000;}
fn gui_focused(w) {return qw_focus;}
fn gui_relative_mouse(w,active) {return 1;}
fn gui_fullscreen(w,active) {return syscall(106,active,0,0,0,0,0);}

// The browser uses real text inputs and explicit clipboard buttons in its
// WebRTC dialog. Native TCP setup and its clipboard hooks are unused.
fn gui_text_input(active) {return 0;}
fn gui_clipboard_read() {return 0;}
fn gui_clipboard_release(text) {return 0;}
fn gui_clipboard_copy(text) {return 0;}

fn q_pixels(x,y,w,h,rgb,a) {
    if w<1 || h<1 {return 0;}
    return syscall(101,x,y,w,h,rgb,a);
}
fn q_stroke(x,y,u,v,rgb,a) {return syscall(102,x,y,u,v,rgb,a);}
fn q_text(font,s,x,y,rgb) {return syscall(103,font,s,x,y,rgb,0);}
fn gui_text_width(font,s) {return syscall(104,font,s,0,0,0,0);}
fn qw_circle(x,y,r,fill,line) {return syscall(107,x,y,r,fill,line,0);}

// Browser graphics use the canvas budget and the page's fullscreen API.
// The persistent SDL settings panel is only available on the desktop.
fn qv_button(draw) {return 0;}
fn qv_open() {return 0;}
fn qv_input(ev) {return 0;}
fn qv_menu() {return 0;}
fn qv_toggle(row) {
    let active=!qv_get(row);
    if row==QV_FULL {return gui_fullscreen(q_window,active);}
    qv_put(row,active);
    if row==QV_QUALITY {return q_effects(q_live_scene);}
    return 1;
}

fn q_device_effects(e,flags) {
    if qw_light && !qv_get(QV_QUALITY) {
        engine_profile(e,ENGINE_FAST,16667);
        if engine_backend(e)==ENGINE_SOFTWARE {engine_resize(e,384,216);}
        else {engine_resize(e,640,360);}
        return engine_effects(e,0,0,1000);
    }
    engine_profile(e,ENGINE_ADAPTIVE,16667);
    engine_resize(e,1280,720);
    return engine_effects(e,flags,1024,1000);
}
fn q_device_open(e) {
    qw_light=0;qw_slow=0;
    return q_effects(e);
}
fn q_device_close() {
    // Drop the presenter before the allocator can reuse this engine address.
    syscall(105,0,0,0,0,0,0);return 0;
}
fn q_device_reopen(e) {return 1;}

// Keep the full-size HUD while reducing 3D work on slow devices. Use the
// engine's measured render and queue times, never the gap between inputs.
fn qw_budget(e) {
    if qw_light || qv_get(QV_QUALITY) {return 0;}
    if engine_work_us(e)>100000 {qw_slow=qw_slow+1;}else {qw_slow=0;}
    if qw_slow>=3 || engine_backend(e)==ENGINE_SOFTWARE {
        qw_light=1;return q_effects(e);
    }
    return 0;
}
