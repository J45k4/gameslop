// The catalog art is a frame of the actual retained game, at its banner
// aspect ratio. Reuse the production textures, lighting and car models.
import "engine";
import "../game.flex";

fn main() {return scene_init();}
fn cover_frame(now) {
    engine_profile(world,ENGINE_FULL,16667);
    engine_resize(world,2079,756);
    // Park one lamp post closer to the hotel to keep its sign in frame.
    put(car(0),VZ,132000);px=297370;pz=136340;
    update_scene();
    return engine_camera(world,297370,1150,136340,292300,932,134060,2190000,195,1670000);
}
