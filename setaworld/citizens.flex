import "combat.flex";

// Keep the promenade footpath inland of the range. A walker fleeing a
// shot must obey the same boundary as one following their usual route.
fn in_firing_lane(x,z) {
    return x>range_x-5520 && abs1(z-range_z)<12300;
}
fn pedestrian_step(a,x,z,dist) {
    let scared=get(a,A_SCARED);
    let direction=get(a,A_YAW);
    let speed=get(a,A_WALK);
    if scared {
        speed=speed*3;
        let want=bearing(x-px,z-pz);
        direction=angle(direction+clamp(angle(want-direction),-6200,6200));
        put(a,A_SCARED,max2(0,scared-10));
    }
    let u=x+sin1(direction)*speed/100000;
    let v=z-cos1(direction)*speed/100000;
    // Let a pedestrian already close to the player step away. Blocking
    // both directions left them turning in place in front of the camera.
    let approaching=dist<1000 && sq(u-px)+sq(v-pz)<sq(x-px)+sq(z-pz);
    if approaching || in_firing_lane(u,v) ||
       abs1(v-get(a,A_HOME_Z))>28200 || abs1(u-get(a,A_HOME_X))>16400 ||
       obstructed(u,v,311,0) || vehicle_at(u,v,310,0) {
        put(a,A_YAW,angle(direction+180000));put(a,A_WAIT,350);
        put(a,A_SCARED,0);put(a,A_MOVING,0);
    }else {
        put(a,A_YAW,direction);put(a,AX,u);put(a,AZ,v);
        put(a,A_MOVING,speed);put(a,A_PHASE,angle(get(a,A_PHASE)+speed*26/10));
    }
    return 1;
}
fn guard_step(a,x,z,dist) {
    let police=get(a,A_KIND)==3;
    let alert=dist<28500 || get(a,A_SCARED) || (police && heat);
    let seen=dist<42500 && trace_world(x,1450,z,px-x,py,pz-z,40)==1000000;
    put(a,A_MOVING,0);
    if get(a,A_SCARED) {put(a,A_SCARED,max2(0,get(a,A_SCARED)-10));}
    if !alert {return 0;}
    let d=bearing(px-x,pz-z);let angle_now=get(a,A_YAW);
    put(a,A_YAW,angle(angle_now+clamp(angle(d-angle_now),-3100,3100)));
    if get(a,A_STAGGER) {return 0;}
    if !seen || dist>11800 || dist<5700 {
        let moving=d;
        if dist<5700 {moving=angle(d+180000);}
        if !seen && get(a,A_TIMER)>0 {moving=angle(d+(1-2*(get(a,A_ID)%2))*85000);}
        let speed=2310+610*police;
        let u=x+sin1(moving)*speed/100000;let v=z-cos1(moving)*speed/100000;
        if !obstructed(u,v,322,0) && !vehicle_at(u,v,330,0) {
            put(a,AX,u);put(a,AZ,v);put(a,A_MOVING,speed);
            put(a,A_PHASE,angle(get(a,A_PHASE)+speed*2));
        }else {put(a,A_TIMER,870);}
    }
    if seen && !get(a,A_WAIT) && abs1(angle(d-angle_now))<5500 && !down_ms {
        // Test cars for cover only on the shot, independently of the camera.
        shot_range=dist;shot_vehicle=0;let i=0;
        while i<fleet_size {
            if car(i)!=car_id {ray_car(car(i),x,1400,z,sin1(d),0,-cos1(d));}
            i=i+1;
        }
        if !shot_vehicle {
            put(a,A_FIRE,94);sfx(5);
            let n=mix_seed(world_ms/10,get(a,A_ID));
            let hit=93-dist/900;
            if walk_speed>5800 || (car_id && abs1(get(car_id,SPEED))>9000) {hit=hit/2;}
            if n%100<hit {hurt(9+n%7,angle(d+180000));}
        }
        put(a,A_WAIT,1150+mix_seed(world_ms,dist)%900);
    }
    return 1;
}
fn spawn_officer(i,x,z) {
    let a=actor(officers+i);
    if obstructed(x,z,375,0) || vehicle_at(x,z,370,0) {return 0;}
    put(a,AX,x);put(a,AZ,z);put(a,A_HP,100);put(a,A_DOWN,0);
    put(a,A_WAIT,1080+i*325);put(a,A_YAW,bearing(px-x,pz-z));return 1;
}
fn clear_patrol() {
    let i=officers;
    while i<population {put(actor(i),A_HP,0);put(actor(i),A_DOWN,5000);i=i+1;}
    if get(patrol,DRIVER)==3 {
        put(patrol,DRIVER,0);put(patrol,SPEED,0);put(patrol,BRAKING,0);
    }
    heat=0;chase_ms=0;pursuit_ms=0;return 0;
}
fn intercept() {
    if car_id==patrol {return 0;}
    let i=0;
    while i<8 {
        let a=angle(yaw+180000+i*45000);
        let x=px+sin1(a)*52;let z=pz-cos1(a)*52;
        if px> -310000 {
            if abs1(sin1(a))>742 {z=clamp((pz+336000)/BLOCK*BLOCK-288000,-288000,288000)+3500;}
            else {x=clamp((px+336000)/BLOCK*BLOCK-288000,-288000,288000)+3500;}
        }
        let heading=bearing(px-x,pz-z);
        if car_fits(patrol,x,z,heading) {
            put(patrol,VX,x);put(patrol,VZ,z);put(patrol,VANGLE,heading);
            put(patrol,DRIVER,3);put(patrol,SPEED,11100);put(patrol,TICK,0);
            pursuit_ms=0;return 1;
        }
        i=i+1;
    }
    return 0;
}
fn wanted_step() {
    if !heat {return 0;}
    chase_ms=max2(0,chase_ms-10);police_delay=max2(0,police_delay-10);
    if !chase_ms {clear_patrol();inform("Patrol evaded",1750);return 1;}
    if police_delay {return 0;}
    if get(patrol,DRIVER)!=3 && patrol!=car_id {
        if !intercept() {police_delay=750;}
        return 0;
    }
    let x=get(patrol,VX);let z=get(patrol,VZ);
    let gap=length2(px-x,pz-z);
    if gap>125000 {chase_ms=max2(0,chase_ms-32);return 0;}
    if gap<14500 || patrol==car_id {
        if patrol!=car_id {put(patrol,SPEED,0);put(patrol,BRAKING,1);}
        let i=0;
        while i<heat {
            let a=actor(officers+i);
            if get(a,A_HP)<=0 && get(a,A_DOWN)>3200 {
                let angle0=(i+1)*90000+get(patrol,VANGLE);
                let r=4;if patrol==car_id {r=16;}
                spawn_officer(i,x+sin1(angle0)*r,z-cos1(angle0)*r);
            }
            i=i+1;
        }
    }else {
        let desired=bearing(px-x,pz-z);
        let heading=get(patrol,VANGLE);
        let speed=toward(get(patrol,SPEED),15700+heat*2400,98);
        put(patrol,BRAKING,0);
        let steer=clamp(angle(desired-heading),-1160,1160);
        if !car_step(patrol,speed,angle(heading+steer),0) {
            pursuit_ms=pursuit_ms+10;
            if pursuit_ms>2300 && gap>33500 {intercept();}
        }else {pursuit_ms=0;}
    }
    return 1;
}
fn people_step() {
    let i=0;
    while i<population {
        let a=actor(i);let x=get(a,AX);let z=get(a,AZ);let kind=get(a,A_KIND);
        let dist=length2(x-px,z-pz);
        if get(a,A_HP)<=0 {
            let down=get(a,A_DOWN)+10;put(a,A_DOWN,down);
            if down>39000 && dist>90000 && kind!=3 && !(mission==3 && get(a,A_ZONE)==1) {
                put(a,AX,get(a,A_HOME_X));put(a,AZ,get(a,A_HOME_Z));
                put(a,A_HP,100);put(a,A_DOWN,0);put(a,A_SCARED,0);
            }
        }else if dist<92000 {
            put(a,A_WAIT,max2(0,get(a,A_WAIT)-10));put(a,A_TIMER,max2(0,get(a,A_TIMER)-10));
            put(a,A_FIRE,max2(0,get(a,A_FIRE)-10));put(a,A_STAGGER,max2(0,get(a,A_STAGGER)-10));
            if car_id && abs1(get(car_id,SPEED))>5700 && vehicle_contains(car_id,x,z,230) {
                knocked(a,100);put(car_id,SPEED,get(car_id,SPEED)*76/100);sfx(4);
            }else if kind==1 {
                if !get(a,A_WAIT) {pedestrian_step(a,x,z,dist);}
            }else {guard_step(a,x,z,dist);}
        }
        i=i+1;
    }
    return 1;
}
fn people_pose() {
    let i=0;
    while i<population {
        let a=actor(i);let x=get(a,AX);let z=get(a,AZ);
        let d2=sq(x-px)+sq(z-pz);let down=get(a,A_DOWN);
        let far=get(a,A_DISTANT);
        visible(far,0);
        if d2>sq(85000) || down>=2850 || (economy && d2>sq(46500)) {
            visible(get(a,A_ROOT),0);
        }else if !down && (d2>sq(34000) || (economy==2 && d2>sq(6800))) {
            visible(get(a,A_ROOT),0);visible(far,1);
            pos(far,x,street_y(x,z),z);rot(far,0,-get(a,A_YAW),0);
        }else {
            let aim=0;
            if get(a,A_KIND)>1 && d2<sq(36600) && !down {aim=1000;}
            pose_figure(a,x,street_y(x,z),z,get(a,A_YAW),get(a,A_PHASE),get(a,A_MOVING),
                aim,-get(a,A_STAGGER)*115,get(a,A_FIRE)*11,min2(1000,down*3));
        }
        i=i+1;
    }
    return 1;
}
