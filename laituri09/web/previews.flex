// Regenerate the launcher's arena cards from the actual retained scenes.
// Use a slightly elevated, HUD-free camera to show each field's layout.
import "engine";
import "../fields.flex";

fn preview_camera(e,id) {
    if id==0 {return engine_camera(e,-1350,2960,17800,-2000,2350,-12000,1480000,40,120000);}
    if id==1 {return engine_camera(e,-4300,3820,16800,1600,2460,-3600,1370000,40,120000);}
    if id==2 {return engine_camera(e,850,3120,18300,-1300,2900,-13800,1320000,40,120000);}
    if id==3 {return engine_camera(e,5900,3420,9400,-4000,1240,-8100,1420000,40,120000);}
    if id==Q_RANGE {return engine_camera(e,-3220,2360,8080,1200,1610,-250,1300000,40,120000);}
    return engine_camera(e,5100,2810,9200,-4100,2780,-12700,1640000,40,120000);
}
fn main(argc,argv) {
    h_environment(argc,argv);
    h_assert(q_alloc(),"arena memory");
    let i=0;
    while i<=Q_RANGE {
        let e=engine_create(1024,576,4096,ENGINE_AUTO);
        h_assert(e && engine_effects(e,ENGINE_SHADOW|ENGINE_POST,2048,1000) &&
            engine_profile(e,ENGINE_FULL,16667) && quay_field(e,i) && preview_camera(e,i),"build arena");
        let path=h_cat3("build/arena-",h_int(i),".png");
        h_assert(engine_photo(e,path,ENGINE_AUTO,0,0,0),"arena photo");
        h_print(1,h_cat3(q_field_name(i)," ",engine_photo_method_name(e)));h_print(1,"\n");
        engine_close(e);
        let args=h_args("magick",path,"-strip","-quality","88",h_cat3("assets/arena-",h_int(i),".webp"));
        h_ok(args);
        i=i+1;
    }
    return 0;
}
