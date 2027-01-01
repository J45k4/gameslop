// Exercise the real Wasm simulation at the same fixed tick rate as the page.
// The tests also submit a WebGL draw packet from the retained city.
import "jobs.flex";
import "../game.flex";

global failures=0;
global assertions=0;
fn say(s) {
    let n=0;while load8(s+n) {n=n+1;}
    syscall(1,1,s,n,0,0,0);return 1;
}
fn check(ok,message) {
    assertions=assertions+1;
    if !ok {say("FAIL ");say(message);say("\n");failures=failures+1;}
    return ok;
}
fn press(k) {key(k,1);key(k,0);return 1;}
fn advance(ms) {
    let i=0;
    while i<ms {tick();i=i+10;}
    return 1;
}
fn teleport(v,x,z,a) {
    put(v,VX,x);put(v,VZ,z);put(v,VANGLE,a);
    put(v,SPEED,0);put(v,STEER,0);put(v,DRIFT,0);
    if car_id==v {px=x;pz=z;yaw=a;py=street_y(px,pz);}
    return 1;
}
fn walk_to(x,z,a) {
    px=x;pz=z;yaw=a;facing=a;pitch=0;py=street_y(x,z);
    camera_range=0;walk_speed=0;return 0;
}
fn test_world() {
    check(world && !scene_error && engine_count(world)>7200 && engine_count(world)<24000,"retained scene budget");
    check(solid_count>360 && population>=30 && fleet_size>36,"populated port");
    check(engine_browser_attach(world,ENGINE_WEBGL2,1) && engine_browser_plan(world),"WebGL presentation");
    check(engine_stat(world,ENGINE_BATCHES)>0 && engine_stat(world,ENGINE_TRIANGLES)>10000,"city in view");
    check(on_land(-363000,96000,980) && on_land(-386000,-96000,980) && !on_land(-355000,0,980),"two bridges with water between");
    check(!on_land(310000,90000,0) && !on_land(-636000,0,500),"seawalls");
    check(obstructed(-542000,15000,500,0),"customs depot volume");
    check(trace_world(-565000,1800,15000,53000,0,0,0)<200000,"wall blocks line of fire");
    check(trace_world(-565000,38000,15000,53000,0,0,0)==1000000,"clear sight line above roof");
    let i=0;let count=0;
    while i<fleet_size {
        let v=car(i);
        if get(v,DRIVER)==1 {count=count+1;}
        check(!obstructed(get(v,VX),get(v,VZ),921,0),join("car spawn ",num(i)));
        i=i+1;
    }
    check(count>21,"street traffic");return 1;
}
fn test_controls() {
    check(!active() && intro,"initial cinematic");
    press(77);check(paused && menu_mode==2 && !intro,"map shortcut");
    menu_click(573,372,0);
    check(waypoint && navigation(),"place map waypoint");menu_click(573,372,2);
    check(!waypoint,"clear map waypoint");
    press(70);press(40);check(paused && job_select==2,"job selection");
    press(13);check(active() && mission==2,"job started");
    press(70);press(88);check(!mission && active(),"end job");
    let x=px;let z=pz;let a=yaw;
    key(87,1);frame(2000000);frame(2045000);
    check(world_ms==40 && remainder==5000 && pz<z && px<x,"fixed step remainder");
    look(50,-34);check(yaw>a && pitch>default_pitch,"mouse look");
    key(32,1);advance(100);check(py>280 && jump_speed>0,"jump");
    focus_lost();let t=world_ms;
    frame(8000000);frame(8120000);
    check(!held(87) && !active() && paused && world_ms==t,"blur and pause freeze");
    press(13);advance(800);check(!jump_speed && py==street_y(px,pz),"land");
    press(67);check(view_mode,"first-person view");press(67);
    recover();return 1;
}
fn test_driving() {
    let v=car(0);check(near_car()==v,"opening car accessible");
    press(69);check(car_id==v && get(v,DRIVER)==2,"enter");
    let other=car(15);let x=get(other,VX);let z=get(other,VZ);
    key(87,1);advance(1200);
    check(pz<142000 && speed_kmh(v)>30,"move north");
    check(get(other,VX)!=x || get(other,VZ)!=z,"traffic moves");
    press(69);check(car_id==v,"no exit at speed");
    key(65,1);advance(300);
    check(get(v,VANGLE)< -12000 && px<294000,"turn left");
    key(32,1);advance(130);check(get(v,DRIFT)>0 && get(v,BRAKING),"handbrake slip");
    release();key(32,1);advance(1370);release();
    check(!get(v,SPEED),"stop");
    key(83,1);advance(420);release();check(get(v,SPEED)< -2000,"reverse");
    key(32,1);advance(1020);release();press(69);
    check(!car_id && !get(v,DRIVER) && walkable(px,pz),"safe exit");
    teleport(v,294250,145500,0);walk_to(292600,145500,-90000);pitch=13000;
    camera_pose();
    check(camera_range<232000 && !vehicle_contains(v,cam_x,cam_z,150),
        "exiting beside a car keeps the camera outside the cabin");
    teleport(v,307720,177000,0);walk_to(306100,177000,0);
    press(69);press(69);
    check(!car_id && px<get(v,VX) && walkable(px,pz),"exit on safe side near water");
    press(69);teleport(v,302000,171000,90000);
    key(87,1);advance(2610);release();
    check(px<307000 && get(v,DENT)>0 && !obstructed(px,pz,920,0),"impact seawall without tunnelling");
    teleport(v,-323000,96000,-90000);key(87,1);advance(5720);release();
    check(px< -425000 && on_land(px,pz,922),"drive over the south bridge");
    teleport(v,294250,145500,0);press(69);recover();
    return 1;
}
fn test_shooting() {
    shot_range=118000;shot_vehicle=0;
    check(ray_car(car(0),294250,980,167720,0,0,-1000) && shot_range==20000,
        "stationary car intercepts a level shot from 20 metres");
    shot_range=118000;
    check(!ray_car(car(0),294250,1830,167720,0,0,-1000),"shot clears the roof");
    let old=shots;let rounds0=rounds();
    click(0,1,640,360);click(0,0,640,360);advance(20);
    check(shots==old+1 && rounds()==rounds0-1 && kick>0 && shot_flash,"one quick click fires");
    press(82);check(reload_ms>0,"reload starts");
    advance(1170);check(rounds()==12 && reserve()==71,"reload spends reserve");
    press(50);advance(250);key(74,1);advance(370);key(74,0);
    check(weapon && rounds()<=26 && rounds()>=25,"automatic fire and cooldown");
    press(49);check(!weapon && rounds()==12,"independent ammo");
    clear_patrol();recover();advance(1000);
    start_job(4);walk_to(range_x,range_z,90000);advance(20);view_mode=1;
    check(stage==1 && rounds()==12,"open practice range");
    let i=0;
    while i<6 {
        let dx=board_x(i)-px;let dz=board_z(i)-pz;
        yaw=bearing(dx,dz);pitch=fixed3_atan2_mdeg(board_y(i)-1630,length2(dx,dz));
        click(0,1,640,360);click(0,0,640,360);advance(320);
        check(target_mask&(1<<i),join("hit board ",num(i)));i=i+1;
    }
    check(!mission && !heat && last_job==4 && finish_ms && cash>=350,"range payout without pursuit");
    view_mode=0;recover();
    return 1;
}
fn test_career() {
    let old=cash;let total=completed;let lap=lap_best;
    check(!restore(-10,1,1288,0) && !restore(0,16,0,0) && !restore(0,1,119000,1) && cash==old,
        "invalid save cannot corrupt live progress");
    check(restore(925,7,71020,1) && cash==925 && completed==7 && lap_best==71020 && muted,
        "restore earnings, jobs, record and mute setting");
    let v=car(0);let colour=get(v,COLOUR);
    car_id=v;put(v,DRIVER,2);teleport(v,294250,145500,0);
    press(71);check(cash==925 && get(v,COLOUR)==colour,"no respray on road");
    teleport(v,144000,144000,0);raise_heat(2);
    press(71);check(!heat && cash==825 && get(v,COLOUR)!=colour,"station respray and patrol escape");
    cash=25;press(71);check(cash==25,"respray needs funds");
    teleport(v,296350,147350,0);cooldown=220;hurt_ms=320;
    recover();
    check(walkable(px,pz) && !vehicle_at(px,pz,365,0) && !hurt_ms && !cooldown,
        "recover clear of a car parked on the starting spot");
    restore(old,total,lap,0);return 1;
}
fn touch_tap(x,y) {touch(9,0,x,y);touch(9,2,x,y);return 1;}
fn test_touch() {
    let v=car(0);teleport(v,294250,145500,0);recover();
    touch_tap(1194,308);check(touch_mode && car_id==v,"touch enter vehicle");
    touch(0,0,1189,616);touch(7,0,168,529);advance(470);
    touch(7,1,112,529);advance(300);
    check(get(v,SPEED)>5200 && get(v,VANGLE)< -5000,"two contacts accelerate and steer");
    touch(7,2,112,529);check(held(87) && !held(65),"lifting steering thumb preserves throttle");
    touch(0,2,1189,616);touch(2,0,1033,608);advance(1150);touch(2,2,1033,608);
    touch_tap(1194,308);check(!car_id && !get(v,SPEED),"touch brake and exit");
    let a=yaw;touch(3,0,643,345);touch(3,1,712,350);touch(3,2,712,350);
    check(yaw!=a,"drag to look");touch_tap(1193,455);
    check(zoom,"tap to aim");let old=rounds();
    touch_tap(1189,616);advance(40);check(rounds()==old-1,"quick touch fires on next tick");
    touch(0,0,168,420);touch(1,0,1189,616);touch_tap(1006,51);
    check(paused && !touches && !held(87) && !held(74) && !zoom,"pause clears all contacts");
    touch_tap(128,235);touch_tap(124,224);check(menu_mode==2,"tap mini-map");
    touch_tap(573,372);check(waypoint,"tap to set waypoint");touch_tap(573,372);
    check(!waypoint,"tap again to clear waypoint");
    touch_tap(953,588);touch_tap(142,461);check(active() && mission==4,"tap to start job");
    recover();use_touch(0);return 1;
}
fn test_sound() {
    audio_enabled=1;sfx(1);let block=samples(1740);
    let largest=0;let j=0;
    while j<1740 {
        let val=load8(block+j*2)+load8(block+j*2+1)*256;
        if val>32767 {val=val-65536;}
        largest=max2(largest,abs1(val));j=j+1;
    }
    check(block && largest>2000 && largest<32767,"bounded PCM effects");
    press(86);check(!samples(1100),"mute");press(86);audio_enabled=0;
    return 1;
}
fn test_promenade() {
    recover();start_job(4);
    walk_to(range_x-6200,range_z,0);advance(20);
    check(!stage,"walk clear of the pedestrian path before the range opens");
    walk_to(range_x-2400,range_z+7700,0);advance(20);
    check(stage && yaw>52000 && yaw<72000 && pitch>0,
        "approach from Palm Strand and face the middle of the boards");
    let i=0;let clear=1;
    while i<sentries {
        let a=actor(i);
        if in_firing_lane(get(a,A_HOME_X),get(a,A_HOME_Z)) {clear=0;}
        i=i+1;
    }
    check(clear,"no civilian starts in front of the range");
    let a=actor(10);let x=range_x-5525;
    put(a,AX,x);put(a,AZ,range_z);put(a,A_YAW,90000);put(a,A_SCARED,0);
    pedestrian_step(a,x,range_z,8100);
    check(get(a,AX)==x && get(a,A_YAW)== -90000,"keep walkers behind the firing line");
    walk_to(x+430,range_z,0);
    pedestrian_step(a,x,range_z,430);
    check(get(a,AX)<x && get(a,A_MOVING),"nearby pedestrian can walk away");
    return 1;
}
fn main() {
    if !scene_init() || !game_open() {say("scene creation failed\n");return 1;}
    test_world();test_controls();test_driving();test_shooting();race_and_delivery();test_hostiles();test_sound();
    test_career();test_touch();test_promenade();
    say(join("Checks ",num(assertions)));say("\n");
    if failures {return failures;}
    say("Setaworld gameplay passed\n");return 0;
}
