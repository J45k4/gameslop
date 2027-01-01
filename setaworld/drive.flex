// Fixed 10 ms ticks. Steering, engine drag, tyre slip and angular response
// are independent of browser frame rate. A car sweeps three body circles.
import "coachwork.flex";

global keys=0;
global px=296350;
global pz=147350;
global py=0;
global yaw= -31100;
global pitch= -8500;
global facing= -31100;
global step_phase=0;
global walk_speed=0;
global jump_speed=0;
global car_id=0;
global view_mode=0;
global zoom=0;
global want_jump=0;
global world_ms=0;
global look_ms=0;
global impact=0;
global note=0;
global note_ms=0;
global contact=0;
global cam_x=0;
global cam_y=0;
global cam_z=0;
global forward_x=0;
global forward_y=0;
global forward_z=0;
global focal=0;
global camera_range=0;
global camera_bump=0;
global default_yaw= -31100;
global default_pitch= -8500;

fn held(k) {return load8(keys+k) || touch_held(k);}
fn inform(text,ms) {note=text;note_ms=ms;return 1;}
fn speed_kmh(v) {return abs1(get(v,SPEED))*36/10000;}
fn vehicle_contains(v,x,z,r) {
    let dx=x-get(v,VX);let dz=z-get(v,VZ);
    if abs1(dx)>2460+r || abs1(dz)>2460+r {return 0;}
    let sn=sin1(get(v,VANGLE));let cs=cos1(get(v,VANGLE));
    let side=abs1((dx*cs+dz*sn)/1000);
    let front=abs1((dx*sn-dz*cs)/1000);
    if side>=CAR_WIDTH+r || front>=CAR_LENGTH+r {return 0;}
    let a=max2(0,side-CAR_WIDTH+180);let b=max2(0,front-CAR_LENGTH+180);
    return a*a+b*b<sq(r+180);
}
fn vehicle_at(x,z,r,ignore) {
    let v=fleet;let end=car(fleet_size);
    while v<end {
        if v!=ignore && vehicle_contains(v,x,z,r) {return v;}
        v=v+256;
    }
    return 0;
}
fn walkable(x,z) {
    if obstructed(x,z,365,py) {return 0;}
    return !vehicle_at(x,z,365,0);
}
fn near_car() {
    let nearest=0;let d2=sq(4320);
    let v=fleet;let end=car(fleet_size);
    while v<end {
        let d=sq(get(v,VX)-px)+sq(get(v,VZ)-pz);
        if d<d2 && abs1(get(v,SPEED))<6500 &&
            trace_world(px,1150,pz,get(v,VX)-px,0,get(v,VZ)-pz,100)==1000000 {
            d2=d;nearest=v;
        }
        v=v+256;
    }
    return nearest;
}
fn park_exit(v) {
    let a=get(v,VANGLE);let s=sin1(a);let c=cos1(a);
    let i=0;
    while i<10 {
        let side=1650;
        if i%2==0 {side= -1650;}
        let front=0;
        if i>=2 {front=1280;}
        if i>=4 {front= -1430;}
        if i>=6 {front=3000;if i%2 {front= -3000;}side=0;}
        if i>=8 {side=2420;if i%2 {side= -2420;}front=0;}
        let x=get(v,VX)+(s*front+c*side)/1000;
        let z=get(v,VZ)+(-c*front+s*side)/1000;
        if walkable(x,z) && trace_world(px,1100,pz,x-px,0,z-pz,250)==1000000 {
            px=x;pz=z;py=street_y(px,pz);
            put(v,SPEED,0);put(v,DRIFT,0);put(v,STEER,0);put(v,BRAKING,0);
            put(v,DRIVER,0);car_id=0;facing=yaw;pitch= -9500;view_mode=0;
            note_ms=0;look_ms=0;camera_range=0;sfx(3);return 1;
        }
        i=i+1;
    }
    inform("Doors blocked   /   Move the car",1900);return 0;
}
fn use_car() {
    if car_id {
        if abs1(get(car_id,SPEED))>2800 {inform("Brake before getting out",1400);return 0;}
        return park_exit(car_id);
    }
    let v=near_car();
    if !v {inform("Move closer to a stopped car",1500);return 0;}
    if get(v,DRIVER)==1 || get(v,DRIVER)==3 {raise_heat(1);}
    car_id=v;put(v,DRIVER,2);put(v,STUCK,0);
    px=get(v,VX);pz=get(v,VZ);py=street_y(px,pz);
    yaw=get(v,VANGLE);pitch= -12800;view_mode=0;zoom=0;
    walk_speed=0;jump_speed=0;camera_range=0;look_ms=0;note_ms=0;
    sfx(3);return 1;
}
fn car_fits(v,x,z,a) {
    let s=sin1(a);let c=cos1(a);let i= -1;
    while i<=1 {
        let x1=x+s*1290*i/1000;let z1=z-c*1290*i/1000;
        if obstructed(x1,z1,922,0) {return 0;}
        let other=vehicle_at(x1,z1,897,v);
        if other {contact=other;return 0;}
        if v!=car_id && !car_id && sq(x1-px)+sq(z1-pz)<sq(1290) {return 0;}
        i=i+1;
    }
    return 1;
}
fn car_step(v,speed,a,side) {
    let s=sin1(a);let c=cos1(a);
    let x=get(v,VX);let z=get(v,VZ);
    let u=x+(s*speed+c*side)/100000;let w=z+(s*side-c*speed)/100000;
    contact=0;
    if !car_fits(v,u,w,a) {
        if a!=get(v,VANGLE) && car_fits(v,u,w,get(v,VANGLE)) {a=get(v,VANGLE);}
        else {
            if v==car_id && !get(v,CRASH) && abs1(speed)>3900 {
                impact=clamp(abs1(speed)/130,48,247);camera_bump=min2(172,abs1(speed)/100);
                put(v,DENT,min2(100,get(v,DENT)+abs1(speed)/2100));
                if contact && get(contact,DRIVER)==1 && abs1(speed)>12700 {raise_heat(1);}
                put(v,CRASH,430);sfx(4);
            }
            put(v,DRIFT,0);put(v,SPEED,0);
            if v==car_id && abs1(speed)>4100 {put(v,SPEED,-speed/5);}
            put(v,STUCK,get(v,STUCK)+10);
            return 0;
        }
    }
    put(v,STUCK,0);put(v,VX,u);put(v,VZ,w);
    put(v,VANGLE,angle(a));put(v,SPEED,speed);
    put(v,SPIN,angle(get(v,SPIN)-speed*162/100));return 1;
}
fn drive_step() {
    let v=car_id;let type=get(v,MODEL);
    let speed=get(v,SPEED);let forward=held(87) || held(38);
    let reverse=held(83) || held(40);let brake=held(32);
    let steer=(held(68) || held(39))-(held(65) || held(37));
    let turn=toward(get(v,STEER),steer*1000,65);
    put(v,STEER,turn);
    let top=44500;let accel=103;
    if type==1 {top=38900;accel=80;}
    if type==2 {top=34900;accel=77;}
    if type==3 {top=42900;accel=102;}
    top=top*(500-get(v,DENT))/500;
    let braking=(speed>600 && reverse) || (speed< -600 && forward);
    if brake {speed=toward(speed,0,168);}
    else if braking {speed=toward(speed,0,212);}
    else if forward && !reverse {speed=min2(top,speed+accel-speed*accel/(top+3000));}
    else if reverse && !forward {speed=max2(-11900,speed-68);}
    else {speed=toward(speed,0,19+abs1(speed)/940);}
    put(v,BRAKING,braking || brake || reverse);
    let rate=min2(abs1(speed)*108/1000,1020);
    if abs1(speed)>12500 {rate=rate*18500/(abs1(speed)+6000);}
    let slip=get(v,DRIFT);
    if brake && abs1(speed)>3500 {
        rate=rate*183/100;
        slip=toward(slip,-turn*speed/1420,360);
    }else {slip=toward(slip,0,275);}
    put(v,DRIFT,slip);
    if speed<0 {rate= -rate;}
    let a=angle(get(v,VANGLE)+turn*rate/1000);
    car_step(v,speed,a,slip);
    px=get(v,VX);pz=get(v,VZ);py=street_y(px,pz);
    if (!look_ms && !zoom) || view_mode {
        let diff=angle(get(v,VANGLE)-yaw);
        if view_mode {yaw=get(v,VANGLE);}
        else {yaw=angle(yaw+clamp(diff/9,-2400,2400));}
        pitch=toward(pitch,-12800+abs1(speed)/11,410);
    }
    if get(v,CRASH) {put(v,CRASH,get(v,CRASH)-10);}
    return 1;
}
fn walk_step() {
    yaw=angle(yaw+(held(39)-held(37))*1440);
    pitch=clamp(pitch+(held(38)-held(40))*950,-69000,69000);
    let up=held(87)-held(83);let right=held(68)-held(65);
    let running=held(16) && !zoom;
    let target=4240;if running {target=7880;}if zoom {target=2480;}
    if !up && !right {target=0;}
    walk_speed=toward(walk_speed,target,534);
    if walk_speed {
        let rate=walk_speed;
        if up && right {rate=rate*707/1000;}
        let s=sin1(yaw);let c=cos1(yaw);
        let dx=(s*up+c*right)*rate/100000;
        let dz=(s*right-c*up)*rate/100000;
        let moved=0;
        if dx && walkable(px+dx,pz) {px=px+dx;moved=abs1(dx);}
        if dz && walkable(px,pz+dz) {pz=pz+dz;moved=moved+abs1(dz);}
        if moved {step_phase=angle(step_phase+walk_speed*18/10);}else {walk_speed=0;}
    }
    let ground=street_y(px,pz);
    if want_jump && py<=ground && !jump_speed {jump_speed=5110;}
    if jump_speed || py>ground {
        py=py+jump_speed/100;jump_speed=jump_speed-145;
        if py<=ground {py=ground;jump_speed=0;}
    }else {py=ground;}
    facing=angle(facing+clamp(angle(yaw-facing),-3300,3300));
    return 1;
}
// Moving obstacles share a local-space box test between the camera and
// shots. t is a fraction in millionths. A negative result is a miss.
fn vehicle_limit(v,x,y,z,dx,dy,dz,r) {
    let u=x-get(v,VX);let w=z-get(v,VZ);
    let s=sin1(get(v,VANGLE));let c=cos1(get(v,VANGLE));
    let p=(u*c+w*s)/1000;let q=(u*s-w*c)/1000;
    let a=(dx*c+dz*s)/1000;let b=(dx*s-dz*c)/1000;
    let bottom=street_y(get(v,VX),get(v,VZ));
    let h=roof_height(get(v,MODEL))+bottom+r;
    let half=950+r;let nose=2220+r;
    let t=max2(0,max2(axis_near(p,a,-half,half),axis_near(q,b,-nose,nose)));
    t=max2(t,axis_near(y,dy,142+bottom-r,h));
    if t>axis_far(p,a,-half,half) || t>axis_far(q,b,-nose,nose) ||
       t>axis_far(y,dy,142+bottom-r,h) {return -1;}
    return t;
}
fn camera_pose() {
    let a=yaw;
    let s=sin1(a);let c=cos1(a);let h=cos1(pitch);
    forward_x=s*h/1000;forward_z= -c*h/1000;forward_y=sin1(pitch);
    let base=py+1480;let dist=3250;let side=677;
    focal=1690000;
    if car_id {
        base=py+1160;dist=6890+abs1(get(car_id,SPEED))/31;side=0;
        focal=1770000-abs1(get(car_id,SPEED))*7;
    }else if zoom {dist=1720;side=528;focal=2350000;}
    if view_mode {dist=0;side=0;base=py+1630;}
    let dx=(side*c-forward_x*dist)/1000;
    let dz=(side*s-forward_z*dist)/1000;
    let dy= -forward_y*dist/1000;
    if car_id && view_mode {
        dx=s*1190/1000;dz= -c*1190/1000;base=py+1570;
        if get(car_id,MODEL)==2 {base=base+360;}
        forward_y= -55;
    }
    let limit=trace_world(px,base,pz,dx,dy,dz,245);
    if !view_mode {
        let i=0;
        while i<fleet_size {
            let v=car(i);
            if v!=car_id && abs1(px-get(v,VX))<12000 && abs1(pz-get(v,VZ))<12000 {
                let t=vehicle_limit(v,px,base,pz,dx,dy,dz,251);
                if t>=0 {limit=min2(limit,t);}
            }
            i=i+1;
        }
    }
    if !camera_range || limit<camera_range {camera_range=limit;}
    else {camera_range=min2(limit,camera_range+55000);}
    // When reversing against a wall the camera can be forced inside
    // the cabin. Hide the player's own shell until the view clears.
    if car_id {visible(get(car_id,ROOT),view_mode || camera_range>365000);}
    cam_x=px+dx*camera_range/1000000;cam_z=pz+dz*camera_range/1000000;
    cam_y=max2(316,base+dy*camera_range/1000000+camera_bump*sin1(world_ms*2700%360000)/1000);
    return engine_camera(world,cam_x,cam_y,cam_z,cam_x+forward_x*25,cam_y+forward_y*25,
        cam_z+forward_z*25,focal,152,1670000);
}
