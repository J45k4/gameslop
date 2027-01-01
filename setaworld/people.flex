// Retained articulated figures. Body sections are elliptical rings with
// variable centres, so shoulders, the seat, calves and jaw have real volume.
import "gear.flex";

global skin_mesh=0;
global person_shapes=0;
global jacket=0;
global denim=0;
global ivory=0;
global leather=0;
global thread=0;
global deep=0;
global ochre=0;
global gunmetal=0;
global grips=0;
global muzzle=0;
global hero=0;
global arms_view=0;
global view_gun=0;
global shot_flash=0;
global draw_ms=0;
global reload_ms=0;
global kick=0;
global weapon=0;
global people=0;
global population=0;
global actor_shadow=0;
global cloth_tex=0;

// Actor record, 40 words. Joint IDs are local to the same scene.
global A_ROOT=0;
global A_HIP=1;
global A_BODY=2;
global A_HEAD=3;
global A_ARM=4;
global A_ELBOW=6;
global A_LEG=8;
global A_KNEE=10;
global A_FOOT=12;
global A_GUN=14;
global A_BARREL=15;
global A_FLASH=16;
global A_DETAIL=17;
global AX=18;
global AZ=19;
global A_YAW=20;
global A_KIND=21;
global A_HP=22;
global A_PHASE=24;
global A_WAIT=25;
global A_TIMER=26;
global A_HOME_X=27;
global A_HOME_Z=28;
global A_MOVING=29;
global A_STAGGER=30;
global A_DOWN=31;
global A_FIRE=32;
global A_ZONE=33;
global A_SCARED=34;
global A_ID=35;
global A_WALK=37;
global A_DISTANT=39;

fn actor(i) {return people+320*i;}
fn profile(y,rx,rz,z) {
    put(skin_mesh,0,y);put(skin_mesh,1,rx);put(skin_mesh,2,rz);put(skin_mesh,3,z);
    return 0;
}
fn band(y,rx,rz,z) {
    let a=get(skin_mesh,0);let w=get(skin_mesh,1);let d=get(skin_mesh,2);let c=get(skin_mesh,3);
    let i=0;
    while i<14 {
        let j=i*360000/14;let k=(i+1)*360000/14;
        let s=sin1(j);let t=cos1(j);let u=sin1(k);let v=cos1(k);
        let x1=s*rx/1000;let z1=z+t*rz/1000;
        let x2=u*rx/1000;let z2=z+v*rz/1000;
        let x3=u*w/1000;let z3=c+v*d/1000;
        let x4=s*w/1000;let z4=c+t*d/1000;
        let ny=(w-rx+d-rz)*470/max2(1,y-a);
        let l=fixed3_root(1000000+ny*ny);
        let nx1=s*1000/l;let nz1=t*1000/l;let nx2=u*1000/l;let nz2=v*1000/l;
        ny=ny*1000/l;
        let tx=i*2000/14;let tu=(i+1)*2000/14;
        vertex(x1,y,z1,nx1,ny,nz1,tx,y*2);
        vertex(x4,a,z4,nx1,ny,nz1,tx,a*2);
        vertex(x3,a,z3,nx2,ny,nz2,tu,a*2);
        vertex(x1,y,z1,nx1,ny,nz1,tx,y*2);
        vertex(x3,a,z3,nx2,ny,nz2,tu,a*2);
        vertex(x2,y,z2,nx2,ny,nz2,tu,y*2);i=i+1;
    }
    return profile(y,rx,rz,z);
}
fn tailored(slot) {return put(person_shapes,slot,end_mesh());}
fn body_models() {
    skin_mesh=engine_buffer(32);person_shapes=engine_buffer(18*8);
    start_mesh();profile(-33,0,0,8);band(-28,165,115,8);band(19,178,125,6);
    band(36,166,125,6);band(62,185,134,8);band(121,179,131,3);
    band(188,180,126,0);band(206,169,121,-4);band(246,180,134,-5);
    band(370,204,153,-11);band(442,208,140,-9);band(484,178,120,-16);
    band(527,93,85,-24);band(531,0,0,-23);tailored(0);
    start_mesh();profile(-449,0,0,-2);band(-428,79,80,-3);band(-395,81,91,-8);
    band(-320,85,96,0);band(-287,80,87,0);band(-175,98,107,0);
    band(-51,102,128,8);band(16,91,115,9);band(54,0,0,12);tailored(1);
    start_mesh();profile(-405,0,0,0);band(-398,72,80,0);band(-363,83,91,0);
    band(-342,71,81,2);band(-306,74,78,6);band(-170,79,87,21);band(-84,85,92,16);
    band(-47,75,84,7);band(-15,82,91,0);band(42,72,75,-5);band(78,0,0,-5);tailored(2);
    start_mesh();profile(-325,0,0,0);band(-311,56,60,0);band(-268,65,70,0);
    band(-233,63,69,0);band(-194,69,78,0);band(-150,68,80,0);
    band(-68,77,89,0);band(-4,74,83,0);band(51,57,72,0);band(83,0,0,0);tailored(3);
    start_mesh();profile(-263,0,0,0);band(-258,44,44,0);band(-203,46,49,0);
    band(-177,56,60,0);band(-120,65,66,0);band(-105,58,61,0);
    band(-59,67,68,0);band(0,60,63,0);band(46,42,44,3);band(63,0,0,2);tailored(4);
    start_mesh();profile(-136,0,0,-66);band(-128,48,57,-58);
    band(-103,72,79,-34);band(-48,88,96,-22);band(-33,93,107,-12);
    band(5,93,108,-9);band(47,97,111,-6);band(86,85,98,-2);
    band(105,60,78,-3);band(126,0,0,0);tailored(5);
    start_mesh();profile(-52,0,0,72);band(-41,70,74,45);band(-20,101,96,24);
    band(35,106,108,10);band(58,105,117,6);band(99,98,107,5);
    band(124,67,70,5);band(137,0,0,6);tailored(6);
    start_mesh();profile(24,0,0,-5);band(29,110,128,-4);
    band(65,111,125,-6);band(111,102,110,3);band(145,65,76,2);band(159,0,0,0);tailored(7);
    // Taper the side locks into the curve of the jaw and tie the hair
    // behind the crown. The head and bun turn together.
    start_mesh();profile(-97,0,0,47);band(-80,11,21,32);band(-47,16,50,18);
    band(-10,22,69,11);band(24,24,76,5);band(62,21,63,0);band(91,13,44,6);
    band(106,0,0,6);tailored(16);
    start_mesh();profile(-71,0,0,0);band(-57,44,51,3);band(-32,68,67,0);
    band(0,77,76,0);band(31,68,67,-8);band(58,47,45,-14);band(72,0,0,-19);tailored(17);
    start_mesh();paving(0,0,0,1010,763,1000,1000);actor_shadow=end_mesh();
    return 1;
}
fn cloth(rgb) {return engine_wrap(world,engine_pbr(world,rgb,0,880,0,0,cloth_tex),ENGINE_REPEAT,ENGINE_REPEAT);}
fn outfit_init() {
    body_models();wardrobe_init();let p=engine_buffer(128*128*4);
    let i=0;
    while i<16384 {
        let v=184+mix_seed(i,99)%66;
        if (i+i/128)%3==0 {v=v*4/5;}
        let d=p+4*i;
        store8(d,v);store8(d+1,v);store8(d+2,v);store8(d+3,255);i=i+1;
    }
    cloth_tex=engine_texture(world,p,128,128);engine_buffer_free(p,65536);
    jacket=cloth(0x23515d);denim=cloth(0x293345);ivory=cloth(0xf2e5c7);
    leather=mat(0x312c29,55,526);thread=cloth(0xc18042);deep=cloth(0x101c25);
    ochre=cloth(0xffaf3f);gunmetal=mat(0x3c444b,813,390);grips=mat(0x1d2226,10,630);
    muzzle=light_mat(0xffc15e,5500);gear_materials();
    return 1;
}
fn person_part(p,i,m,x,y,z) {return shape(p,get(person_shapes,i),m,x,y,z);}
fn pistol(parent,record) {
    let g=group(parent,0,0,0);
    bevel(g,grips,0,-13,6,40,114,52,10);
    bevel(g,gunmetal,0,47,-52,41,46,200,7);
    box(g,car_black,0,72,13,39,12,16);
    box(g,car_black,0,73,-138,7,12,9);
    rot(cylinder(g,polished,0,42,-134,14,55,10),90000,0,0);
    box(g,gunmetal,0,3,-32,19,14,55);
    box(g,gunmetal,0,12,-59,13,30,7);
    let ext=put(record,A_BARREL,group(g,0,21,-40));
    bevel(ext,car_black,0,0,-112,53,68,264,7);
    rot(cylinder(ext,gunmetal,0,24,-286,19,123,12),90000,0,0);
    rot(box(ext,grips,0,-72,-102,42,128,67),10600,0,0);
    box(ext,grips,0,12,124,39,55,120);
    finish_gear(g,ext,record==view_gun);
    visible(ext,0);
    let glow=put(record,A_FLASH,group(g,0,43,-215));
    shape(glow,engine_sphere(world,70,8),muzzle,0,0,0);
    rot(cylinder(glow,muzzle,0,0,-69,23,147,7),90000,0,0);
    visible(glow,0);
    put(record,A_GUN,g);return g;
}
fn figure(a,kind,index) {
    let coat=jacket;let trousers=denim;let cuff=ivory;
    let skin=mat(0xb87753,0,761);let hair=cloth(0x302725);
    if index%3==1 {skin=mat(0x804d37,0,740);}
    if index%3==2 {skin=mat(0xe4aa80,0,710);hair=cloth(0x654228);}
    if kind==1 {
        coat=cloth(0xaf4740);if index%5==1 {coat=ivory;}
        if index%5==2 {coat=cloth(0x678794);}
        if index%5==3 {coat=cloth(0x5b7346);}
        if index%5==4 {coat=cloth(0xc68639);trousers=cloth(0xd8c6a9);hair=cloth(0x7f4e31);}
        if index%2 {trousers=cloth(0x716352);}
        cuff=coat;
    }
    if kind==2 {coat=cloth(0xb2382a);trousers=deep;cuff=deep;}
    if kind==3 {coat=deep;trousers=deep;cuff=ochre;}
    let p=put(a,A_ROOT,group(0,0,0,0));
    if kind {
        // A simplified silhouette at street distances. Reuse the outfit
        // colours and the same pose origin when changing detail.
        let far=put(a,A_DISTANT,group(0,0,0,0));
        cylinder(far,skin,0,1610,-20,113,265,7);
        cylinder(far,hair,0,1722,-14,126,118,7);
        box(far,coat,0,1180,0,433,650,297);
        box(far,trousers,0,815,0,340,270,254);
        let s= -1;
        while s<=1 {
            box(far,trousers,103*s,367,32*s,143,732,191);
            box(far,coat,246*s,1163,-26*s,108,563,178);s=s+2;
        }
        visible(far,0);
    }
    let hips=put(a,A_HIP,group(p,0,915,0));
    let body=put(a,A_BODY,group(hips,0,20,0));
    let head=put(a,A_HEAD,group(body,0,721,-37));
    let extra=put(a,A_DETAIL,group(body,0,0,0));
    flags(shape(p,actor_shadow,wheel_shadow,0,25,0),ENGINE_NO_SHADOW);
    bevel(hips,trousers,0,5,0,361,174,237,62);
    bevel(hips,leather,0,73,-1,371,60,254,26);
    person_part(body,0,coat,0,63,0);
    cylinder(body,skin,0,605,-27,68,188,12);
    cylinder(body,coat,0,570,-24,103,54,16);
    person_part(head,5,skin,0,0,0);
    person_part(head,6,hair,0,0,0);
    cast_detail(extra,head,hips,kind,index,coat,hair);
    if !kind || kind==3 {
        person_part(head,7,deep,0,4,0);
        bevel(head,deep,0,50,-116,204,21,169,9);
        if !kind {bevel(hips,leather,208,-39,-9,76,187,115,22);}
    }
    let i=0;
    while i<2 {
        let s=i*2-1;
        bevel(head,skin,s*96,-29,0,27,64,46,12);
        let thigh=put(a,A_LEG+i,group(hips,s*103,0,0));
        person_part(thigh,1,trousers,0,0,0);
        let shin=put(a,A_KNEE+i,group(thigh,0,-405,-12));
        person_part(shin,2,trousers,0,0,0);
        let foot=put(a,A_FOOT+i,group(shin,0,-398,0));
        bevel(foot,leather,0,-31,-54,144,122,276,44);
        bevel(foot,ivory,0,-88,-57,149,35,286,16);
        bevel(foot,rubber,0,-105,-57,147,15,283,7);
        if !kind || kind>=2 {
            rot(bevel(foot,grips,0,19,-102,91,31,104,12),-25600,0,0);
            let j=0;
            while j<3 {
                rot(box(foot,thread,0,46-j*11,-86-j*21,87,6,8),0,s*(5600-j*3500),0);j=j+1;
            }
        }
        let arm=put(a,A_ARM+i,group(body,204*s,462,-16));
        person_part(arm,3,coat,0,0,0);
        cylinder(arm,cuff,0,-161,0,80,29,12);
        if kind==3 {bevel(arm,ochre,72*s,-97,3,18,89,80,7);}
        if kind==2 {cylinder(shin,stone,0,-251,13,89,47,12);}
        let elbow=put(a,A_ELBOW+i,group(arm,0,-287,0));
        person_part(elbow,4,coat,0,0,0);
        cylinder(elbow,deep,0,-235,0,52,48,12);
        let fist=skin;if !kind || kind>=2 {fist=leather;}
        bevel(elbow,fist,0,-300,-4,77,125,96,32);
        rot(bevel(elbow,fist,-27*s,-292,-43,32,63,36,14),-21100,0,s*9400);
        let k=0;
        while k<4 {
            bevel(elbow,fist,-8*s,-348,29-22*k,71,37,23,11);k=k+1;
        }
        if !kind {
            if !i {bevel(arm,jacket,s*73,-111,0,41,115,108,16);}
            cylinder(elbow,deep,0,-207,0,56,45,12);
            cylinder(foot,denim,0,26,0,87,83,12);
            bevel(thigh,denim,93*s,-210,0,52,171,171,25);
            box(thigh,deep,122*s,-157,0,15,37,175);
        }
        if i==1 && kind!=1 {
            let gun=pistol(elbow,a);pos(gun,0,-310,-4);rot(gun,-90000,0,0);
        }
        i=i+1;
    }
    return p;
}
fn pose_figure(a,x,y,z,heading,phase,speed,aim,up,fire,fall) {
    let p=get(a,A_ROOT);visible(p,1);pos(p,x,y,z);rot(p,0,-heading,0);
    let kind=get(a,A_KIND);let walk=min2(speed/4,1000);let run=clamp(speed/4-1000,0,1000);
    let bob=abs1(cos1(phase))*walk/24000;
    let swing=sin1(phase)*walk/1000;
    let hip=get(a,A_HIP);
    pos(hip,0,914-bob-705*fall/1000,0);rot(hip,-fall*89,0,0);
    let spine=get(a,A_BODY);
    rot(spine,-3150-run*11+fire*4,angle(-swing*7-aim*15),-swing*3);
    rot(get(a,A_HEAD),3100+up/2+run*9,aim*15,swing*3);
    if get(a,A_GUN) {
        visible(get(a,A_GUN),aim>0);
        let long_gun=(!kind && weapon==1) || kind==2;
        visible(get(a,A_BARREL),long_gun);
        pos(get(a,A_FLASH),0,43,-215-long_gun*218);
        visible(get(a,A_FLASH),fire>560);
    }
    let i=0;
    while i<2 {
        let s=i*2-1;
        let lift=max2(0,cos1(phase)*s)*walk/1000;
        let bend=4300+lift*21+run*5;
        let stride=swing*s*(25+run/100);
        if !kind && jump_speed {bend=24000;stride=s*21000;}
        rot(get(a,A_LEG+i),stride+bend,0,s*3300);
        rot(get(a,A_KNEE+i),-2*bend,0,0);
        rot(get(a,A_FOOT+i),bend-stride,0,0);
        let arm= -swing*s*20-12200-run*18;
        let fore=18200+run*39+swing*s*3;let arm_y=0;let roll=s*6800;
        if aim {
            let raise=67700+up+fire*7;
            let flex=24700;
            if !i {raise=raise-8100;flex=flex+8300;}
            if !kind && reload_ms {raise=16700;flex=53100;}
            arm=lerp(arm,raise,aim);fore=lerp(fore,flex,aim);
            // Hold the right elbow behind the muzzle and reach across
            // from the leading shoulder with the support hand.
            arm_y=lerp(0,-8700+s*22800,aim);
            roll=lerp(roll,0,aim);
        }
        rot(get(a,A_ARM+i),arm,arm_y,roll);rot(get(a,A_ELBOW+i),fore,0,0);
        i=i+1;
    }
    return p;
}
fn hero_init() {
    outfit_init();
    people=engine_buffer(40*320);hero=engine_buffer(320);view_gun=engine_buffer(320);
    figure(hero,0,0);
    arms_view=group(0,0,0,0);
    first_person_gear();
    visible(arms_view,0);
    return !scene_error;
}
fn player_pose() {
    let aiming=zoom || draw_ms || reload_ms;
    let amount=0;if aiming {amount=1000;}
    let first=view_mode || camera_range<232000;
    if car_id || first {visible(get(hero,A_ROOT),0);}
    else {pose_figure(hero,px,py,pz,facing,step_phase,walk_speed,amount,pitch,kick,0);}
    if car_id || !first || !aiming {visible(arms_view,0);}
    else {
        visible(arms_view,1);gear_pose();
    }
    return 1;
}
