// Run inside the SDK Wasm host. Use the same buttons, scancodes and
// deadlines that the browser sends, including map changes and loss of focus.
import "../web/game.flex";
import "web-room.flex";

global test_us=1000000;
fn frame(ms) {
    test_us=test_us+ms*1000;
    h_assert(qw_frame(test_us)==q_live_scene,"Web frame");
    return 1;
}
fn press(key) {
    qw_event(GUI_KEY_DOWN,key,0,0,0,0,0);
    return qw_event(GUI_KEY_UP,key,0,0,0,0,0);
}
fn click(x,y) {
    qw_event(GUI_MOUSE_DOWN,0,x,y,0,0,1);
    return qw_event(GUI_MOUSE_UP,0,x,y,0,0,1);
}
fn check_field(id) {
    frame(16);
    h_assert(q_live_field==id && engine_running(q_live_scene) && engine_count(q_live_scene)>200,
        "arena did not change");
    h_assert(engine_browser_attach(q_live_scene,ENGINE_WEBGL2,1) && engine_browser_plan(q_live_scene) &&
        engine_stat(q_live_scene,ENGINE_BATCHES)>0,"WebGL draw packet");
    return 1;
}
fn check_budget() {
    let e=q_live_scene;
    engine_timing(e,120000);qw_budget(e);qw_budget(e);
    h_assert(!qw_light,"ignore transient slow frames");
    engine_timing(e,16000);qw_budget(e);
    engine_timing(e,120000);qw_budget(e);qw_budget(e);qw_budget(e);
    h_assert(qw_light && engine_width(e)==640,"slow GPU scales the scene");
    press(61);h_assert(qv_get(QV_QUALITY) && engine_width(e)==1280,"quality override");press(61);
    h_assert(engine_browser_attach(e,ENGINE_SOFTWARE,0),"software backend");
    qw_light=0;qw_budget(e);
    h_assert(qw_light && engine_width(e)==384,"software resolution");
    return 1;
}
fn check_touch() {
    qw_touch(1,0,320,470);qw_touch(0,0,320,470);frame(16);
    let yaw=q_yaw;
    qw_touch(1,17,150,400);qw_touch(1,0,1144,470);
    qw_touch(2,0,1180,492);frame(80);
    h_assert(q_front && q_trigger && q_shots && q_yaw!=yaw,"move, drag and fire together");
    qw_touch(0,0,1180,492);qw_touch(2,17,248,464);
    h_assert(!q_trigger && q_right_key && !q_front,"release fingers independently");
    qw_touch(1,60,994,384);h_assert(q_aiming,"touch aim");
    qw_touch(1,72,938,54);frame(16);
    h_assert(q_mode==2 && !q_aiming && !q_right_key,"tap pause");
    qw_touch(1,80,330,480);qw_touch(2,17,80,464);
    h_assert(q_mode==1 && !q_left,"ignore old contacts on resume");
    qw_touch(1,81,938,54);qw_touch(1,82,320,540);frame(16);
    h_assert(!q_mode && !qn_phase,"return to menu by touch");
    return 1;
}
fn main() {
    h_assert(qw_open(0) && !qw_live(),"load the menu");
    check_field(0);
    press(61);h_assert(qv_get(QV_QUALITY) && q_quality_notice,"quality toggle");press(61);
    press(17);frame(16);
    h_assert(!qn_phase && !qw_online() && qw_room_step(),"opening setup is offline");
    qw_room_leave();
    press(16);h_assert(qw_muted(),"mute");press(16);
    click(472,410);h_assert(q_weapon,"select M4");
    h_assert(press(40),"start on the key gesture");frame(16);
    // Enter match is a DOM button. It can enable the touch HUD before
    // the first canvas contact, including when joining a running game.
    qw_touch_ready();
    h_assert(qw_overlay() && !qw_contact(qw_move),"touch HUD before the first canvas tap");
    let z=q_pz;let yaw=q_yaw;
    qw_event(GUI_KEY_DOWN,26,0,0,0,0,0);
    qw_event(GUI_MOUSE_MOVE,0,0,0,12,4,0);click(10,10);frame(100);
    h_assert(q_pz<z && q_yaw!=yaw && q_shots==1 && load64(q_mag())==29,"walk, look and shoot");
    let samples=qs_samples(512);let i=0;
    while i<2048 && !load8(samples+i) {i=i+1;}
    h_assert(i<2048 && !qs_samples(1025),"bounded PCM stream");
    press(21);frame(100);h_assert(q_load,"reload");
    qw_event(GUI_FOCUS,0,0,0,0,0,0);
    let t=q_time;frame(160);
    h_assert(q_mode==2 && !q_front && !qw_live() && t==q_time,"pause on focus loss");
    qw_event(GUI_FOCUS,1,0,0,0,0,0);press(40);frame(100);
    h_assert(q_time>t && !q_front,"resume without stuck input");
    press(41);press(42);frame(16);
    h_assert(!q_mode && !qn_phase,"return to main menu");
    let game=0;
    while game<4 {
        press(79);
        if game<2 {press(14);}
        let field=q_chosen_field(game);
        check_field(field);
        if game==3 {press(14);field=4;check_field(field);}
        h_assert(click(330,476),"start practice on click");frame(16);
        h_assert(q_mode==1 && qn_game==game && qn_phase==4 && qn_offline && qn_field==field,
            "offline practice");
        i=0;while i<21 {frame(160);i=i+1;}
        h_assert(!qn_countdown && q_time>0 && !qw_online(),"bots running");
        press(41);t=q_time;frame(100);
        h_assert(q_mode==2 && t==q_time,"pause offline");
        press(42);frame(16);
        h_assert(!qn_phase && !q_mode && !q_duel,"leave practice");
        game=game+1;
    }
    press(79);check_field(Q_RANGE);
    press(40);frame(16);click(12,12);frame(16);
    h_assert(q_training() && q_hits==1 && q_bulls==1 && q_range_drawn==1,"training shot");
    qw_touch(1,0,110,665);qw_touch(0,0,110,665);frame(16);
    h_assert(!q_hits && !q_shots && !q_range_drawn,"clear the range by touch");
    press(41);press(42);press(79);check_field(2);check_touch();check_budget();
    check_rooms();
    click(316,540);h_assert(qw_room_step() && !qw_online(),"multiplayer menu");
    qw_room_leave();press(41);h_assert(!qw_frame(test_us+1000),"back to launcher");
    h_print(1,"Web gameplay passed\n");
    return 0;
}
