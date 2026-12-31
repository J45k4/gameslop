// Native drawing and audio sinks. Simulation, layout and mixing are shared.
import "gui/draw.flex";
global qs_queue=0;
global qs_size=0;
global q_canvas=0;
global q_color=0;
global q_fill=0;
global q_line=0;
global q_rect=0;
global q_labels=0;
global q_label_next=0;
fn q_layout() {
    if !gui_window_pixel_size(q_window,q_rect) {return 0;}
    let w=load64(q_rect);let h=load64(q_rect+8);
    if w<1 || h<1 {return 1;}
    q_screen_w=w;q_screen_h=h;
    q_input_w=en_max(1,gui_width(q_window));q_input_h=en_max(1,gui_height(q_window));
    q_hud_w=en_min(w,(h*16+4)/9);q_hud_h=en_min(h,(w*9+8)/16);
    // Keep the 3D pixel budget at 720p on large displays. The SDK can
    // further reduce the backing image on a software renderer.
    let scale=100000;
    if w*h>1280*720 {scale=fixed3_root(1280*720*10000000000/(w*h));}
    q_frame_w=en_max(1,(w*scale+50000)/100000);
    q_frame_h=en_max(1,(h*scale+50000)/100000);
    q_frame_w=en_min(q_frame_w,64*q_frame_h);q_frame_h=en_min(q_frame_h,64*q_frame_w);
    q_mx= -1;q_my= -1;return 1;
}
fn q_hud_open(w) {
    q_labels=engine_buffer(64*80);if q_labels {gui__zero(q_labels,64*80);}
    q_window=w;q_canvas=load64(gui__record(w)+8);
    q_color=gui__symbol("SDL_SetRenderDrawColor");q_line=gui__symbol("SDL_RenderDrawLine");
    q_fill=gui__symbol("SDL_RenderFillRect");q_rect=alloc(16);q_num=alloc(32);
    if !q_layout() {return 0;}
    gui__int("SDL_SetRenderDrawBlendMode",q_canvas,1,0,0,0,0);
    q_small=gui_font_open("monospace",16,1);
    q_label=gui_font_open("sans-serif",16,1);q_copy=gui_font_open("sans-serif",19,0);
    q_value=gui_font_open("Impact",29,0);q_big=gui_font_open("Impact",50,0);
    q_display=gui_font_open("Impact",110,0);
    if !q_small || !q_label || !q_copy || !q_value || !q_big || !q_display {return 0;}
    return q_hud_layout();
}
fn q_hud_close() {
    if q_labels {q_text_reset();engine_buffer_free(q_labels,64*80);q_labels=0;}
    gui_font_close(q_display);gui_font_close(q_big);gui_font_close(q_value);
    gui_font_close(q_copy);gui_font_close(q_label);gui_font_close(q_small);
    syscall(11,q_num,32,0,0,0,0);syscall(11,q_rect,16,0,0,0,0);return 1;
}
fn q_ink_set(rgb,a) {return ffi_call_i32(q_color,q_canvas,rgb>>16,(rgb>>8)&255,rgb&255,a,0);}
fn q_pixels(x,y,w,h,rgb,a) {
    if w<1 || h<1 {return 0;}
    q_ink_set(rgb,a);
    gui__put32(q_rect,x);gui__put32(q_rect+4,y);gui__put32(q_rect+8,w);gui__put32(q_rect+12,h);
    return ffi_call_i32(q_fill,q_canvas,q_rect,0,0,0,0);
}
fn q_stroke(x,y,u,v,rgb,a) {
    q_ink_set(rgb,a);return ffi_call_i32(q_line,q_canvas,q_ui_x(x),q_ui_y(y),q_ui_x(u),q_ui_y(v),0);
}
// Cache short HUD labels as transparent SDK layers. Include the bytes of
// the label itself because the clock and scores share a scratch string.
fn q_text_reset() {
    if !q_labels {return 1;}
    let i=0;
    while i<64 && load64(q_labels+i*80) {gui_texture_close(load64(q_labels+i*80));i=i+1;}
    gui__zero(q_labels,64*80);q_label_next=0;return 1;
}
fn q_label_draw(tex,x,y,w,h) {
    return gui_texture_draw(q_window,tex,q_ui_x(x),q_ui_y(y),
                            en_max(1,(w*q_hud_w+640)/1280),en_max(1,(h*q_hud_h+360)/720));
}
fn q_text(font,s,x,y,rgb) {
    if !load8(s) {return 1;}
    let cache=q_labels && h_len(s)<40;
    if (!cache || q_mode!=1) && q_hud_w==1280 && q_hud_h==720 {
        return gui_text_draw(q_window,font,s,rgb,q_ui_x(x),q_ui_y(y));
    }
    let i=0;
    while cache && i<64 && load64(q_labels+80*i) {
        let t=q_labels+80*i;
        if load64(t+8)==font && load64(t+16)==rgb && h_equal(t+40,s) {
            return q_label_draw(load64(t),x,y,load64(t+24),load64(t+32));
        }
        i=i+1;
    }
    let w=gui_text_width(font,s);let h=gui_font_height(font);
    let tex=gui_texture_layer(q_window,w,h);
    if tex && gui_texture_target(q_window,tex) {
        let ok=gui_texture_clear(q_window) && gui_text_layer_draw(q_window,font,s,rgb,0,0);
        h_assert(gui_texture_target(q_window,0),"restore HUD");
        if ok {
            let drawn=q_label_draw(tex,x,y,w,h);
            if !cache {gui_texture_close(tex);return drawn;}
            let t=q_labels+80*q_label_next;q_label_next=(q_label_next+1)%64;
            if load64(t) {gui_texture_close(load64(t));}
            en_vec(t,tex,font,rgb);
            store64(t+24,w);store64(t+32,h);h_copy(t+40,s,h_len(s)+1);
            return drawn;
        }
    }
    if tex {gui_texture_close(tex);}
    return gui_text_draw(q_window,font,s,rgb,q_ui_x(x),q_ui_y(y));
}

fn qs_open() {
    if gui__int("SDL_InitSubSystem",16,0,0,0,0,0)<0 {return 0;}
    let spec=gui__zero(alloc(64),64);gui__put32(spec,22050);
    store8(spec+4,16);store8(spec+5,128);store8(spec+6,2);store8(spec+9,2);
    qs_device=gui__int("SDL_OpenAudioDevice",0,0,spec,0,0,0);
    syscall(11,spec,64,0,0,0,0);
    if qs_device<=0 {qs_device=0;return 0;}
    qs_queue=gui__symbol("SDL_QueueAudio");qs_size=gui__symbol("SDL_GetQueuedAudioSize");
    qs_prepare();
    gui__call("SDL_PauseAudioDevice",qs_device,0,0,0,0,0);return 1;
}
fn qs_mix() {
    if !qs_device {return 0;}
    let n=1024-ffi_call_i32(qs_size,qs_device,0,0,0,0,0)/4;if n<180 {return 0;}
    if !qs_samples(n) {return 0;}
    return ffi_call_i32(qs_queue,qs_device,qs_chunk,n*4,0,0,0)==0;
}
fn qs_close() {
    if qs_device {
        gui__call("SDL_CloseAudioDevice",qs_device,0,0,0,0,0);qs_device=0;
        syscall(11,qs_voices,288,0,0,0,0);syscall(11,qs_wave,288000,0,0,0,0);
        syscall(11,qs_chunk,4096,0,0,0,0);
    }
    gui__call("SDL_QuitSubSystem",16,0,0,0,0,0);return 1;
}
