// Port Seta cast design. The atlas panels bend around the same anatomical
// sections as the head and jacket meshes. Feet, hands and garments move
// with their own joints. Sheet 01 is in design/characters.png.
import "traffic.flex";

global face_mat=0;
global coat_mat=0;
global panel_profile=0;
global panel_rows=0;

fn row(y,w,d,z) {
    let p=panel_profile+panel_rows*32;
    put(p,0,y);put(p,1,w);put(p,2,d);put(p,3,z);
    panel_rows=panel_rows+1;return 0;
}
fn cloth_point(style,head,i,j) {
    let a=panel_profile+j*32;
    let y=get(a,0);let w=get(a,1);let d=get(a,2);
    let arc=82500;
    let top=72;let height=204;let side= -1;
    if !head {arc=81200;top=523;height=490;if style==0 {side=1;}}
    let angle=(i-8)*arc/8;let u=sin1(angle);let v=cos1(angle);
    let x=side*u*w/1000;let z=get(a,3)+side*v*d/1000;
    let ny=0;
    if head {
        // The narrow bridge and cheeks give the profile a relief beyond
        // the general ellipsoid. Eyelids stay recessed below the brow.
        let nose=clamp(23-abs1(y+33)/2,0,23);
        z=z-nose*max2(0,39-abs1(x))/39;
        if y< -67 {ny= -200;}
        if y>36 {ny=169;}
    }else if y>429 {ny=242;}
    let s=style%2*500+7+i*486/16;
    let t=style/2*500+5+clamp((top-y)*490/height,0,490);
    return vertex(x,y,z,side*u,ny,side*v,s,t);
}
fn tailored_panel(style,head) {
    start_mesh();let j=0;
    while j<panel_rows-1 {
        let i=0;
        while i<16 {
            cloth_point(style,head,i,j+1);cloth_point(style,head,i,j);cloth_point(style,head,i+1,j);
            cloth_point(style,head,i,j+1);cloth_point(style,head,i+1,j);cloth_point(style,head,i+1,j+1);
            i=i+1;
        }
        j=j+1;
    }
    return end_mesh();
}
fn wardrobe_init() {
    face_mat=tex(12,0xfffcf4,743,0,0);coat_mat=tex(11,0xfefefa,840,0,0);
    panel_profile=engine_buffer(512);panel_rows=0;
    row(-128,50,62,-58);row(-103,76,85,-34);row(-73,88,96,-22);row(-48,93,103,-22);
    row(-33,98,112,-12);row(5,98,115,-9);row(36,101,118,-6);row(72,99,111,-4);
    let i=0;
    while i<4 {put(person_shapes,8+i,tailored_panel(i,1));i=i+1;}
    panel_rows=0;
    row(27,173,131,8);row(62,191,140,8);row(121,185,138,3);row(188,186,132,0);
    row(206,175,129,-4);row(246,186,140,-5);row(370,210,159,-11);
    row(442,214,148,-9);row(484,184,127,-16);row(522,116,99,-20);
    i=0;
    while i<4 {put(person_shapes,12+i,tailored_panel(i,0));i=i+1;}
    engine_buffer_free(panel_profile,512);panel_profile=0;return 1;
}
fn cast_detail(p,head,hips,kind,index,coat,hair) {
    let style=0;if kind==2 {style=1;}if kind==3 {style=2;}
    let tote=kind==1 && index%5==4;
    if kind==1 {style=index%4;if tote {style=3;}}
    let f=person_part(head,8+style,face_mat,0,0,0);
    if kind==1 && index%3==1 {engine_tint(world,f,0xb39486);}
    if kind!=1 || tote {person_part(p,12+style,coat_mat,0,63,0);}
    let s= -1;
    while s<=1 {
        if style>=2 {rot(person_part(head,16,hair,s*91,0,19),0,0,-s*5700);}
        if !kind {
            rot(box(p,ivory,s*160,526,79,16,123,17),19000,0,s*48500);
            box(hips,denim,95*s,-58,113,139,145,24);
            box(hips,thread,95*s,-14,127,116,6,6);
        }
        if kind>=2 {
            bevel(hips,grips,s*187,49,9,80,113,101,13);
            box(p,deep,s*147,443,101,77,234,52);
        }
        s=s+2;
    }
    if !kind {
        // A short strap follows the front of the jacket to the hip pouch.
        rot(box(p,grips,-28,346,-170,61,499,22),0,0,37400);
        rot(box(p,polished,-62,413,-188,76,43,15),0,0,37400);
        rot(box(p,grips,-62,413,-198,60,24,7),0,0,37400);
        rot(bevel(p,leather,131,184,-163,262,151,108,32),0,12900,26200);
        rot(box(p,thread,127,197,-225,213,6,10),0,12900,26200);
        bevel(p,deep,0,551,39,299,84,135,37);
        bevel(p,jacket,0,571,42,289,72,128,33);
        box(p,ivory,0,317,-159,15,382,14);
        box(head,ochre,0,72,125,64,15,5);
    }
    if style>=2 {
        person_part(head,17,hair,0,76,112);
        if tote {
            box(p,ivory,237,254,-24,24,451,49);
            bevel(p,ivory,267,57,-38,116,324,268,22);
            box(p,jacket,328,21,-40,9,27,246);box(p,jacket,328,-21,-40,9,19,246);
        }
    }
    return 1;
}
