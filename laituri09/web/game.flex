// Laituri 09 browser entry points. Solo and WebRTC share the match simulation.
import "engine";
import "platform.flex";
import "rtc-transport.flex";
import "../play.flex";
import "room.flex";
import "touch.flex";

global qw_carry=0;

fn qw_open(field) {
    q_browser=1;qv_defaults();qv_put(QV_METERS,0);
    q_live_field=field;if field<0 || field>Q_RANGE {q_live_field=0;}
    if q_training() {q_solo_mode=Q_TRAINING;}
    else if q_live_field>=3 {q_aim_choice=q_live_field;q_solo_mode=3;}
    else {q_field_choice=q_live_field;}
    let e=engine_create(1280,720,4096,ENGINE_AUTO);
    if !e || !q_world(e) || !qn_ui_init() {return 0;}
    qw_ev=alloc(128);q_num=alloc(32);
    if qw_ev<=0 || q_num<=0 {return 0;}
    q_small=1;q_label=2;q_copy=3;q_value=4;q_big=5;q_display=6;
    q_hud_layout();
    qs_device=qs_prepare_rate(22050);
    return e;
}

fn qw_live() {
    // A practice match is armed on the initiating gesture. Its first
    // simulation tick sets q_mode, too late to request browser mouse lock.
    return q_mode==1 || (qn_phase==4 && !q_net_active);
}
fn qw_animating() {
    if qw_online() && qn_phase==4 && !qwr_enter {return 1;}
    return qw_live() || q_mode==3 && (q_feed_entry(0) || q_fall_ms<1000 && !q_hp);
}
fn qw_event(kind,key,x,y,dx,dy,button) {
    if kind==GUI_FOCUS {qw_focus=key;if !key {qw_release_touches();}}
    if qwr_panel {return 0;}
    en_vec(qw_ev,kind,q_window,key);
    en_vec(qw_ev+24,x,y,dx);en_vec(qw_ev+48,dy,button,0);
    q_input(qw_ev);
    if (kind==GUI_KEY_DOWN && key==17) ||
       (kind==GUI_MOUSE_DOWN && button==1 && q_hot(70,486,468,48)) {qw_show_invite();}
    if !qw_live() {qw_release_touches();}
    return qw_live();
}
fn qw_audio(n) {return qs_samples(n);}
fn qw_muted() {return qs_muted;}
fn qw_fullscreen(active) {return qv_put(QV_FULL,active);}
fn qw_advance(now) {
    let previous=qn_phase;
    if !qw_now {qw_now=now;q_fps_since=now;}
    qw_carry=qw_carry+render__limit(now-qw_now,0,160000);qw_now=now;
    let dt=qw_carry/1000;qw_carry=qw_carry%1000;
    q_advance(now,dt);qw_room_tick(previous);
    return 1;
}
// Keep receiving control messages between slow or suspended animation
// frames. Both paths use the same clock, so a timer never repeats a tick.
fn qw_poll(now) {
    if !qw_online() || now-qw_now<100000 {return 0;}
    return qw_advance(now);
}
fn qw_frame(now) {
    if q_exit {return 0;}
    qw_advance(now);q_count_frame(now);
    if q_mode==1 {qw_budget(q_live_scene);}else {qw_slow=0;}
    if !qw_live() {qw_release_touches();}
    h_assert(q_view(q_live_scene),"could not pose the arena");
    return q_live_scene;
}
fn qw_overlay() {
    if qw_room_step() {return 0;}
    q_overlay();
    if qw_can_add() {
        let label="KUTSU PELAAJA";
        if qwr_pending>0 {label="NÄYTÄ KUTSU";}
        qnu_button(70,486,468,48,label,"N  >",0);
    }
    if qw_touch_mode && q_mode==1 {qw_controls(1,0,0);}
    return 1;
}
