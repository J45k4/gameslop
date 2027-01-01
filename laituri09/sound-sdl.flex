// The native sink owns the SDL device. Both mixers are shared with Web Audio.
import "sound.flex";

global qs_queue=0;
global qs_size=0;

fn qs_open() {
    if gui__int("SDL_InitSubSystem",16,0,0,0,0,0)<0 {return 0;}
    qs_queue=gui__symbol("SDL_QueueAudio");qs_size=gui__symbol("SDL_GetQueuedAudioSize");
    if !qs_queue || !qs_size {return 0;}
    // 256-frame periods keep the 86 ms and 107 ms fire intervals distinct.
    let spec=gui__zero(alloc(64),64);gui__put32(spec,QS_RATE);
    store8(spec+4,16);store8(spec+5,128);store8(spec+6,2);store8(spec+9,1);
    qs_device=gui__int("SDL_OpenAudioDevice",0,0,spec,0,0,0);
    syscall(11,spec,64,0,0,0,0);
    if qs_device<=0 {qs_device=0;return 0;}
    if !qs_prepare() {qs_close();return 0;}
    gui__call("SDL_PauseAudioDevice",qs_device,0,0,0,0,0);return 1;
}
fn qs_mix() {
    if !qs_device {return 0;}
    let queued=ffi_call_i32(qs_size,qs_device,0,0,0,0,0);
    if qs_muted {
        if queued>0 {gui__call("SDL_ClearQueuedAudio",qs_device,0,0,0,0,0);}
        return 0;
    }
    let n=QS_FRAMES-queued/4;
    if n<1 || n>QS_FRAMES {return 0;}
    qs_render(n);
    return ffi_call_i32(qs_queue,qs_device,qs_chunk,n*4,0,0,0)==0;
}
fn qs_close() {
    if qs_device {
        gui__call("SDL_CloseAudioDevice",qs_device,0,0,0,0,0);qs_device=0;
    }
    gui__call("SDL_QuitSubSystem",16,0,0,0,0,0);return 1;
}
