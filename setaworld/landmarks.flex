// Modelled from design/buildings.png. Close-range signs, canopies,
// balconies, service islands and dock doors are real world-space parts.
import "streets.flex";

global landmark_atlas=0;
global hotel_mint=0;
global deco_red=0;
global cream=0;
global brass_trim=0;
global market_stripes=0;
global safety_stripes=0;

fn banded_surface(a,b,diagonal) {
    let buf=engine_buffer(64*64*4);let y=0;
    while y<64 {
        let x=0;
        while x<64 {
            let v=a;if (x+y*diagonal)%64>31 {v=b;}
            let p=buf+(y*64+x)*4;
            store8(p,v>>16);store8(p+1,(v>>8)&255);store8(p+2,v&255);store8(p+3,255);
            x=x+1;
        }
        y=y+1;
    }
    let id=engine_texture(world,buf,64,64);engine_buffer_free(buf,64*64*4);
    return engine_wrap(world,engine_pbr(world,0xffffff,0,715,0,0,id),ENGINE_REPEAT,ENGINE_REPEAT);
}
fn landmark_materials() {
    landmark_atlas=tex(10,0xfdfbf7,611,0,0);
    hotel_mint=mat(0x71a497,130,591);deco_red=paint(0xce5028);
    cream=light_mat(0xffedc1,768);brass_trim=mat(0xbf934e,661,395);
    market_stripes=banded_surface(0xb55236,0xf5ebca,0);
    safety_stripes=banded_surface(0x242522,0xfbc032,1);
    return 1;
}
fn sign_stroke(x,y,u,v,r) {
    let dx=u-x;let dy=v-y;let l=max2(1,length2(dx,dy));
    let a= -dy*r/l;let b=dx*r/l;
    return quad(x+a,y+b,0,x-a,y-b,0,u-a,v-b,0,u+a,v+b,0);
}
fn sol_sign(parent,x,z) {
    let p=group(parent,x,11880,z);rot(p,0,45000,0);
    bevel(p,brass_trim,0,0,0,2390,8810,452,199);
    bevel(p,deco_red,0,0,82,2260,8680,331,157);
    start_mesh();let i=0;
    while i<28 {
        let a=i*360000/28;let b=(i+1)*360000/28;
        sign_stroke(sin1(a)*633/1000,cos1(a),sin1(b)*633/1000,cos1(b),150);
        i=i+1;
    }
    sign_stroke(-524,-1640,-524,-3760,168);sign_stroke(-608,-3592,709,-3592,168);
    sign_stroke(623,3420,414,3680,157);sign_stroke(490,3640,-377,3640,162);
    sign_stroke(-284,3670,-640,3280,156);sign_stroke(-585,3350,-585,2904,158);
    sign_stroke(-641,3010,594,2430,154);sign_stroke(539,2480,539,1970,159);
    sign_stroke(589,2032,307,1685,156);sign_stroke(362,1731,-380,1731,160);
    sign_stroke(-307,1687,-652,2020,151);
    flags(place_mesh(p,cream,0,0,260),ENGINE_NO_SHADOW);
    return p;
}
fn sol_face(parent,x,z,span,yaw) {
    let p=group(parent,x,0,z);rot(p,0,yaw,0);
    box(p,windows,0,2350,-94,span,4690,188);
    start_mesh();let n=max2(1,(span+4800)/10500);let i=0;
    while i<n {
        let a=i*span/n-span/2;let b=(i+1)*span/n-span/2;
        uv_quad(a,15520,0,a,4720,0,b,4720,0,b,15520,0,4,3,496,497);
        uv_quad(a,19120,0,a,15520,0,b,15520,0,b,19120,0,4,329,496,497);i=i+1;
    }
    place_mesh(p,landmark_atlas,0,0,0);
    let s= -1;
    while s<=1 {
        box(p,stone,s*(span/2-485),9900,173,958,19800,432);
        box(p,hotel_mint,s*(span/2-485),10050,424,543,20100,188);
        box(p,border,s*(span/2-485),10170,509,144,20340,114);
        s=s+2;
    }
    box(p,border,0,4620,144,span,402,533);
    box(p,hotel_mint,0,19180,169,span,227,421);
    box(p,border,0,19540,169,span+310,471,627);
    i= -span/2+2990;
    while i<span/2-1300 {box(p,brass_trim,i,2220,81,120,4450,275);i=i+3180;}
    front_tile(p,landmark_atlas,0,124,255,4880,4460,504,4,996,496);
    return p;
}
fn hotel_corner(p) {
    cylinder(p,windows,0,9580,0,4790,19160,44);
    cylinder(p,stone,0,19410,0,5490,636,44);
    let j=0;
    while j<4 {
        let y=4670+3600*j;
        cylinder(p,hotel_mint,0,y,0,5540,489,48);
        cylinder(p,border,0,y+272,0,5550,119,48);
        let k=0;
        while k<2 {
            shape(p,engine_drum(world,5440,5360,85,0,48),steel,0,y+563+396*k,0);
            k=k+1;
        }
        j=j+1;
    }
    let i=0;
    while i<=12 {
        let a=i*7500;let u=sin1(a);let v=cos1(a);
        box(p,brass_trim,u*4780/1000,9490,v*4780/1000,105,18980,105);
        j=0;
        while j<4 {
            box(p,steel,u*5410/1000,5320+j*3600,v*5410/1000,62,675,62);j=j+1;
        }
        i=i+1;
    }
    // Radial stripes on the curved canopy. The front rim is a rolled lip.
    let stripe=0;
    while stripe<2 {
        start_mesh();i=stripe;
        while i<22 {
            let a=i*4100;let b=(i+1)*4100;
            let x=sin1(a);let z=cos1(a);let u=sin1(b);let v=cos1(b);
            quad(x*4650/1000,4400,z*4650/1000,x*7,3740,z*7,u*7,3740,v*7,u*4650/1000,4400,v*4650/1000);
            quad(x*7,3740,z*7,x*7,3320,z*7,u*7,3320,v*7,u*7,3740,v*7);i=i+2;
        }
        let m=hotel_mint;if stripe {m=border;}
        place_mesh(p,m,0,0,0);stripe=stripe+1;
    }
    let door=group(p,3420,0,3420);rot(door,0,45000,0);
    front_tile(door,landmark_atlas,0,125,94,4200,3660,504,4,996,496);
    sol_sign(p,4270,4270);return 1;
}
fn sol_hotel(x,z,w,d) {
    let p=group(0,x,0,z);let a=w/2;let b=d/2;let r=4760;
    solid(x,z-r/2,w,d-r,19750);solid(x-r/2,z,w-r,d,19750);
    solid(x+a-r,z+b-r,r*16/10,r*16/10,19750);
    sol_face(p,-r/2,b,w-r,0);sol_face(p,a,-r/2,d-r,90000);
    sol_face(p,0,-b,w,180000);sol_face(p,-a,0,d,-90000);
    box(p,roof,0,19150,-r/2,w,246,d-r);box(p,roof,-r/2,19150,0,w-r,246,d);
    hotel_corner(group(p,a-r,0,b-r));
    let g=lod(group(p,0,0,0),x,z,102000);
    let side= -1;
    while side<=1 {
        let u=side*7650-2080;
        cylinder(g,stone,u,539,b+1010,541,858,14);
        cylinder(g,leaf_dark,u,1120,b+1010,471,508,12);
        solid(x+u,z+b+1010,1020,1020,1370);side=side+2;
    }
    return p;
}
fn market_canopy(p,w,y,z) {
    let span=min2(w,17500);
    start_mesh();let a= -span/2;let b=span/2;
    uv_quad(a,0,0,a,-570,1510,b,-570,1510,b,0,0,0,0,span*1000/729,1000);
    uv_quad(a,-570,1510,a,-820,1510,b,-820,1510,b,-570,1510,0,0,span*1000/729,1000);
    place_mesh(p,market_stripes,0,y,z);
    box(p,steel,0,y-572,z+1500,span,64,62);return 1;
}
fn hazard_post(p,x,y,z,w,h) {
    box(p,steel,x,y+h/2,z,w,h,w);
    let i=0;
    while i<4 {
        let g=group(p,x,y,z);rot(g,0,i*90000,0);
        front_tile(g,safety_stripes,0,0,w/2+4,w,h,0,0,1000,h*1000/w);i=i+1;
    }
    return 1;
}
fn service_sign(p,x,z) {
    let g=lod(group(p,-16800,120,12600),x,z,119000);
    solid(x-16800,z+12600,788,788,7590);
    cylinder(g,steel,0,3130,0,144,6224,12);
    bevel(g,stone,0,5980,0,2340,4060,454,224);
    bevel(g,pump_blue,0,5980,0,2090,3810,521,240);
    box(g,yellow,0,6420,0,2130,597,534);
    box(g,white,0,5150,0,1100,335,556);box(g,white,0,5150,0,335,1120,556);
    let i= -1;
    while i<=1 {
        let u=i*7100;
        hazard_post(g,16800+u,0,-8220,278,1230);
        hazard_post(g,16800+u,0,-17000,278,1230);
        box(g,lamp,16800+u,4890,-12600,3870,57,478);i=i+2;
    }
    return g;
}
// Clerestory sheds span the freight yard. Only one shutter has the
// stencilled 07 near the case. The other bays use plain rolling steel.
fn shed_elevation(p,span,number) {
    let n=max2(1,span/9200);let i=0;start_mesh();
    while i<n {
        let a=i*span/n-span/2;let b=(i+1)*span/n-span/2;
        uv_quad(a,9770,30,a,0,30,b,0,30,b,9770,30,4,503,495,997);
        i=i+1;
    }
    place_mesh(p,landmark_atlas,0,0,0);
    box(p,steel,0,484,83,span,986,134);
    box(p,polished,0,9650,108,span+310,245,276);
    if number<0 {return p;}
    i=0;
    while i<n {
        let x=(2*i+1)*span/(2*n)-span/2;
        let door=group(p,x,0,160);
        box(door,steel,0,3240,60,7430,6480,216);
        let u=657;if number && i==n-1 {u=996;}
        front_tile(door,landmark_atlas,0,0,182,6660,6010,505,508,u,992);
        box(door,rubber,0,6080,366,7490,202,627);
        box(door,steel,0,6620,319,2040,292,598);
        box(door,lamp,0,6540,636,1710,97,96);
        hazard_post(door,-3710,0,277,328,1860);
        hazard_post(door,3710,0,277,328,1860);i=i+1;
    }
    return p;
}
fn customs_shed(x,z,w,d,front,number) {
    let p=group(0,x,0,z);if front<0 {rot(p,0,180000,0);}
    solid(x,z,w,d,9990);
    lod(box(p,concrete,0,4850,0,w-90,9700,d-90),x,z,-92000);
    lod(box(p,roof,0,9800,0,w+420,249,d+531),x,z,-93000);
    let g=lod(group(p,0,0,0),x,z,215000);
    shed_elevation(group(g,0,0,d/2),w,number);
    shed_elevation(rot(group(g,0,0,-d/2),0,180000,0),w,-1);
    let s= -1;
    while s<=1 {
        shed_elevation(rot(group(g,s*w/2,0,0),0,s*90000,0),d,-1);
        box(g,steel,s*(w/2-269),4750,d/2+193,231,9520,340);
        box(g,steel,s*(w/2-269),4750,-d/2-193,231,9520,340);
        s=s+2;
    }
    return p;
}
fn fruit_stand(p,x,z) {
    let tray=group(p,x,100,z);
    box(tray,bench_wood,0,366,0,1540,735,751);
    let j=0;
    while j<3 {
        box(tray,awning,0,192+205*j,387,1560,120,54);j=j+1;
    }
    let top=rot(group(tray,0,836,0),18900,0,0);
    box(top,stone,0,0,0,1570,154,904);
    let fruit=engine_sphere(world,78,6);
    let i=0;
    while i<10 {
        let colour=deco_red;if i>=3 {colour=yellow;}if i>=6 {colour=leaf_dark;}
        j=0;
        while j<4 {
            flags(shape(top,fruit,colour,-670+i*148,141+mix_seed(i,j)%35,-296+j*164),ENGINE_NO_SHADOW);
            j=j+1;
        }
        i=i+1;
    }
    return tray;
}
