// Laituri 09 dock patrol. Local -Z is forward, and the ground is Y=0.
import "engine";
import "pose.flex";
import "crew-mesh.flex";

global qc_rigs=0;
global qc_pose=0;
global qc_parts=0;
global qc_mesh_count=0;
global qc_error=0;
global qc_rubber=0;
global qc_navy=0;
global qc_plate=0;
global qc_armour=0;
global qc_steel=0;
global qc_coral=0;
global qc_white=0;
global qc_light=0;
global qc_hot=0;
global qc_canvas=0;
global qc_webbing=0;
global qc_lens=0;

// Reuse the same meshes on both sides and on every patrol unit.
fn qc_part(e,parent,mat,x,y,z,w,h,d,r,style) {
    let key=w+(h<<12)+(d<<24)+(r<<36)+(style<<48);
    let p=qc_parts;let end=p+16*qc_mesh_count;
    while p<end && load64(p)!=key {p=p+16;}
    if p==end {
        if qc_mesh_count>=128 {qc_error=1;return 0;}
        let mesh=0;
        if style {mesh=qc_profile(e,style,w,h,d);}
        else {mesh=engine_rounded_box(e,w,h,d,r,1);}
        if !mesh {qc_error=1;return 0;}
        store64(p,key);store64(p+8,mesh);
        qc_mesh_count=qc_mesh_count+1;
    }
    let id=engine_add(e,parent,load64(p+8),mat);
    if !id || !engine_position(e,id,x,y,z) {qc_error=1;}
    // Let the moving inner layer and armour cast the silhouette. The
    // outer folds, fasteners and thin straps are smaller than a light cell.
    if style || r || en_min(w,h)<65 || d<65 {engine_flags(e,id,ENGINE_NO_SHADOW);}
    return id;
}
fn qc_box(e,parent,mat,x,y,z,w,h,d,r) {return qc_part(e,parent,mat,x,y,z,w,h,d,r,0);}
fn qc_form(e,parent,mat,x,y,z,w,h,d,style) {
    if style==QC_SLEEVE {
        // The entire sleeve rotates about the elbow, including its lining.
        let sleeve=qc_part(e,parent,mat,x,y,z,w,h,d,0,style);
        qc_box(e,sleeve,mat,0,0,0,w*45/100,h*56/100,d*45/100,0);
        return sleeve;
    }
    if style==QC_SHELL {
        qc_box(e,parent,qc_rubber,x,y-h/6,z,w/2,h/2,d/2,0);
    }else if style==QC_JACKET || (style==QC_PAD && d>=320 && h>=100) ||
             (style==QC_ROUND && w>=240) {
        qc_box(e,parent,mat,x,y,z,w/2,h/2,d/2,0);
    }
    return qc_part(e,parent,mat,x,y,z,w,h,d,0,style);
}
fn qc_joint(e,parent,p) {
    let id=engine_group(e,parent);store64(p,id);
    if !id {qc_error=1;}
    return id;
}

fn qc_leg(e,hip,p,s,paint) {
    let thigh=qc_joint(e,hip,p);
    qc_form(e,thigh,qc_canvas,0,-193,-4,207,430,232,QC_SLEEVE);
    qc_form(e,thigh,qc_webbing,0,-256,0,197,46,223,QC_PAD);
    qc_box(e,thigh,qc_canvas,s*92,-212,3,73,176,154,29);
    qc_box(e,thigh,qc_webbing,s*122,-166,3,26,65,161,9);
    qc_box(e,thigh,qc_rubber,s*137,-181,3,10,38,38,3);
    let shin=qc_joint(e,thigh,p+8);
    qc_form(e,shin,qc_canvas,0,-144,0,178,385,194,QC_SLEEVE);
    qc_form(e,shin,qc_webbing,0,-20,-38,187,172,212,QC_PAD);
    qc_form(e,shin,qc_plate,0,-17,-109,164,152,91,QC_PAD);
    store64(paint,qc_box(e,shin,qc_coral,0,-6,-149,110,31,15,6));
    qc_form(e,shin,qc_webbing,0,-234,0,168,53,183,QC_PAD);
    let foot=qc_joint(e,shin,p+16);
    qc_form(e,foot,qc_webbing,0,15,2,175,186,211,QC_PAD);
    qc_form(e,foot,qc_rubber,0,-29,-56,182,133,326,QC_PAD);
    qc_form(e,foot,qc_rubber,0,-92,-56,188,46,333,QC_PAD);
    qc_form(e,foot,qc_webbing,0,-37,-148,173,88,149,QC_ROUND);
    let lace=0;while lace<3 {
        qc_box(e,foot,qc_navy,0,53-lace*21,-91-lace*10,95,11,21,0);lace=lace+1;
    }
    return 1;
}

fn qc_helmet(e,body,p,index,paint) {
    let head=qc_joint(e,body,p);
    qc_form(e,head,qc_webbing,0,-33,0,279,285,306,QC_ROUND);
    // Keep a broad patch of team colour visible from every direction.
    store64(paint,qc_form(e,head,qc_coral,0,78,-2,333,197,363,QC_SHELL));
    qc_form(e,head,qc_rubber,0,27,-19,345,42,387,QC_PAD);
    qc_box(e,head,qc_plate,0,84,-164,68,81,48,13);
    qc_box(e,head,qc_white,0,92,-188,44,21,6,2);
    qc_form(e,head,qc_rubber,0,-11,-51,302,119,281,QC_PAD);
    store64(p+8,qc_form(e,head,qc_lens,0,-9,-76,292,87,244,QC_PAD));
    qc_form(e,head,qc_navy,0,-101,-95,174,144,167,QC_ROUND);
    let i=0;
    while i<3 {qc_box(e,head,qc_rubber,0,-82-i*19,-175,82-i*9,8,7,2);i=i+1;}
    let s= -1;
    while s<=1 {
        qc_form(e,head,qc_navy,s*149,-11,11,75,159,136,QC_ROUND);
        store64(paint+12+s*4,qc_form(e,head,qc_coral,s*180,-2,11,27,105,95,QC_ROUND));
        let filter=qc_form(e,head,qc_plate,s*87,-106,-123,65,56,19,QC_BARREL);
        engine_rotation(e,filter,108000,-s*39000,0);
        s=s+2;
    }
    let side=1-2*(index%2);
    qc_box(e,head,qc_rubber,side*152,84,86,20,189,22,5);
    qc_box(e,head,qc_light,side*152,179,86,21,26,23,4);
    return 1;
}

fn qc_vest(e,hip,body,p,paint) {
    qc_form(e,hip,qc_canvas,0,9,0,419,247,261,QC_PAD);
    qc_form(e,body,qc_canvas,0,331,0,467,573,310,QC_JACKET);
    qc_form(e,body,qc_webbing,0,581,0,267,189,257,QC_PAD);
    store64(paint,qc_box(e,body,qc_armour,0,424,-105,417,295,156,56));
    store64(paint+16,qc_box(e,body,qc_coral,0,499,-180,334,96,25,11));
    qc_box(e,body,qc_white,0,497,-196,137,19,10,0);
    qc_box(e,body,qc_canvas,0,385,146,364,378,164,61);
    store64(paint+8,qc_box(e,body,qc_armour,0,411,217,278,256,61,24));
    store64(paint+24,qc_box(e,body,qc_coral,0,458,252,238,62,18,6));
    qc_box(e,body,qc_white,0,388,251,148,26,12,0);
    qc_box(e,body,qc_webbing,0,325,246,236,36,19,6);
    qc_form(e,hip,qc_webbing,0,87,0,465,108,321,QC_PAD);
    qc_box(e,hip,qc_steel,0,88,-161,111,71,31,9);
    qc_box(e,hip,qc_rubber,0,88,-179,69,41,11,4);
    let s= -1;
    while s<=1 {
        engine_rotation(e,qc_box(e,body,qc_webbing,s*150,407,-164,51,357,72,17),0,0,s*8000);
        qc_box(e,body,qc_webbing,s*125,416,239,29,277,28,8);
        qc_box(e,body,qc_plate,s*125,352,251,42,42,19,5);
        qc_box(e,body,qc_canvas,s*84,260,-154,147,178,111,22);
        qc_box(e,body,qc_plate,s*84,303,-199,152,79,51,15);
        qc_box(e,body,qc_steel,s*84,277,-225,36,29,8,0);
        qc_box(e,hip,qc_webbing,s*212,56,11,104,172,211,29);
        store64(paint+36+s*4,qc_form(e,body,qc_coral,s*261,476,-36,205,202,264,QC_ROUND));
        qc_form(e,body,qc_white,s*261,473,-37,216,42,278,QC_PAD);
        s=s+2;
    }
    store64(p,qc_box(e,body,qc_coral,0,424,-188,126,42,18,5));
    return 1;
}

// The forearms, hands and muzzle flash move together when the weapon kicks.
fn qc_carbine(e,body,p) {
    let shoulders=qc_joint(e,body,p+16);
    engine_rotation(e,qc_form(e,shoulders,qc_canvas,-267,362,-164,177,432,192,QC_SLEEVE),44000,0,-6000);
    engine_rotation(e,qc_form(e,shoulders,qc_canvas,293,359,-83,177,375,183,QC_SLEEVE),24000,0,6000);
    let gun=qc_joint(e,shoulders,p);
    engine_rotation(e,qc_form(e,gun,qc_canvas,-231,-169,-210,151,503,165,QC_SLEEVE),111000,-44000,0);
    engine_rotation(e,qc_form(e,gun,qc_canvas,89,-201,13,155,350,165,QC_SLEEVE),127000,35000,0);
    store64(p+24,qc_box(e,gun,qc_rubber,0,-7,11,85,129,223,19));
    qc_box(e,gun,qc_steel,0,0,-189,92,116,319,16);
    let optic=qc_joint(e,gun,p+48);
    qc_box(e,optic,qc_rubber,0,63,-211,72,21,359,5);
    qc_box(e,optic,qc_navy,0,109,-117,68,85,106,17);
    qc_box(e,optic,qc_light,0,113,-171,40,45,7,0);
    engine_rotation(e,qc_box(e,optic,qc_rubber,0,-124,-215,68,175,102,13),11000,0,0);
    let iron=qc_joint(e,gun,p+40);
    engine_rotation(e,qc_box(e,iron,qc_navy,0,-96,-219,72,119,108,14),15000,0,0);
    engine_rotation(e,qc_box(e,iron,qc_navy,0,-183,-261,72,126,108,14),37000,0,0);
    engine_rotation(e,qc_box(e,iron,qc_steel,0,-226,-293,78,28,114,10),37000,0,0);
    qc_box(e,iron,qc_rubber,0,49,-576,25,83,42,8);
    qc_box(e,iron,qc_rubber,0,62,-104,67,43,50,9);
    engine_flags(e,iron,ENGINE_HIDDEN);
    store64(p+32,qc_box(e,gun,qc_rubber,0,0,-411,99,102,193,18));
    let i=0;
    while i<3 {qc_box(e,gun,qc_steel,0,16,-362-i*37,101,28,15,0);i=i+1;}
    qc_box(e,gun,qc_coral,0,0,-488,103,105,30,9);
    engine_rotation(e,qc_form(e,gun,qc_plate,0,0,-572,47,175,0,QC_BARREL),90000,0,0);
    engine_rotation(e,qc_form(e,gun,qc_rubber,0,0,-677,68,95,17,QC_BARREL),90000,0,0);
    engine_rotation(e,qc_form(e,gun,qc_navy,0,0,-724,51,12,17,QC_BARREL),90000,0,0);
    qc_form(e,gun,qc_webbing,19,-102,-77,137,139,145,QC_PAD);
    qc_form(e,gun,qc_webbing,-35,-81,-388,149,127,148,QC_PAD);
    let flash=qc_joint(e,gun,p+8);
    if !engine_position(e,flash,0,0,-774) {return 0;}
    qc_box(e,flash,qc_hot,0,0,-52,94,99,291,39);
    engine_rotation(e,qc_box(e,flash,qc_light,0,0,0,332,42,62,12),0,0,29000);
    engine_rotation(e,qc_box(e,flash,qc_hot,0,0,0,46,371,47,12),0,0,29000);
    return engine_flags(e,flash,ENGINE_HIDDEN);
}

fn qc_move(e,id,joint) {
    return engine_position(e,id,load64(joint),load64(joint+8),load64(joint+16)) &&
           engine_rotation(e,id,load64(joint+24),load64(joint+32),load64(joint+40));
}
fn qc_apply(e,p) {
    // The rig stores hip through head contiguously, then the weapon parts.
    let id=p+8;let offset=QP_HIP;
    while offset<=QP_HEAD {
        if !qc_move(e,load64(id),qc_pose+offset) {return 0;}
        id=id+8;offset=offset+48;
    }
    return qc_move(e,load64(p+112),qc_pose+QP_ARMS) && qc_move(e,load64(p+96),qc_pose+QP_GUN);
}
fn quay_crew(e) {
    if !qc_rigs {qc_rigs=engine_buffer(5*256);}
    if !qc_pose {qc_pose=engine_buffer(QP_BYTES);}
    if !qc_rigs || !qc_pose {return 0;}
    qp_pose(qc_pose,0,0,0,0,0,0,0);
    qc_parts=engine_buffer(128*16);
    if !qc_parts {return 0;}
    qc_error=0;qc_mesh_count=0;
    let weave=qc_weave(e);let lens=qc_goggles(e);
    if !weave || !lens {qc_error=1;}
    qc_canvas=engine_pbr(e,0x788786,0,894,0,77,weave);
    qc_webbing=engine_pbr(e,0x333d43,0,870,0,45,weave);
    qc_lens=engine_pbr(e,0xff6420,610,174,580,435,lens);
    qc_rubber=engine_pbr(e,0x1d2123,35,830,0,0,0);
    qc_navy=engine_pbr(e,0x35424d,110,740,0,0,0);
    qc_plate=engine_pbr(e,0x4c5d64,300,480,100,0,0);
    qc_steel=engine_pbr(e,0x8396a6,530,360,120,0,0);
    // Fluorescent paint and reflective tape stay legible in the shade.
    qc_armour=engine_pbr(e,0xd94728,120,680,80,170,weave);
    qc_coral=engine_pbr(e,0xfe5831,76,595,65,344,qc_finish(e));
    qc_white=engine_pbr(e,0xffedc7,50,510,0,250,0);
    qc_light=engine_pbr(e,0xff4811,0,390,0,1800,0);
    qc_hot=engine_pbr(e,0xffda73,0,390,0,2900,0);
    let i=0;
    while i<5 {
        // Per slot: moving joints, weapon parts, last colour/weapon, paint panels.
        let p=qc_rigs+256*i;
        let root=qc_joint(e,0,p);
        let hip=qc_joint(e,root,p+8);
        let body=qc_joint(e,hip,p+16);
        qc_leg(e,hip,p+24,-1,p+240);qc_leg(e,hip,p+48,1,p+248);
        qc_helmet(e,body,p+72,i,p+216);qc_vest(e,hip,body,p+88,p+168);
        if !qc_carbine(e,body,p+96) || !qc_apply(e,p) {qc_error=1;}
        store64(p+152,-1);store64(p+160,-1);
        i=i+1;
    }
    engine_buffer_free(qc_parts,128*16);qc_parts=0;
    return !qc_error;
}

// A negative tint and weapon restore the original dock patrol kit.
fn qc_outfit(e,p,color,weapon) {
    if color!=load64(p+152) {
        let panel= -1;if color>=0 {panel=3*((color&0xfcfcfc)>>2)+0x0c1420;}
        engine_tint(e,load64(p+168),panel);engine_tint(e,load64(p+176),panel);
        let i=184;
        while i<256 {engine_tint(e,load64(p+i),color);i=i+8;}
        store64(p+152,color);
    }
    if weapon!=load64(p+160) {
        let stock= -1;let grip= -1;
        if weapon==0 {stock=0x9b4725;grip=0xc66831;}
        if weapon==1 {grip=0xc59b63;}
        engine_tint(e,load64(p+120),stock);engine_tint(e,load64(p+128),grip);
        engine_flags(e,load64(p+136),ENGINE_HIDDEN*(weapon!=0));
        engine_flags(e,load64(p+144),ENGINE_HIDDEN*(weapon==0));
        store64(p+160,weapon);
    }
    return 1;
}

fn quay_remote_muzzle(index) {return load64(qc_rigs+index*256+104);}
fn quay_remote(e,index,active,x,z,yaw,pitch,walk,hit,fire,death,crouch,jump,weapon,color) {
    if !qc_rigs || index<0 || index>=5 {return 0;}
    let p=qc_rigs+index*256;let alive=1000-death;
    let root=load64(p);
    if !active {return engine_flags(e,root,ENGINE_HIDDEN);}
    if !engine_flags(e,root,0) || !engine_position(e,root,x,jump*alive/1000,z) ||
       !engine_rotation(e,root,0,yaw,0) {return 0;}
    qc_outfit(e,p,color,weapon);
    qp_pose(qc_pose,pitch,walk,hit,fire,death,crouch,jump);
    if !qc_apply(e,p) {return 0;}
    let visor=qc_lens;let trim=qc_coral;
    if hit>300 {visor=qc_hot;trim=qc_hot;color= -1;}
    engine_tint(e,load64(p+80),color);engine_tint(e,load64(p+88),color);
    engine_set_material(e,load64(p+80),visor);
    engine_set_material(e,load64(p+88),trim);
    let flags=ENGINE_HIDDEN;if fire && !death {flags=0;}
    return engine_flags(e,load64(p+104),flags);
}
fn quay_bot_pose(e,index,x,z,yaw,walk,hit,fire,death) {
    return quay_remote(e,index,1,x,z,yaw,0,walk,hit,fire,death,0,0,-1,-1);
}
