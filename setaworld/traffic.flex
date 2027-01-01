import "drive.flex";

global route_x=0;
global route_z=0;
global patrol=0;

fn route_corner(id,k) {
    // Each route is a rectangle of streets. Select the right lane on each
    // side so opposing traffic follows different arcs through intersections.
    let a= -288000;let b=288000;let c= -288000;let d=288000;
    if id==1 {a= -96000;b=192000;c= -192000;d=192000;}
    if id==2 {a= -192000;b=96000;c= -96000;d=96000;}
    if id==3 {a= -192000;b=288000;c= -96000;d=192000;}
    if id==4 {a= -96000;b=288000;c= -192000;d=288000;}
    if id==5 {a= -576000;b= -192000;c= -96000;d=96000;}
    if id==6 {a= -288000;b=192000;c= -192000;d=0;}
    let lane= -3550;
    if id%2 {lane=3550;k=(4-k)%4;}
    route_x=a-lane;route_z=d+lane;
    if k==1 || k==2 {route_z=c-lane;}
    if k>=2 {route_x=b+lane;}
    return 1;
}
fn start_traffic(route,k,frac,model,colour) {
    route_corner(route,k);let x=route_x;let z=route_z;
    let j=(k+1)%4;route_corner(route,j);
    let u=lerp(x,route_x,frac);let w=lerp(z,route_z,frac);
    if vehicle_at(u,w,4100,0) || obstructed(u,w,1170,0) {return 0;}
    let v=add_car(u,w,bearing(route_x-x,route_z-z),model,colour,1);
    put(v,CAR_ROUTE,route);put(v,LANE,j);
    let speed=8700+mix_seed(k,route)%5400;
    put(v,TRAFFIC_SPEED,speed);put(v,SPEED,speed);
    return v;
}
fn traffic_step(v) {
    let x=get(v,VX);let z=get(v,VZ);let a=get(v,VANGLE);
    let route=get(v,CAR_ROUTE);let k=get(v,LANE);
    route_corner(route,k);
    let range=length2(route_x-x,route_z-z);
    if range<8190 {
        k=(k+1)%4;put(v,LANE,k);route_corner(route,k);
    }
    let desired=bearing(route_x-x,route_z-z);let turn=angle(desired-a);
    let target=get(v,TRAFFIC_SPEED);let speed=get(v,SPEED);
    if range<24500 || abs1(turn)>9400 {target=6740;}
    // Slow down for a crossing player, another driver or a stationary car.
    let u=x+sin1(a)*5;let w=z-cos1(a)*5;
    if vehicle_at(u,w,1508,v) || (!car_id && sq(u-px)+sq(w-pz)<sq(2850)) {target=0;}
    if !target || get(v,STUCK)>260 {
        put(v,TICK,get(v,TICK)+10);
        if get(v,TICK)>2840 {
            turn=angle(turn+25700);target=3530;
            if get(v,TICK)>4230 {put(v,TICK,0);}
        }
    }else if get(v,TICK)<2840 {put(v,TICK,0);}
    put(v,BRAKING,speed>target+470);speed=toward(speed,target,69);
    let change=clamp(speed/4,145,1180);
    put(v,STEER,clamp(turn/23,-1000,1000));
    if speed {car_step(v,speed,angle(a+clamp(turn,-change,change)),0);}
    else {put(v,SPEED,0);}
    return 1;
}
fn city_cars() {
    if !garage_init() {return 0;}
    add_car(294250,145500,0,0,0,0);
    add_car(281250,116400,180000,1,1,0);
    add_car(281220,162800,180000,2,4,0);
    add_car(227000,102850,90000,0,8,0);
    add_car(198660,135000,0,1,2,0);
    add_car(117000,198800,90000,2,5,0);
    add_car(6700,44600,0,0,6,0);
    add_car(-89600,-32900,0,2,3,0);
    add_car(-102600,156000,180000,1,4,0);
    add_car(-243000,-198600,-90000,0,1,0);
    add_car(-177000,281100,-90000,0,7,0);
    add_car(-491000,102800,90000,2,4,0);
    add_car(9100,-281200,90000,1,3,0);
    add_car(281200,-101400,180000,0,0,0);
    let r=0;
    while r<7 {
        let k=0;
        while k<4 {
            let hash=mix_seed(r,k+33);
            start_traffic(r,k,210+hash%535,(hash/8)%3,(hash/32)%9);
            k=k+1;
        }
        r=r+1;
    }
    patrol=add_car(198700,27200,0,3,2,0);
    return !scene_error;
}
fn show_car(v) {
    let x=get(v,VX);let z=get(v,VZ);let a=get(v,VANGLE);
    let root=get(v,ROOT);let d2=sq(x-px)+sq(z-pz);
    if d2>sq(140000) || (economy && d2>sq(76000)) || (economy==2 && d2>sq(39500)) {visible(root,0);return 0;}
    visible(root,1);pos(root,x,street_y(x,z),z);rot(root,0,-a,0);
    let turn=get(v,STEER);let speed=get(v,SPEED);
    visible(get(v,DETAILS),d2<sq(52600) && (economy!=2 || d2<sq(13900)));
    let tilt=turn*speed/10600;
    let dip=get(v,BRAKING)*min2(1450,abs1(speed)/7);
    rot(get(v,CHASSIS),-dip,0,clamp(tilt,-3400,3400));
    let parts=get(v,AUX);
    let fine=economy!=2 && d2<sq(23000);
    visible(get(parts,7),get(v,DRIVER)!=0);
    visible(get(parts,0),fine);visible(get(parts,1),!fine);
    let j=0;
    while fine && j<4 {
        let steering=0;if j<2 {steering= -turn*21;}
        rot(get(v,TYRES+j),get(v,SPIN),steering,0);j=j+1;
    }
    let lights=car_running;if get(v,BRAKING) {lights=car_braking;}
    engine_set_material(world,get(v,TAIL),lights);
    if get(v,MODEL)==3 {
        let on=get(v,DRIVER)==3 || get(v,SIREN);let red=car_black;let blue=car_black;
        if on {if (world_ms/131)%2 {red=car_red;}else {blue=car_blue;}}
        engine_set_material(world,get(v,BEACON),red);engine_set_material(world,get(v,BEACON+1),blue);
    }
    return 1;
}
fn vehicles_pose() {
    let i=0;
    while i<fleet_size {show_car(car(i));i=i+1;}
    return 1;
}
fn tick_traffic() {
    let v=fleet;let end=car(fleet_size);
    while v<end {
        if get(v,DRIVER)==1 {traffic_step(v);}
        v=v+256;
    }
    return 1;
}
