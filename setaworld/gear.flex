// The two fictional equipment silhouettes from design/weapons.png.
// The close-up meshes are attached to a common wrist rig. The player
// and dock guards share simpler exterior parts in third-person views.
import "wardrobe.flex";

global brass=0;
global enamel=0;
global blued=0;
global polymer=0;
global thread_light=0;
global glove_rig=0;
global glove_gun=0;
global grip_rig=0;
global shoulder_view=0;

fn gear_materials() {
    brass=engine_brush(world,mat(0xc79757,650,358),170);
    enamel=light_mat(0xf3792d,522);
    blued=engine_brush(world,engine_pbr(world,0x646363,641,401,0,0,cloth_tex),270);
    polymer=mat(0x2a5554,128,547);thread_light=mat(0xd0a466,0,682);
    return 1;
}
fn finish_gear(g,ext,fine) {
    // Orange enamel slash on the compact sidearm, with textured grips.
    let s= -1;
    while s<=1 {
        rot(box(g,enamel,21*s,53,-124,3,22,6),-31000,0,0);
        box(g,brass,22*s,26,-32,7,9,39);
        box(g,grips,s*12,78,13,12,12,13);
        box(g,car_light,s*12,80,21,5,4,2);
        s=s+2;
    }
    bevel(ext,polymer,0,8,-180,69,67,140,12);
    bevel(ext,blued,0,23,37,61,71,221,10);
    box(ext,brass,0,24,139,67,56,22);
    box(ext,car_black,0,63,38,33,12,193);
    bevel(ext,car_black,0,79,103,34,37,41,6);
    box(ext,enamel,0,85,125,34,8,2);
    bevel(ext,car_black,0,65,-214,21,40,28,5);
    rot(cylinder(ext,blued,0,24,-305,27,84,16),90000,0,0);
    if !fine {return 1;}
    // Machined edges and high contrast sight inserts read in silhouette.
    bevel(g,grips,0,42,50,35,39,14,4);
    box(g,car_alloy,0,68,-45,33,4,53);
    box(g,grips,0,71,-48,25,3,44);
    box(g,car_light,0,76,-132,4,6,3);
    bevel(ext,grips,0,34,192,42,50,94,10);
    rot(bevel(ext,grips,0,-12,256,47,146,46,15),-7800,0,0);
    box(ext,brass,0,34,192,47,52,15);
    box(ext,grips,0,80,125,17,26,4);
    box(ext,car_light,0,82,-206,9,6,11);
    s= -1;
    while s<=1 {
        let i=0;
        while i<8 {
            rot(box(g,grips,21*s,51,28-i*6,5,31,3),-9300,0,0);
            rot(box(ext,grips,34*s,-8,-224+i*12,4,18,6),15400,0,0);
            i=i+1;
        }
        let j=0;
        while j<2 {
            bevel(ext,grips,34*s,11+j*16,-211,6,9,45,2);
            bevel(ext,grips,34*s,11+j*16,-154,6,9,45,2);
            j=j+1;
        }
        bevel(ext,brass,s*32,18,-15,8,14,49,3);
        box(ext,enamel,s*31,12,81,3,5,22);
        box(ext,enamel,s*17,85,106,2,8,32);
        rot(cylinder(ext,car_black,s*34,34,68,6,5,8),0,0,90000);
        rot(cylinder(ext,polished,s*37,34,68,3,3,8),0,0,90000);
        box(ext,car_alloy,s*29,44,37,3,3,167);
        s=s+2;
    }
    let i=0;
    while i<7 {
        box(ext,car_black,0,-54+i*12,277,44,6,9);
        if i<4 {box(g,blued,0,31+i*7,58,27,3,4);}
        i=i+1;
    }
    return 1;
}
fn hand_model(p,side) {
    // Gloves have a contoured palm, raised knuckle pads, a separate
    // thumb and stitched seams. Wrist is local origin, palm faces -Z.
    bevel(p,leather,side*10,3,-19,84,98,105,38);
    bevel(p,grips,side*9,8,14,76,76,59,24);
    rot(bevel(p,leather,-side*28,33,-29,41,39,93,18),11800,-side*11400,0);
    let i=0;
    while i<4 {
        let y=27-i*20;let reach=88-i*3;
        bevel(p,leather,-side*4,y,-66,reach,23,36,9);
        bevel(p,grips,-side*35,y,-53,28,21,33,8);
        box(p,thread_light,-side*43,y,-44,3,13,3);
        if i<3 {box(p,car_black,side*16,y+1,41,44,7,6);}
        i=i+1;
    }
    let wrist=group(p,0,-14,22);
    rot(wrist,-66000,side*16200,0);
    person_part(wrist,4,jacket,0,-161,0);
    cylinder(wrist,leather,0,-38,0,52,98,18);
    cylinder(wrist,ivory,0,-97,0,60,54,28);
    cylinder(wrist,grips,0,-60,0,57,20,24);
    cylinder(wrist,thread_light,0,-64,0,58,2,24);
    cylinder(wrist,jacket,0,-156,0,75,47,24);
    i=0;
    while i<27 {
        let a=i*360000/27;
        cylinder(wrist,ivory,sin1(a)*60/1000,-97,cos1(a)*60/1000,4,49,6);i=i+1;
    }
    return p;
}
fn first_person_gear() {
    grip_rig=group(arms_view,0,0,0);
    glove_gun=pistol(grip_rig,view_gun);
    let h=group(glove_gun,0,-12,32);hand_model(h,1);
    glove_rig=group(get(view_gun,A_BARREL),-38,-46,-162);
    hand_model(glove_rig,-1);rot(glove_rig,0,-32800,15100);
    return 1;
}
fn gear_pose() {
    let move=min2(1000,walk_speed/4);
    let bounce=sin1(step_phase)*move/92000;
    let turn=sin1(step_phase*2)*move/132000;
    let target=0;if zoom {target=1000;}
    shoulder_view=toward(shoulder_view,target,145);
    let motion=0;
    if reload_ms {motion=sin1(reload_ms*180000/(1040+weapon*355));}
    let lowered=motion*93/1000;
    pos(grip_rig,bounce-shoulder_view*96/1000,turn-lowered+shoulder_view*39/1000,kick/34);
    rot(grip_rig,0,0,motion*32);
    pos(glove_gun,151,-144-weapon*25,-456-weapon*68);
    rot(glove_gun,0,15100-shoulder_view*9,-3100+shoulder_view*3);
    pos(arms_view,cam_x,cam_y,cam_z);rot(arms_view,pitch+kick*6-motion*14,-yaw,0);
    visible(get(view_gun,A_BARREL),weapon==1);
    visible(get(view_gun,A_FLASH),kick>550);
    pos(get(view_gun,A_FLASH),0,43,-215-weapon*208);return 1;
}
