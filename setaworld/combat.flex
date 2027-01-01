// Hitscan, impacts, bystanders and the port patrol.
import "people.flex";

global hp=100;
global cash=0;
global shots=0;
global hits=0;
global takedowns=0;
global trigger=0;
global tap_fire=0;
global ammo=0;
global cooldown=0;
global kill_mark=0;
global hit_ms=0;
global hurt_ms=0;
global safe_ms=0;
global heat=0;
global chase_ms=0;
global pursuit_ms=0;
global damage_dir=0;
global down_ms=0;
global officers=0;
global sentries=0;
global flare=0;
global splinters=0;
global trace_beam=0;
global fx_ms=0;
global fx_x=0;
global fx_y=0;
global fx_z=0;
global shot_target=0;
global shot_vehicle=0;
global shot_range=0;
global mission=0;
global mission_ms=0;
global stage=0;
global lap_best=0;
global completed=0;
global guard_count=0;
global police_delay=0;

fn add_person(x,z,a,kind,zone) {
    if population>=40 {scene_error=8;return 0;}
    let man=actor(population);
    put(man,A_ID,population);population=population+1;
    put(man,AX,x);put(man,AZ,z);put(man,A_YAW,a);put(man,A_KIND,kind);
    put(man,A_HOME_X,x);put(man,A_HOME_Z,z);put(man,A_ZONE,zone);
    put(man,A_HP,100);put(man,A_WAIT,780+population*51%621);
    put(man,A_PHASE,population*33800%360000);put(man,A_WALK,1100+population*81%420);
    figure(man,kind,population);
    if kind==1 {engine_scale(world,get(man,A_ROOT),923+mix_seed(population,5)%130);}
    return man;
}
fn crowd_init() {
    let i=0;
    while i<6 {
        let heading=0;if i%2 {heading=180000;}
        let promenade=300700+i%3*1220;
        if i>=3 {promenade=297760+i%3*236;}
        add_person(promenade,39500+i*17600,heading,1,0);
        add_person(277520,31200+i*29800,heading,1,0);
        i=i+1;
    }
    i=0;
    while i<12 {
        let x=(i%5-2)*BLOCK+12400;let z=(i/5-1)*BLOCK+21800+i*800;
        add_person(x,z,(i%2)*180000,1,0);i=i+1;
    }
    sentries=population;
    // Patrols outside the customs sheds, then the inland motor yard.
    add_person(-466000,87900,111000,2,1);add_person(-485000,74100,77000,2,1);
    add_person(-493500,60700,90000,2,1);add_person(-463100,52500,143000,2,1);
    add_person(-522000,46200,80000,2,1);
    add_person(-233000, -37000,90000,2,2);
    add_person(-251000, -34000,137000,2,2);
    add_person(-222000, -60500,61000,2,2);
    officers=population;
    i=0;
    while i<3 {let guard=add_person(0,0,0,3,3);put(guard,A_HP,0);put(guard,A_DOWN,4000);i=i+1;}
    return !scene_error;
}
fn setup_weapons() {
    ammo=engine_buffer(4*8);
    put(ammo,0,12);put(ammo,1,72);put(ammo,2,30);put(ammo,3,120);
    flare=group(0,0,0,0);splinters=engine_buffer(8*8);
    let i=0;
    while i<8 {
        let n=box(flare,light_mat(0xffc36a,1920),0,0,0,16,19,116);
        put(splinters,i,n);i=i+1;
    }
    trace_beam=box(0,light_mat(0xffcd6c,2220),0,0,0,16,16,2860);
    visible(flare,0);visible(trace_beam,0);return 1;
}
fn weapon_name() {if weapon {return "Vector SMG";}return "Sidearm";}
fn magazine() {if weapon {return 30;}return 12;}
fn rounds() {return get(ammo,2*weapon);}
fn reserve() {return get(ammo,2*weapon+1);}
fn swap_weapon(id) {
    if down_ms {return 0;}
    weapon=id;reload_ms=0;draw_ms=2700;cooldown=max2(cooldown,180);
    return 1;
}
fn reload() {
    if reload_ms || rounds()==magazine() || down_ms {return 0;}
    if !reserve() {inform("Out of ammo   /   Visit a fuel station",2000);return 0;}
    reload_ms=1040+weapon*355;draw_ms=3400;sfx(2);return 1;
}
fn supply() {
    hp=100;put(ammo,0,12);put(ammo,1,72);put(ammo,2,30);put(ammo,3,120);
    if car_id {put(car_id,DENT,0);}
    reload_ms=0;return 1;
}
fn raise_heat(n) {
    if !heat {police_delay=1350;}
    heat=min2(3,heat+n);chase_ms=15000+heat*6500;
    return heat;
}
fn hurt(amount,dir) {
    if down_ms || safe_ms {return 0;}
    if car_id {amount=(amount+1)/2;}
    hp=max2(0,hp-amount);hurt_ms=415;damage_dir=dir;safe_ms=380;
    camera_bump=88;sfx(6);
    if !hp {
        down_ms=2800;trigger=0;tap_fire=0;
        if car_id {put(car_id,SPEED,0);}
    }
    return 1;
}
fn knocked(man,amount) {
    let kind=get(man,A_KIND);
    let health=max2(0,get(man,A_HP)-amount);
    put(man,A_HP,health);put(man,A_STAGGER,155);put(man,A_SCARED,6500);
    if kind==1 || kind==3 {raise_heat(1);}
    if !health {
        put(man,A_DOWN,0);kill_mark=1;
        if kind==2 {
            cash=cash+75;takedowns=takedowns+1;
            if get(man,A_ZONE)==1 {guard_count=guard_count+1;}
        }
        if kind==1 {cash=max2(0,cash-100);}
    }
    return health;
}
fn ray_person(man,x,y,z,dx,dy,dz) {
    let u=get(man,AX)-x;let w=get(man,AZ)-z;
    let dist=(u*dx+w*dz)*1000/max2(1,dx*dx+dz*dz);
    if dist<0 || dist>=shot_range {return 0;}
    let elevation=y+dist*dy/1000-street_y(get(man,AX),get(man,AZ));
    if elevation<24 || elevation>1880 {return 0;}
    let radius=321+min2(144,dist/177);
    if elevation>1570 {radius=radius*3/4;}
    if sq(u-dist*dx/1000)+sq(w-dist*dz/1000)>sq(radius) {return 0;}
    shot_target=man;shot_range=dist;return 1;
}
// Intersect car hulls in their own local frames. A vehicle parked across
// the line of fire protects everyone behind it.
fn ray_car(v,x,y,z,dx,dy,dz) {
    let u=x-get(v,VX);let w=z-get(v,VZ);
    if abs1(u)>shot_range+2400 || abs1(w)>shot_range+2400 {return 0;}
    let start=vehicle_limit(v,x,y,z,dx,dy,dz,0);
    if start<0 || start/1000>=shot_range {return 0;}
    shot_vehicle=v;shot_range=start/1000;shot_target=0;return 1;
}
fn aim_ray(x,y,z,dx,dy,dz,range) {
    shot_range=range*trace_world(x,y,z,dx*range/1000,dy*range/1000,dz*range/1000,0)/1000000;
    shot_vehicle=0;shot_target=0;
    let i=0;
    while i<population {
        let man=actor(i);
        if get(man,A_HP)>0 {ray_person(man,x,y,z,dx,dy,dz);}i=i+1;
    }
    i=0;
    while i<fleet_size {
        if car(i)!=car_id {ray_car(car(i),x,y,z,dx,dy,dz);}
        i=i+1;
    }
    return shot_range;
}
fn fire_round() {
    if cooldown || reload_ms || down_ms {return 0;}
    if !rounds() {reload();cooldown=191;return 0;}
    shots=shots+1;put(ammo,weapon*2,rounds()-1);
    cooldown=242-weapon*148;draw_ms=3240;
    camera_pose();
    let dx=forward_x;let dy=forward_y;let dz=forward_z;
    if weapon && !zoom {
        dx=dx+mix_seed(shots,6)%19-9;dy=dy+mix_seed(shots,9)%19-9;
    }
    let distance=aim_ray(cam_x,cam_y,cam_z,dx,dy,dz,118000);
    let bullseye=range_hit(cam_x,cam_y,cam_z,dx,dy,dz);
    if bullseye {distance=shot_range;}
    fx_x=cam_x+dx*distance/1000;fx_y=cam_y+dy*distance/1000;fx_z=cam_z+dz*distance/1000;
    let start_x=px+cos1(yaw)*231/1000;let start_z=pz+sin1(yaw)*231/1000;
    let start_y=py+1420;
    if car_id {start_y=py+1630;}
    let ux=fx_x-start_x;let uy=fx_y-start_y;let uz=fx_z-start_z;
    let t=trace_world(start_x,start_y,start_z,ux,uy,uz,0);
    // Retest from the character. The offset chase camera can see around
    // corners or over a car even when the muzzle is still behind cover.
    let span=fixed3_root(ux*ux+uy*uy+uz*uz);
    if span>320 {
        let prior=shot_vehicle;
        shot_range=span*t/1000000;let j=0;
        while j<fleet_size {
            let v=car(j);
            if v!=car_id && v!=prior {
                ray_car(v,start_x,start_y,start_z,ux*1000/span,uy*1000/span,uz*1000/span);
            }
            j=j+1;
        }
        if shot_vehicle!=prior {
            t=shot_range*1000000/span;bullseye=0;
        }else if t<999970 {shot_target=0;shot_vehicle=0;bullseye=0;}
    }else if t<999970 {shot_target=0;shot_vehicle=0;bullseye=0;}
    if t<999970 {
        fx_x=start_x+(fx_x-start_x)*t/1000000;fx_y=start_y+(fx_y-start_y)*t/1000000;
        fx_z=start_z+(fx_z-start_z)*t/1000000;
    }
    if bullseye {target_mask=target_mask|bullseye;hit_ms=194;kill_mark=0;hits=hits+1;sfx(8);}
    if shot_target {
        hits=hits+1;hit_ms=192;kill_mark=0;
        let amount=52-weapon*23;
        if fx_y>street_y(fx_x,fx_z)+1520 {amount=106;}
        knocked(shot_target,amount);
    }else if shot_vehicle {
        put(shot_vehicle,DENT,min2(100,get(shot_vehicle,DENT)+15));
        if get(shot_vehicle,DRIVER) {raise_heat(1);}
    }
    let i=0;
    while i<sentries {
        let man=actor(i);
        if sq(px-get(man,AX))+sq(pz-get(man,AZ))<sq(31000) {put(man,A_SCARED,6400);}
        i=i+1;
    }
    if !shot_target && !shot_vehicle && px> -310000 && !heat && !(mission==4 && stage) {raise_heat(1);}
    pitch=clamp(pitch+785-weapon*390,-66000,64000);
    kick=1000;fx_ms=154;shot_flash=61;sfx(1);
    if !rounds() && reserve() {reload();}
    return 1;
}
fn combat_step() {
    cooldown=max2(0,cooldown-10);hit_ms=max2(0,hit_ms-10);
    hurt_ms=max2(0,hurt_ms-10);safe_ms=max2(0,safe_ms-10);draw_ms=max2(0,draw_ms-10);
    kick=max2(0,kick-91);shot_flash=max2(0,shot_flash-10);fx_ms=max2(0,fx_ms-10);
    if reload_ms {
        reload_ms=max2(0,reload_ms-10);
        if !reload_ms {
            let n=min2(magazine()-rounds(),reserve());
            put(ammo,weapon*2,rounds()+n);put(ammo,weapon*2+1,reserve()-n);
        }
    }
    if tap_fire || trigger || held(74) {fire_round();}
    tap_fire=0;
    return 1;
}
fn fx_pose() {
    visible(flare,fx_ms>0 && shot_range<118000);
    if fx_ms {
        pos(flare,fx_x,fx_y,fx_z);
        let i=0;let t=155-fx_ms;
        while i<8 {
            let a=i*137500+shots*997;
            let x=sin1(a)*t/225;let z=cos1(a)*t/225;
            let y=sin1(a*3)*t/230-t*t/50;
            let n=get(splinters,i);pos(n,x,y,z);rot(n,a/2,a,0);
            i=i+1;
        }
    }
    visible(trace_beam,shot_flash>0 && shot_range>7600);
    if shot_flash {
        let dist=min2(shot_range-1800,6800+(61-shot_flash)*720);
        pos(trace_beam,cam_x+forward_x*dist/1000,cam_y+forward_y*dist/1000,cam_z+forward_z*dist/1000);
        rot(trace_beam,pitch,-yaw,0);
        engine_emitter(world,0,px+forward_x,py+1410,pz+forward_z,0xff9831,3800,86,2200);
    }else {engine_emitter(world,0,0,0,0,0,0,0,0);}
    return 1;
}
