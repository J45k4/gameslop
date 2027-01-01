// The driver uses the accelerator, both steering keys and the handbrake.
// Cross-traffic and the crowd keep their normal simulation throughout.
fn road_test(x,z) {
    let n=0;let distance=length2(x-px,z-pz);
    while distance>7100 && n<3600 {
        let v=car_id;
        let delta=angle(bearing(x-px,z-pz)-get(v,VANGLE));
        let target=24500;
        if distance<34200 {target=7700+(distance-7100)*52/100;}
        if abs1(delta)>15500 {target=7690;}
        let input=delta-get(v,STEER)*6;
        key(65,input< -990);key(68,input>990);
        key(87,get(v,SPEED)<target+210);
        key(32,get(v,SPEED)>target+660);
        tick();n=n+1;distance=length2(x-px,z-pz);
    }
    release();
    if distance>7100 {
        say("At ");say(num(px));say(",");say(num(pz));say(" aiming for ");
        say(num(x));say(",");say(num(z));say(" stage ");say(num(stage));say("\n");
        return 0;
    }
    return 1;
}
fn race_and_delivery() {
    recover();press(69);
    start_job(1);
    let ok=road_test(288000,96000) && road_test(288000,-96000) && road_test(96000,-96000)
        && road_test(96000,-192000) && road_test(-96000,-192000) && road_test(-96000,96000)
        && road_test(0,96000) && road_test(192000,96000) && road_test(288000,96000);
    check(ok && !mission && last_job==1 && lap_best>30000 && lap_best<110000,"full Coast Run using accelerator, steering and brake");
    say(join("Coast Run ",timer(lap_best)));say("\n");
    let best=lap_best;
    start_job(1);teleport(car_id,288000,96000,0);advance(10);mission_ms=109990;advance(20);
    check(!mission && lap_best==best && note_ms,"race timeout does not overwrite best");
    teleport(car_id,288000,131000,0);start_job(2);
    ok=road_test(288000,96000) && road_test(96000,96000) && road_test(96000,288000)
        && road_test(-288000,288000) && road_test(-288000,96000) && road_test(-358000,96000)
        && road_test(-576000,96000) && road_test(-576000,-96000) && road_test(-358000,-96000)
        && road_test(-192000,-96000) && road_test(-192000,-55000);
    check(ok && !mission && last_job==2 && finish_ms && job_reward==850,"complete delivery across both bridges");
    teleport(car_id,294250,145500,0);press(69);recover();
    return 1;
}
fn test_hostiles() {
    start_job(3);
    walk_to(-462000,88400,-95000);advance(20);
    check(stage==1,"arrive at customs");view_mode=1;
    let j=sentries;let start=cash;
    while j<officers {
        let a=actor(j);
        if get(a,A_ZONE)==1 {
            let x=get(a,AX);let z=get(a,AZ);
            walk_to(x+2760,z,-90000);pitch= -8400;
            check(!obstructed(px,pz,350,0),"approach guard in open space");
            let before=get(a,A_HP);
            press(74);advance(300);
            check(get(a,A_HP)<before,"guard takes a hit");
            press(74);advance(300);
            check(!get(a,A_HP),"guard down");
        }
        j=j+1;
    }
    check(guard_count==5 && stage==2 && !down_ms,"recover case after five guards");
    walk_to(-502000,43500,0);advance(20);
    check(!mission && last_job==3 && cash>=start+1200 && completed==15,"all four contracts paid");
    recover();advance(2600);raise_heat(2);advance(1490);
    check(heat==2 && get(patrol,DRIVER)==3 && chase_ms,"patrol response");
    pursuit_ms=0;chase_ms=80;advance(100);
    check(!heat && !chase_ms && get(patrol,DRIVER)==0,"patrol disengages");
    hurt(150,0);check(down_ms>0 && hp==0,"knockout");advance(3000);
    check(!down_ms && hp==100 && !car_id && !mission && !heat && !trigger,"clean respawn");
    return 1;
}
