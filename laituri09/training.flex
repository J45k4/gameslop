// The three paper faces are 5, 10 and 15 m from the centre of the firing line.
// Simulation stores world-space impacts. Only the renderer owns scene handles.
import "arena.flex";
import "aim.flex";
import "yard.flex";

global Q_RANGE_MARKS=512;
global Q_RANGE_BULL=120;
global q_bulls=0;
global q_range_points=0;
global q_range_count=0;
global q_range_nodes=0;
global q_range_drawn=0;
global q_range_clear_pending=0;
global q_range_mesh=0;
global q_range_ink=0;

fn q_range_x(i) {if !i {return -1920;}if i==1 {return 0;}return 6000;}
fn q_range_z(i) {if !i {return 4383;}if i==1 {return -1000;}return -4748;}
fn q_range_reset() {
    if !q_range_points {q_range_points=alloc(Q_RANGE_MARKS*24);}
    h_assert(q_range_points>0,"target marks");
    q_bulls=0;q_range_count=0;q_range_clear_pending=1;return 1;
}
fn q_range_shot(dx,dy,dz,limit) {
    if dz>=0 {return limit;}
    let i=0;
    while i<3 {
        let z=q_range_z(i);let d=(q_pz-z)*1000000/(-dz);
        if d>=limit {return limit;}
        let x=q_px+dx*d/1000000;let y=q_py+dy*d/1000000;
        let u=x-q_range_x(i);let v=y-1620;
        if d>0 && render__abs(u)<=800 && render__abs(v)<=1000 {
            en_vec(q_range_points+24*(q_range_count%Q_RANGE_MARKS),x,y,z);
            q_range_count=q_range_count+1;
            if u*u+v*v<=Q_RANGE_BULL*Q_RANGE_BULL {q_bulls=q_bulls+1;}
            return d;
        }
        i=i+1;
    }
    return limit;
}

// Reuse a bounded pool of paper tears. No per-frame work on old holes.
fn q_range_pose(e) {
    if q_range_clear_pending {
        let i=0;
        while i<en_min(q_range_drawn,Q_RANGE_MARKS) {
            if !engine_flags(e,load64(q_range_nodes+8*i),ENGINE_HIDDEN|ENGINE_NO_SHADOW) {return 0;}
            i=i+1;
        }
        q_range_drawn=0;q_range_clear_pending=0;
    }
    while q_range_drawn<q_range_count {
        let slot=q_range_drawn%Q_RANGE_MARKS;
        let point=q_range_points+24*slot;let entry=q_range_nodes+8*slot;
        let id=load64(entry);
        if !id {
            id=engine_add(e,0,q_range_mesh,q_range_ink);
            if !id || !engine_rotation(e,id,90000,0,0) {return 0;}
            store64(entry,id);
        }
        if !engine_flags(e,id,ENGINE_NO_SHADOW) ||
           !engine_position(e,id,load64(point),load64(point+8),load64(point+16)+3) {return 0;}
        q_range_drawn=q_range_drawn+1;
    }
    return 1;
}

// White stock, printed rings at 120 mm intervals and a red centre.
fn q_range_paper(e) {
    let data=engine_buffer(400*500*4);if !data {return 0;}
    let i=0;
    while i<400*500 {
        let u=render__abs(i%400-200);let v=render__abs(i/400-250);
        let r=fixed3_root(u*u+v*v);let c=0xefe9d8;
        if r<=90 {c=0x182833;}
        if r<=Q_RANGE_BULL/4 {c=0xf84a28;}
        if r<=180 && r%30<3 {
            c=0x253847;if r<=90 {c=0xf9eed7;}
        }
        if r<=5 {c=0xffeed1;}
        if u>176 && v>227 && (u<181 || v<232) {c=0x182833;}
        if u<4 && v>180 && v<209 || v<4 && u>180 && u<197 {c=0x182833;}
        if v>216 && v<224 && u<120 && u%30<6 {c=0x5b6468;}
        qy_pixel(data+i*4,c,(qy_hash(u,v)-128)/16);i=i+1;
    }
    let t=engine_texture(e,data,400,500);engine_buffer_free(data,400*500*4);
    if !t {return 0;}
    return engine_pbr(e,0xffffff,0,945,0,470,t);
}
fn q_range_sign(e,lane) {
    let data=engine_buffer(256*64*4);if !data {return 0;}
    let i=0;
    while i<256*64 {
        let x=i%256;let y=63-i/256;let c=0x172535;
        if x<8 || x>247 {c=0xffb837;}
        if y>=8 && y<56 {
            let u=x-86;let v=y-8;if !lane {u=x-68;}
            let one=lane && ((u>= -24 && u< -13) || (u>= -36 && u< -24 && v>= -u-24 && v< -u-13));
            let digit=0;
            if u>=0 && u<42 {
                if lane==1 {digit=qy_id_digit(u*100/42,v*150/48,0);}
                else {
                    digit=v<9 || (v>=19 && v<28) || v>=39 || (v<25 && u<10) || (v>=25 && u>=32);
                }
            }
            let t=render__abs(u-91);
            let m=t<29 && (t>=18 || (v<34 && render__abs(19-t-v*2/3)<7));
            if one || digit || m {c=0xffd583;}
        }
        qy_pixel(data+i*4,c,0);i=i+1;
    }
    let t=engine_texture(e,data,256,64);engine_buffer_free(data,256*64*4);
    if !t {return 0;}
    return engine_pbr(e,0xffffff,0,750,0,900,t);
}
fn q_range_mark(e) {
    let data=engine_buffer(32*32*4);if !data {return 0;}
    let i=0;
    while i<1024 {
        let x=i%32-16;let y=i/32-16;let r=x*x+y*y;
        let noise=qy_hash(x+16,y+16);let c=0xf6ff56;
        if r<69+noise/10 {c=0x0c1416;}
        let p=data+i*4;qy_pixel(p,c,0);
        if r>139+noise/3 {store8(p+3,0);}
        i=i+1;
    }
    let t=engine_texture(e,data,32,32);engine_buffer_free(data,32*32*4);
    if !t {return 0;}
    return engine_cutout(e,engine_pbr(e,0xffffff,0,990,0,960,t),96);
}
fn q_range_target(e,lane,paper) {
    let x=q_range_x(lane);let z=q_range_z(lane);
    let g=qa_frame_at(e,x,z,0);
    // The backing stops rounds that clip the frame on the way to a farther lane.
    quay_wall(x,z-85,870,65,2690);
    qa_box(e,g,qa_dusk,0,1620,-85,1740,2140,130);
    qa_box(e,g,paper,0,1620,-10,1600,2000,20);
    qa_box(e,g,q_range_sign(e,lane),0,2950,-51,1420,390,75);
    let s= -1;
    while s<=1 {
        qa_box(e,g,qa_frame,s*715,1420,-155,92,2840,120);
        qa_box(e,g,qa_slate,s*715,62,-100,275,124,950);
        qa_box(e,g,qa_gold,s*835,1620,-8,39,2010,16);
        qa_box(e,g,qa_slate,s*421,2700,-82,72,370,70);
        qa_box(e,g,qa_mist,s*615,2648,-5,164,45,24);
        s=s+2;
    }
    qa_box(e,g,qa_slate,0,416,-92,1490,110,110);
    qa_box(e,g,qa_led,0,2668,-16,892,30,62);
    return qa_ok;
}
fn q_range_bench(e) {
    qa_box(e,0,qa_dusk,0,360,6420,18000,720,240);
    qa_box(e,0,qa_slate,0,780,6420,18000,120,520);
    qa_box(e,0,qa_gold,0,768,6680,18000,42,12);
    quay_wall(0,6420,9000,260,840);
    let mat=engine_rounded_box(e,1680,24,425,10,1);
    let bolt=engine_drum(e,26,0,16,2,6);
    let i= -4;
    while i<=4 {
        let x=1930*i;
        qa_piece(e,0,qa_frame,mat,x,850,6420);
        qa_box(e,0,qa_frame,x+965,477,6570,125,690,156);
        qa_box(e,0,qa_frame,x+965,778,6690,190,124,25);
        engine_rotation(e,qa_piece(e,0,qa_mist,bolt,x+965,778,6706),90000,0,0);
        let j= -2;
        while j<=2 {
            qa_box(e,0,qa_slate,x,863,6420+62*j,1575,3,13);j=j+1;
        }
        i=i+1;
    }
    return qa_ok;
}
fn quay_range(e) {
    if !qa_hall(e) {return 0;}
    qa_gate(e,1,qa_teal,qa_ice);
    // Angled steel baffles behind the targets and a continuous firing bench.
    qa_box(e,0,qa_dusk,0,3100,-11600,18000,6500,260);
    let i=0;
    while i<12 {
        let b=qa_box(e,0,qa_frame,0,245+500*i,-11180,18000,580,105);
        engine_rotation(e,b,31000,0,0);i=i+1;
    }
    qa_box(e,0,qa_slate,0,3700,-10900,18000,680,200);
    qa_box(e,0,qa_gold,0,3370,-10790,18000,58,40);
    q_range_bench(e);
    let floor=qmat_floor(e,0xa0b2bd,820,1,1);
    let tile=engine_box(e,2240,70,2490);
    i=0;
    while i<80 {
        qa_piece(e,0,floor,tile,(2*(i%8)-7)*1125,-35,10250-(i/8)*2500);i=i+1;
    }
    let paper=q_range_paper(e);
    i=0;while i<3 {
        q_range_target(e,i,paper);
        qa_box(e,0,qa_mist,q_range_x(i),2,(6300+q_range_z(i))/2,55,4,6300-q_range_z(i));
        i=i+1;
    }
    qa_box(e,0,qa_gold,0,2,9000,18000,4,88);
    if !q_range_nodes {q_range_nodes=alloc(8*Q_RANGE_MARKS);}
    if q_range_nodes<=0 {return 0;}
    gui__zero(q_range_nodes,8*Q_RANGE_MARKS);q_range_drawn=0;
    q_range_mesh=engine_plane(e,88,88,1,1);q_range_ink=q_range_mark(e);
    return qa_ok && q_range_mesh && q_range_ink;
}
