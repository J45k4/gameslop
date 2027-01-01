// A successful PNG write alone can hide a blank SDL backbuffer.
import "engine";
import "../graphics.flex";
import "../presentation.flex";

// Alternate full frames without CPU readback between them. A missing
// cross-context wait can present stale colours or reuse a busy target.
fn test_presentation() {
    if !platform_windows() {return 1;}
    let e=engine_create(160,90,8,ENGINE_AUTO);h_assert(e,"presentation scene");
    if engine_backend(e)!=ENGINE_GL {engine_close(e);return 1;}
    let w=gui_open("Presentation test",160,90,GUI_HIDDEN|GUI_RESIZABLE);
    h_assert(w && engine_profile(e,ENGINE_FULL,16667) && q_canvas_open(e,w),"presentation window");
    if q_read_fbo {
        let queued=q_queued;let data=engine_buffer(160*90*4);let i=0;
        while i<16 {
            let colour=0xe02010;if i%2 {colour=0x1020e0;}
            let size=160;if i>=8 {size=128;}
            h_assert(q_canvas_begin(e,w) && engine_fit(e,size,90) && engine_effects(e,0,0,1000) &&
                     engine_background(e,colour) && engine_render(e) && q_background(e,w,160,90) &&
                     q_read_fbo && q_queued==queued && (q_read_sync!=0)==queued,"shared frame");
            if i==6 || i==13 {
                h_assert(gui_read_pixels(w,data,160*4,160*90*4) &&
                         (load8(data)>load8(data+2))==(i%2==0),"current shared image");
            }
            h_assert(gui_present(w),"present shared image");i=i+1;
        }
        h_assert(q_canvas_release(w) && !q_read_sync && !q_queued,"release pending copy");
        engine_buffer_free(data,160*90*4);
    }
    gui_close(w);engine_close(e);gui_quit();return 1;
}

fn test_graphics() {
    qv_defaults();
    h_assert(qv_fit(2560,1440) && q_frame_w==1280 && q_frame_h==720,"default 3D budget");
    h_assert(qv_fit(1033,647) && q_frame_w==1033 && q_frame_h==647,"small window keeps native size");
    qv_put(QV_SIZE,3);
    h_assert(qv_fit(3840,2160) && q_frame_w==1920 && q_frame_h==1080,"1080p budget");
    qv_fit(2560,1080);
    h_assert(render__abs(q_frame_w*1080-q_frame_h*2560)<2560 && q_frame_w>1920 && q_frame_h<1080,
             "wide camera preserves aspect");
    qv_fit(16384,256);h_assert(en_dimensions(q_frame_w,q_frame_h),"legal dimensions at extreme aspect");
    qv_put(QV_SHADOW,0);qv_put(QV_CAP,5);qv_override=1;
    let n=4+QV_ROWS;let saved=h_take(n);h_copy(saved,qv_data,n);
    h_assert(qv_get(QV_QUALITY) && !load8(saved+4+QV_QUALITY),"command line does not overwrite preference");
    qv_defaults();
    h_assert(qv_decode(saved,n) && !qv_get(QV_QUALITY) && !qv_shadow_size(qv_get(QV_SHADOW)) &&
             !qv_fps(qv_get(QV_CAP)) && qv_get(QV_SIZE)==3,"restore graphics selections");
    qv_defaults();
    h_assert(!qv_decode(saved,n-1) && !qv_decode(saved,n+1),"reject partial or oversized preferences");
    store8(saved+4+QV_METERS,2);
    h_assert(!qv_decode(saved,n) && qv_get(QV_SIZE)==1 && qv_get(QV_SHADOW)==3,
             "invalid selection cannot apply a partial configuration");
    return 1;
}

fn capture_load(c,path) {
    let data=h_read(path);let image=image_decode(c,data,h_file_size);
    h_assert(image && image_width(image)==1280 && image_height(image)==720,
             h_cat("expected a 1280 x 720 capture in ",path));
    let p=image_pixels(image);let varied=0;let i=0;
    while i<1280*720 {
        if !h_bytes(p,p+i*4,3) {varied=varied+1;}
        i=i+1;
    }
    h_assert(varied>1280*720/10,h_cat("empty capture in ",path));
    return image;
}
fn main(argc,argv) {
    h_environment(argc,argv);h_assert(argc==3,"usage: capture satama.png menu.png");
    test_graphics();test_presentation();
    let c=image_context();h_assert(c,"image context");
    let game=capture_load(c,load64(argv+8));
    let menu=capture_load(c,load64(argv+16));
    h_assert(!h_bytes(image_pixels(game),image_pixels(menu),1280*720*4),"menu matches gameplay");
    image_free(game);image_free(menu);image_context_free(c);
    h_print(1,"Gameplay and menu captures passed\n");return 0;
}
