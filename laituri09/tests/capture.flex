// A successful PNG write alone can hide a blank SDL backbuffer.
import "engine";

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
    let c=image_context();h_assert(c,"image context");
    let game=capture_load(c,load64(argv+8));
    let menu=capture_load(c,load64(argv+16));
    h_assert(!h_bytes(image_pixels(game),image_pixels(menu),1280*720*4),"menu matches gameplay");
    image_free(game);image_free(menu);image_context_free(c);
    h_print(1,"Gameplay and menu captures passed\n");return 0;
}
