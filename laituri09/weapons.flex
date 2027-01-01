// Laituri 09 first-person props. Local +Y is up, -Z is forward. The camera
// owns one moving mount, two interchangeable silhouettes and a pair of arms.
import "engine";

global qg_scene=0;
global qg_ok=0;
global qg_mount=0;
global qg_ak=0;
global qg_m4=0;
global qg_banana=0;
global qg_boxmag=0;
global qg_hand=0;
global qg_flame=0;
global qg_iron=0;
global qg_edge=0;
global qg_dark=0;
global qg_rubber=0;
global qg_oak=0;
global qg_sand=0;
global qg_brass=0;
global qg_signal=0;
global qg_steel=0;
global qg_relief=0;
global qg_hide=0;
global qg_weave=0;
global qg_last_weapon= -1;
global qg_last_reload= -1;

fn qg_group(p,x,y,z) {
    let id=engine_group(qg_scene,p);
    if !id || !engine_position(qg_scene,id,x,y,z) {qg_ok=0;}
    return id;
}
fn qg_part(p,mesh,mat,x,y,z) {
    let id=engine_add(qg_scene,p,mesh,mat);
    if !mesh || !mat || !id || !engine_position(qg_scene,id,x,y,z) ||
       !engine_flags(qg_scene,id,ENGINE_NO_SHADOW) {qg_ok=0;}
    return id;
}
fn qg_turn(id,x,y,z) {
    if !engine_rotation(qg_scene,id,x,y,z) {qg_ok=0;}return id;
}
fn qg_block(p,x,y,z,w,h,d,r,mat) {
    let mesh=engine_rounded_box(qg_scene,w,h,d,r,1);
    return qg_part(p,mesh,mat,x,y,z);
}
fn qg_pipe(p,y,z,r,hole,length,mat) {
    let cut=length>=2 && r-hole>=2;
    let segments=24;if r>=10 {segments=64;}
    let mesh=engine_drum(qg_scene,r,hole,length,cut,segments);
    return qg_turn(qg_part(p,mesh,mat,0,y,z),90000,0,0);
}
fn qg_pin(p,x,y,z,r,mat) {
    let mesh=engine_drum(qg_scene,r,0,2,r>=2,12);
    return qg_turn(qg_part(p,mesh,mat,x,y,z),0,0,90000);
}
fn qg_screw(p,x,y,z) {
    qg_pin(p,x,y,z,3,qg_dark);
    let head=qg_pin(p,x,y,z,2,qg_edge);
    let socket=qg_turn(qg_part(p,engine_drum(qg_scene,1,0,1,0,6),qg_dark,x,y,z),0,0,90000);
    if !qg_place(qg_scene,head,x*1000-380,y*1000,z*1000) ||
       !qg_place(qg_scene,socket,x*1000-460,y*1000,z*1000) {qg_ok=0;}
    return head;
}
// Stable local grain. The hash never consumes the simulation's random stream.
fn qg_noise(x,y) {
    let h=x*374761393+y*668265263;
    h=(h^(h>>13))*1274126177;
    return (h^(h>>16))&255;
}
fn qg_pixel(dst,r,g,b) {
    store8(dst,render__limit(r,0,255));store8(dst+1,render__limit(g,0,255));
    store8(dst+2,render__limit(b,0,255));store8(dst+3,255);return 1;
}
// The same brushed finish is tinted separately for black oxide, worn
// edges and anodised parts. Share a tangent-space grain on curved pieces.
fn qg_finishes(e) {
    let n=256*256*4;let data=engine_buffer(n*3);if !data {return 0;}
    let i=0;
    while i<65536 {
        let u=i%256;let v=i/256;let p=data+i*4;
        let pore=qg_noise(u,v)-128;
        let cut=qg_noise(u,(v+u%7)/8)-128;
        let cloud=qg_noise(u/5,v/4)-128;
        let edge=en_min(en_min(u,255-u),en_min(v,255-v));
        let wear=en_max(0,12-edge)*4;
        if cut>125 || qg_noise(u*3+v,v/13)>252 {wear=wear+46;}
        let tone=180+pore/6+cut/17+cloud/16+wear;
        qg_pixel(p,tone,tone,tone);
        qg_pixel(p+n,128+pore/24+cut/60,128+cloud/48,254);
        // Bent fibres and dark vessel pores in oil-finished walnut.
        let wave=u*1000+fixed3_sin(v*990+u*1700)/68+fixed3_sin(v*2300-u*600)/170;
        let grain=fixed3_sin(wave*5)/68000+fixed3_sin(wave*21)/92000;
        let knot=qg_noise(wave/980,v/7);
        let wood=146+grain+(knot-128)/7+pore/10-32*(knot<18)+wear/5;
        qg_pixel(p+n*2,wood,wood*57/100-6,wood*33/100-12);
        i=i+1;
    }
    qg_steel=engine_texture(e,data,256,256);
    qg_relief=engine_texture(e,data+n,256,256);
    let wood=engine_texture(e,data+2*n,256,256);
    qg_oak=engine_pbr(e,0xffffff,0,460,340,50,wood);
    i=0;
    while i<128*128 {
        let x=i%128;let y=i/128;let p=data+i*4;
        let grain=qg_noise(x,y)-128;
        let wrinkle=qg_noise(x/3,y/2)-128;
        let fold=en_min(en_min(x,127-x),en_min(y,127-y));
        let skin=184+grain/4+wrinkle/6+en_max(0,23-fold);
        if fold==9 || fold==10 {skin=112;}
        if (fold==6 || fold==7) && (x+y)%11<7 {skin=244;}
        qg_pixel(p,skin,skin,skin);
        let weave=171+grain/7+24*((x+2*y)%5<2)+22*(x%16==0 || y%16==0);
        let camo=fixed3_sin(7000*x+4000*y)+fixed3_cos(9000*y-4000*x)+wrinkle*2300;
        weave=weave+26*(camo>650000)-40*(camo< -840000);
        if x%64==0 || x%64==6 {weave=94;}
        if (x%64==2 || x%64==4) && y%6<4 {weave=243;}
        qg_pixel(p+n,weave,weave,weave);i=i+1;
    }
    qg_hide=engine_texture(e,data,128,128);qg_weave=engine_texture(e,data+n,128,128);
    engine_buffer_free(data,3*n);return qg_steel && qg_relief && wood && qg_hide && qg_weave;
}

// Sweep a rectangular strip around a bend. Ribs and seams use the same
// arc as the main shape, so the highlight stays continuous on a reload.
fn qg_arc(e,width,depth,offset,radius,arc) {
    let buf=engine_buffer(8*4*6*32);if !buf {return 0;}
    let i=0;
    while i<8*4*6 {
        let edge=i%6;let side=i/6%4;
        let corner=(side+(edge==1 || edge==2 || edge==4))%4;
        let level=i/24+(edge==2 || edge==4 || edge==5);
        let s=fixed3_sin(arc*level/8);let c=fixed3_cos(arc*level/8);
        let x=width*(1-2*(corner>=2));
        let r=radius+offset+depth*(1-2*(corner==1 || corner==2));
        let nx=(side==0)-(side==2);let nz=(side==3)-(side==1);
        engine_vertex(buf,i,x,-r*s/1000000,r*c/1000000-radius,
                      nx*1000,-nz*s/1000,nz*c/1000,corner*333,level*125);
        i=i+1;
    }
    let mesh=engine_mesh(e,buf,i);engine_buffer_free(buf,i*32);return mesh;
}
fn qg_magazine(e,p,curved) {
    let m=qg_group(p,0,-12,-30);
    let radius=230;let arc=13000;let mat=qg_rubber;
    if curved {radius=81;arc=43500;mat=qg_iron;}
    qg_part(m,qg_arc(e,8,13,0,radius,arc),mat,0,0,0);
    let i= -1;
    while i<=1 {
        qg_part(m,qg_arc(e,9,1,7*i,radius,arc),qg_dark,0,0,0);i=i+1;
    }
    let y= -radius*fixed3_sin(arc)/1000000;let z=radius*fixed3_cos(arc)/1000000-radius;
    qg_turn(qg_block(m,0,y,z,20,6,30,1,qg_dark),arc,0,0);
    qg_turn(qg_block(m,0,y+3,z+1,19,3,28,1,qg_edge),arc,0,0);
    qg_block(m,0,0,0,19,8,29,1,qg_dark);
    return m;
}
fn qg_frame(p,wood) {
    let grip=qg_rubber;if wood {grip=qg_oak;}
    qg_block(p,0,0,-2,21,24,90,3,qg_iron);
    qg_block(p,0,-11,-4,22,6,83,1,qg_dark);
    qg_turn(qg_block(p,0,-30,17,17,43,19,4,grip),-18000,0,0);
    qg_block(p,0,-18,-12,6,14,3,1,qg_dark);
    qg_block(p,0,-24,-3,6,3,20,1,qg_dark);
    qg_turn(qg_block(p,0,-17,-1,3,9,3,1,qg_edge),-12000,0,0);
    qg_block(p,0,-4,59,19,22,39,4,grip);
    qg_block(p,0,0,43,22,25,6,2,qg_dark);
    // Recessed back plate and the saddle around the stock.
    qg_block(p,0,8,46,16,5,3,1,qg_iron);
    qg_block(p,0,8,48,10,3,3,1,qg_dark);
    let cap=engine_drum(qg_scene,1,0,1,0,12);
    qg_turn(qg_part(p,cap,qg_edge,-6,8,47),90000,0,0);
    qg_turn(qg_part(p,cap,qg_edge,6,8,47),90000,0,0);
    qg_pipe(p,0,-127,4,0,65,qg_iron);
    qg_pipe(p,0,-155,6,3,17,qg_dark);
    qg_pipe(p,0,-149,7,0,4,qg_edge);
    let i=0;
    while i<3 {qg_pipe(p,0,-153-i*4,7,3,2,qg_iron);i=i+1;}
    return 1;
}
fn qg_walnut(e,p) {
    qg_frame(p,1);qg_banana=qg_magazine(e,p,1);
    qg_pipe(p,8,-2,10,0,87,qg_iron);
    qg_block(p,0,12,39,12,6,6,2,qg_dark);
    let i=0;
    while i<3 {
        qg_pipe(p,8,24-i*15,11,0,3,qg_iron);
        qg_screw(p,-11,-6,-37+i*31);
        i=i+1;
    }
    qg_block(p,-11,0,-10,3,6,51,1,qg_dark);
    qg_block(p,-12,0,-12,3,4,39,1,qg_iron);
    qg_block(p,-11,7,-4,2,2,73,0,qg_dark);
    qg_block(p,-12,7,-17,1,1,31,0,qg_iron);
    qg_screw(p,-11,3,-40);qg_screw(p,-11,2,12);
    qg_pin(p,-9,13,-37,3,qg_dark);
    qg_block(p,-12,5,21,1,1,11,0,qg_edge);
    qg_block(p,-12,5,29,1,1,3,0,qg_brass);
    qg_block(p,-12,8,26,1,1,9,0,qg_edge);
    qg_pin(p,-12,2,32,3,qg_dark);qg_pin(p,-13,2,32,1,qg_brass);
    qg_block(p,0,-3,-77,23,20,64,5,qg_oak);
    qg_part(p,engine_rounded_box(e,17,12,55,5,2),qg_oak,0,8,-77);
    qg_block(p,0,4,-78,21,4,54,1,qg_dark);
    i=0;
    while i<5 {qg_block(p,0,5,-58-i*9,22,4,4,1,qg_oak);i=i+1;}
    qg_block(p,0,1,-107,24,24,6,2,qg_iron);
    qg_block(p,0,2,-47,24,28,6,2,qg_dark);
    qg_pipe(p,9,-115,5,0,18,qg_dark);
    qg_turn(qg_block(p,0,6,-125,9,17,8,1,qg_iron),-35000,0,0);
    qg_block(p,0,10,-139,6,18,8,2,qg_dark);
    qg_pipe(p,22,-139,7,5,6,qg_iron);
    qg_block(p,0,19,-139,1,7,2,0,qg_dark);
    qg_block(p,0,22,-139,1,1,2,0,qg_signal);
    qg_block(p,0,16,-38,13,7,24,1,qg_dark);
    qg_block(p,0,20,-28,16,3,5,1,qg_iron);
    i= -1;
    while i<=1 {
        qg_block(p,i*6,22,-28,5,5,4,1,qg_iron);
        qg_turn(qg_part(p,engine_drum(e,1,0,1,0,16),qg_brass,i*5,22,-26),90000,0,0);
        i=i+2;
    }
    return 1;
}
fn qg_carbine(e,p) {
    qg_frame(p,0);qg_boxmag=qg_magazine(e,p,0);
    qg_block(p,0,9,-3,23,15,85,4,qg_dark);
    qg_block(p,0,-12,-30,23,14,34,2,qg_sand);
    qg_block(p,0,8,-70,17,14,67,3,qg_dark);
    qg_block(p,0,1,-78,22,22,65,5,qg_sand);
    qg_block(p,0,1,-47,26,26,7,3,qg_dark);
    qg_block(p,0,1,-111,24,24,8,2,qg_iron);
    let i=0;
    while i<10 {
        qg_block(p,0,1,-54-i*6,24,24,3,1,qg_sand);
        qg_block(p,0,8,-54-i*6,25,4,3,1,qg_dark);i=i+1;
    }
    qg_block(p,0,16,-34,11,4,143,1,qg_iron);
    i=0;
    while i<24 {qg_block(p,0,18,35-i*6,13,3,4,1,qg_dark);i=i+1;}
    qg_block(p,0,16,34,31,5,7,2,qg_dark);
    qg_block(p,0,20,-8,24,6,40,2,qg_sand);
    qg_block(p,0,24,-8,21,6,27,2,qg_dark);
    qg_screw(p,-12,20,-20);qg_screw(p,-12,20,3);
    qg_block(p,0,20,12,17,3,3,1,qg_dark);
    // The projected dot belongs to the HUD. A second dot on the glass
    // would move with the weapon and obscure the target during recoil.
    qg_pipe(p,35,-8,14,10,26,qg_iron);
    qg_pipe(p,35,-20,15,10,6,qg_dark);
    qg_pipe(p,35,4,15,10,6,qg_dark);
    qg_pipe(p,35,7,13,11,2,qg_iron);
    qg_pipe(p,35,-15,10,0,1,engine_surface(e,0x3c96ad,38,0,310,650));
    // Fluted diopter and windage wheels. Keep the centre of the optic clear.
    i=0;
    while i<32 {
        let a=i*11250;
        let notch=qg_turn(qg_block(p,0,35,4,1,2,4,0,qg_iron),0,0,a);
        if !qg_place(e,notch,-fixed3_sin(a)*145/10000,35000+fixed3_cos(a)*145/10000,4000) {qg_ok=0;}
        i=i+1;
    }
    qg_block(p,0,49,-7,11,4,12,1,qg_dark);
    qg_pin(p,-14,35,-9,7,qg_dark);qg_pin(p,-16,35,-9,6,qg_iron);
    qg_pin(p,-17,35,-9,4,qg_dark);
    qg_turn(qg_block(p,-18,35,-9,1,1,6,0,qg_edge),-22000,0,0);
    i=0;
    while i<12 {
        let a=i*30000;
        let tooth=qg_turn(qg_block(p,-16,35,-9,2,2,1,0,qg_dark),a,0,0);
        if !qg_place(e,tooth,-16000,35000+fixed3_cos(a)*6/1000,-9000+fixed3_sin(a)*6/1000) {qg_ok=0;}
        i=i+1;
    }
    qg_block(p,-12,6,-3,3,9,38,1,qg_sand);
    qg_block(p,-13,6,-3,3,6,32,1,qg_dark);
    qg_block(p,-14,6,6,2,4,9,0,qg_iron);
    qg_block(p,-15,6,9,1,3,2,0,qg_brass);
    qg_block(p,-14,6,-7,2,1,13,0,qg_edge);
    qg_screw(p,-12,-4,25);qg_screw(p,-12,-2,-27);
    qg_turn(qg_block(p,-14,-4,17,4,4,15,1,qg_iron),20000,0,0);
    qg_block(p,0,6,-118,9,14,7,1,qg_dark);
    qg_turn(qg_block(p,0,14,-122,5,20,5,1,qg_iron),-27000,0,0);
    qg_block(p,0,12,-128,5,21,5,1,qg_iron);
    qg_block(p,0,22,-127,10,4,5,1,qg_dark);
    qg_block(p,0,25,-127,2,5,2,0,qg_dark);
    return 1;
}
// The ripstop bunches up against the wrist strap. Offset the folds
// around the forearm and derive the normals from the same profile.
fn qg_fold(angle,row) {
    let phase=row*74000+fixed3_sin(2*angle+row*5000)/11;
    return 24100+row*265+fixed3_sin(phase)/510+fixed3_cos(3*angle-row*25000)/990;
}
fn qg_sleeve(e) {
    let bytes=24*20*6*32;let buf=engine_buffer(bytes);if !buf {return 0;}
    let i=0;
    while i<24*20*6 {
        let k=i%6;let j=i/6%24+(k==1 || k==2 || k==4);
        let row=i/144+(k==2 || k==4 || k==5);
        let a=j*15000+134000;let c=fixed3_cos(a);let s=fixed3_sin(a);
        let r=qg_fold(a,row);let slope=qg_fold(a,row+1)-qg_fold(a,row-1);
        let p=buf+32*i;
        render_float(p,c*r/1000000,1000000);render_float(p+4,-28-5*row,1000);
        render_float(p+8,s*r/1000000,1000000);
        render_float(p+12,c,1000000);render_float(p+16,slope,10000);render_float(p+20,s,1000000);
        render_float(p+24,j,24);render_float(p+28,row,20);i=i+1;
    }
    let id=engine_mesh(e,buf,i);engine_buffer_free(buf,bytes);return id;
}
fn qg_arm(e,g,right,jacket,cloth) {
    let cuff=engine_pbr(e,0x344347,0,930,0,95,qg_weave);
    let leather=engine_pbr(e,0x383531,0,740,25,100,qg_hide);
    let pad=engine_pbr(e,0x786146,0,690,30,80,qg_hide);
    let seam=engine_pbr(e,0xa48d6d,0,840,0,60,qg_hide);
    // The wrist and sleeve move with the palm when changing magazines.
    let sleeve=qg_group(g,0,-18,5);
    if right {qg_turn(sleeve,-29000,0,33000);}
    else {qg_turn(sleeve,-37500,0,-40000);}
    qg_part(sleeve,cloth,jacket,0,0,0);
    qg_part(sleeve,engine_drum(e,27,0,9,3,24),cuff,0,-30,0);
    qg_part(sleeve,engine_drum(e,24,0,14,3,24),jacket,0,-21,0);
    qg_part(sleeve,engine_drum(e,24,0,3,1,24),cuff,0,-17,0);
    qg_part(sleeve,engine_drum(e,22,0,14,3,24),leather,0,-9,0);
    qg_part(sleeve,engine_drum(e,22,0,4,1,24),pad,0,-5,0);
    let clasp=qg_turn(qg_group(sleeve,0,-10,0),0,-41000,0);
    qg_block(clasp,0,0,20,24,11,6,2,pad);
    qg_block(clasp,0,0,23,19,8,2,0,leather);
    qg_block(clasp,0,0,24,14,5,3,1,seam);
    qg_block(clasp,0,0,25,10,3,3,1,leather);
    qg_block(g,0,-4,0,24,34,33,8,leather);
    qg_block(g,0,-7,15,20,20,5,2,pad);
    qg_block(g,0,-10,18,10,2,1,0,seam);
    let i=0;
    while i<4 {
        if right {
            qg_block(g,-11,6-i*7,-8,26,8,12,3,leather);
            qg_block(g,-22,6-i*7,-3,9,7,12,3,pad);
        }else {
            qg_block(g,13,-8,12-i*8,32,12,9,4,leather);
            qg_block(g,28,-1,12-i*8,11,18,9,4,pad);
            let knuckle=qg_turn(qg_group(g,-9,2-(i-1)*(i-1),12-i*8),0,0,12000-i*5000);
            qg_block(knuckle,0,0,0,10,15,8,3,pad);
            qg_block(knuckle,-2,3,0,8,7,7,3,leather);
        }
        i=i+1;
    }
    if right {qg_turn(qg_block(g,-10,8,10,25,10,11,4,pad),0,0,19000);}
    else {
        let thumb=qg_turn(qg_group(g,-1,11,3),26000,0,0);
        qg_part(thumb,engine_rounded_box(e,14,16,30,6,2),pad,0,0,0);
        qg_part(thumb,engine_rounded_box(e,13,14,17,6,2),leather,0,1,-13);
        qg_block(thumb,-4,3,0,9,10,18,4,leather);
        qg_block(thumb,-5,3,1,8,8,14,3,pad);
        qg_block(thumb,-8,3,1,2,2,10,0,seam);
    }
    return 1;
}
fn qg_flash(e) {
    let hot=engine_pbr(e,0xffdb74,0,900,0,6300,0);
    let fire=engine_pbr(e,0xff6a11,0,900,0,3400,0);
    let p=qg_group(qg_mount,0,0,-167);
    qg_part(p,engine_sphere(e,9,12),hot,0,0,-4);
    let profile=engine_buffer(48);if !profile {qg_ok=0;return 0;}
    store64(profile,0);store64(profile+8,0);
    store64(profile+16,5);store64(profile+24,6);
    store64(profile+32,0);store64(profile+40,26);
    let ray=engine_lathe(e,profile,3,6);engine_buffer_free(profile,48);
    let i=0;
    while i<7 {
        let arm=qg_group(p,0,0,-3);qg_turn(arm,0,0,360000*i/7);
        let spoke=qg_turn(qg_part(arm,ray,fire,0,0,0),-30000,0,0);
        engine_scale(e,spoke,720+(i*317)%560);
        let core=qg_turn(qg_part(arm,ray,hot,0,1,2),-30000,0,0);
        engine_scale(e,core,590+(i*179)%280);
        i=i+1;
    }
    return p;
}
fn quay_guns(e,eye) {
    qg_scene=e;qg_ok=1;
    qg_last_weapon= -1;qg_last_reload= -1;
    if !qg_finishes(e) {return 0;}
    qg_iron=engine_maps(e,engine_pbr(e,0x626568,665,400,140,68,qg_steel),qg_relief,0);
    qg_edge=engine_pbr(e,0xa3a5a2,785,340,90,40,qg_steel);
    qg_dark=engine_maps(e,engine_pbr(e,0x353a3e,510,480,100,70,qg_steel),qg_relief,0);
    qg_rubber=engine_pbr(e,0x373a38,75,825,0,85,qg_hide);
    qg_sand=engine_pbr(e,0xc0a37b,150,615,45,70,qg_steel);
    qg_brass=engine_pbr(e,0xf0af45,480,455,60,190,0);
    qg_signal=engine_pbr(e,0xff7c14,0,850,0,1450,0);
    qg_mount=qg_group(eye,0,0,0);
    qg_ak=qg_group(qg_mount,0,0,0);qg_m4=qg_group(qg_mount,0,0,0);
    qg_walnut(e,qg_ak);qg_carbine(e,qg_m4);
    qg_hand=qg_group(qg_mount,0,0,0);
    let fabric=engine_pbr(e,0x647474,0,915,0,100,qg_weave);
    let cloth=qg_sleeve(e);
    qg_arm(e,qg_hand,0,fabric,cloth);qg_arm(e,qg_group(qg_mount,12,-27,17),1,fabric,cloth);
    qg_flame=qg_flash(e);
    return qg_ok && quay_weapon_pose(e,0,0,0,0,0,0);
}
fn quay_weapon_visible(e,visible) {
    if e!=qg_scene || !qg_ok {return 0;}
    return engine_flags(e,qg_mount,ENGINE_HIDDEN*(!visible));
}
// A millimetre at this distance spans several pixels. Carry the remainder
// through the viewmodel hierarchy instead of snapping each piece separately.
fn qg_place(e,id,x,y,z) {
    let a=(x+500-1000*(x<0))/1000;
    let b=(y+500-1000*(y<0))/1000;
    let c=(z+500-1000*(z<0))/1000;
    return engine_position(e,id,a,b,c) && engine_submm_offset(e,id,x-a*1000,y-b*1000,z-c*1000);
}
fn qg_ease(t,start,length) {
    let u=render__limit((t-start)*1000/length,0,1000);
    return u*u*(3000-2*u)/1000000;
}
fn quay_weapon_pose(e,weapon,kick,reload,bob,aim,flash) {
    if e!=qg_scene || !qg_ok || weapon<0 || weapon>1 {return 0;}
    engine_flags(e,qg_flame,ENGINE_HIDDEN*(!flash));
    // Ease to a stop before changing direction at the grip and magazine well.
    let phase=reload;if phase>500 {phase=1000-phase;}
    let tilt=qg_ease(phase,0,440);
    if weapon!=qg_last_weapon || reload!=qg_last_reload {
        engine_flags(e,qg_ak,ENGINE_HIDDEN*weapon);engine_flags(e,qg_m4,ENGINE_HIDDEN*(1-weapon));
        let grab=qg_ease(phase,35,200);let drop=qg_ease(phase,220,280);
        let mag=qg_banana;if weapon {mag=qg_boxmag;}
        if !qg_place(e,mag,0,-12000-drop*55,-30000-drop*9) ||
           !qg_place(e,qg_hand,-17000,-12000-grab*24-drop*55,-78000+grab*49-drop*9) {return 0;}
        qg_turn(qg_hand,0,0,-24*grab);
        qg_last_weapon=weapon;qg_last_reload=reload;
    }
    let hip=1000-aim;
    let sway=fixed3_sin(bob)*hip/400000;
    let bounce=fixed3_sin(bob*2)*hip/500000;
    let x=68*hip+sway-20*tilt;
    // Leave the tip of the iron sight just below the point of impact.
    let y= -46000+(22-weapon*11)*aim+bounce+10*tilt+kick*4;
    let z= -122000-aim*39+kick*11-tilt*13;
    if !qg_place(e,qg_mount,x,y,z) {return 0;}
    qg_turn(qg_mount,hip*4+kick*6+tilt*5,hip*11+tilt*16,-hip*6-tilt*54+kick*2);
    return qg_ok;
}
