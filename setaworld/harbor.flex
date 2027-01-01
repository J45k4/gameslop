// The outer coast, two road bridges and the industrial island.
import "skyline.flex";

global wave_material=0;
global water_normal=0;
global swell=0;
global sea_boats=0;
global pier_steel=0;
global cable=0;
global cable_white=0;
global cargo_gray=0;
global cargo_red=0;
global cargo_green=0;
global cargo_gold=0;
global crate_metal=0;
global case_node=0;

fn seascape_init() {
    pier_steel=mat(0x465d65,480,490);cable=mat(0xb56342,430,490);
    cable_white=mat(0xebe0c2,320,520);cargo_gray=mat(0x929e9f,320,550);
    cargo_red=mat(0xa34b35,330,610);cargo_green=mat(0x38736d,480,530);
    cargo_gold=mat(0xe4aa51,360,575);crate_metal=mat(0x32424b,735,490);
    let p=engine_buffer(256*256*4);let colour=engine_buffer(256*256*4);let y=0;
    while y<256 {
        let x=0;
        while x<256 {
            let dst=p+4*(y*256+x);
            let u=x*360000/256;let v=y*360000/256;
            let a=sin1(u*3+v*13)+sin1(u*8-v*5)+sin1(u*6+v*26);
            let b=cos1(v*9-u*3)+cos1(u*17+v*4)+sin1(v*8-u*14);
            let n=mix_seed(x,y)%13-6;
            store8(dst,127+a/63+n);store8(dst+1,127+b/49+n);
            store8(dst+2,244);store8(dst+3,255);
            let rgb=colour+4*(y*256+x);
            let crest=clamp(92+a/51+b/82+n*2,30,190);
            store8(rgb,crest/2);store8(rgb+1,crest+34);store8(rgb+2,crest+46);
            store8(rgb+3,255);x=x+1;
        }
        y=y+1;
    }
    water_normal=engine_texture(world,p,256,256);engine_buffer_free(p,256*256*4);
    let map=engine_texture(world,colour,256,256);engine_buffer_free(colour,256*256*4);
    let water=engine_pbr(world,0xa3d1db,235,263,340,0,map);
    wave_material=engine_wrap(world,engine_maps(world,water,water_normal,0),ENGINE_REPEAT,ENGINE_REPEAT);
    return 1;
}
// A patch of wind-driven water follows the viewer on a 16 m grid. Every
// wave and UV coordinate repeats at the grid spacing, so snapping the
// origin does not shift the pattern. Lower the rim into the distant plane.
fn sea_vertex(i,j) {
    let x=i*2000;let z=j*2000;
    let a=(i*2+j)*45000;let b=(j*3-i)*45000;
    let y=(sin1(a)*88+sin1(b)*45)/1000;
    y=y-max2(0,max2(abs1(i),abs1(j))-34)*100;
    let nx= -cos1(a)*69/1000+cos1(b)*17/1000;
    let nz= -cos1(a)*35/1000-cos1(b)*53/1000;
    return vertex(x,y,z,nx,995,nz,(i+40)*125,(j+40)*125);
}
fn wave_patch() {
    start_mesh();let i= -40;
    while i<40 {
        let j= -40;
        while j<40 {
            sea_vertex(i,j);sea_vertex(i,j+1);sea_vertex(i+1,j+1);
            sea_vertex(i,j);sea_vertex(i+1,j+1);sea_vertex(i+1,j);j=j+1;
        }
        i=i+1;
    }
    swell=flags(place_mesh(0,wave_material,0,-3040,0),ENGINE_NO_SHADOW);
    return swell;
}
fn more_water() {
    // At sea level distant geography conceals the outer edge of the disk.
    floor_tile(0,wave_material,-110000,-3250,0,2300000,1950000,16000);
    wave_patch();
    hills();
    // A moored sailboat uses a shallow V hull, two cloth panels and a mast.
    sea_boats=engine_buffer(12*8);let i=0;
    while i<12 {
        let x=335000+mix_seed(i,14)%89000;let z= -242000+i*51300;
        if i>=9 {x= -115000+(i-9)*95400;z=343000+i%2*27100;}
        let p=put(sea_boats,i,group(0,x,-3070,z));
        rot(p,0,i*51400,0);
        let side= -1;
        while side<=1 {
            start_mesh();
            quad(1240*side,799,-1610,674*side,-425,-1610,672*side,-426,3220,1210*side,711,3220);
            tri(1240*side,799,-1610,674*side,-425,-1610,0,897,-5160);
            flags(place_mesh(p,border,0,0,0),ENGINE_NO_SHADOW);side=side+2;
        }
        flags(box(p,cyan,0,658,150,2210,342,5990),ENGINE_NO_SHADOW);
        flags(box(p,white,0,1100,1010,1810,870,2470),ENGINE_NO_SHADOW);
        flags(cylinder(p,white,0,6330,-1170,54,12100,8),ENGINE_NO_SHADOW);
        start_mesh();
        tri(0,11945,-1270,0,1460,-4670,0,1510,-1480);
        tri(0,11750,-1040,32,2370,-986,0,2590,3750);
        flags(place_mesh(p,white,0,0,0),ENGINE_NO_SHADOW);i=i+1;
    }
    return 1;
}
fn sea_pose(ms) {
    if clouds {pos(clouds,cam_x,0,cam_z);}
    let coast=abs1(px)>240000 || abs1(pz)>240000;
    if !economy && coast {
        let x=ms%32000/2;let z=ms%64000/4;
        pos(swell,(px-x)/16000*16000+x,-3040+sin1(ms*34%360000)*26/1000,(pz-z)/16000*16000+z);
        flags(swell,ENGINE_NO_SHADOW);
    }else {visible(swell,0);}
    let i=0;
    while i<12 {
        if i>=9 || px>127000 {rot(get(sea_boats,i),sin1(ms*34%360000+i*12100)*2,i*51400,sin1(ms*71%360000+i*21300)*3);}
        i=i+1;
    }
    if case_node {visible(case_node,mission==3 && stage==2);}
    return 1;
}
fn seawall(x,z,w,along) {
    let p=group(0,x,0,z);if along {rot(p,0,90000,0);}
    flags(box(p,concrete,0,203,0,w,517,457),ENGINE_NO_SHADOW);
    flags(box(p,steel,0,915,0,w,69,76),ENGINE_NO_SHADOW);
    flags(box(p,pier_steel,0,669,0,w,49,58),ENGINE_NO_SHADOW);
    // Geometry for all posts on a stretch is submitted in one draw.
    start_mesh();let i=0;let n=w/2690;
    while i<=n {
        let a= -w/2+i*w/n;
        quad(a-46,915,41,a-46,362,41,a+46,362,41,a+46,915,41);
        quad(a+46,915,-41,a+46,362,-41,a-46,362,-41,a-46,915,-41);
        quad(a+46,915,41,a+46,362,41,a+46,362,-41,a+46,915,-41);
        quad(a-46,915,-41,a-46,362,-41,a-46,362,41,a-46,915,41);
        i=i+1;
    }
    flags(place_mesh(p,steel,0,0,0),ENGINE_NO_SHADOW);return p;
}
fn west_barrier(x,half) {
    seawall(x,0,172800,1);
    let s= -1;
    while s<=1 {seawall(x,s*(105600+half)/2,half-105600,1);s=s+2;}
    return 1;
}
fn bridge(z) {
    let p=group(0,-364500,0,z);
    flags(box(p,concrete,0,-747,0,111000,1440,19800),ENGINE_NO_SHADOW);
    floor_tile(p,asphalt,0,0,0,111000,19200,4100);
    let s= -1;
    while s<=1 {
        flags(box(p,yellow,0,15,134*s,111000,14,119),ENGINE_NO_SHADOW);
        flags(box(p,white,0,15,7980*s,111000,14,158),ENGINE_NO_SHADOW);
        seawall(-364500,z+s*9540,111000,0);
        let j= -1;
        while j<=1 {
            let u=26900*j;let w=s*9880;
            lod(box(p,stone,u,11350,w,2010,27600,1370),-364500+u,z+w,-96000);
            flags(box(p,cable,u,25000,w,2080,1180,1540),ENGINE_NO_SHADOW);
            let n=1;
            while n<=6 {
                let d=n*4190;
                let h=23100-n*1165;
                let k= -1;
                while k<=1 {
                    let pole=box(p,cable_white,u+k*d/2,h/2+650,w,108,length2(h,d),108);
                    flags(rot(pole,0,0,k*fixed3_atan2_mdeg(d,h)),ENGINE_NO_SHADOW);k=k+2;
                }
                n=n+1;
            }
            j=j+2;
        }
        flags(box(p,cable,s*26900,19200,0,1630,1940,21100),ENGINE_NO_SHADOW);
        flags(box(p,concrete,s*26900,-2440,0,4800,3890,21600),ENGINE_NO_SHADOW);
        s=s+2;
    }
    return p;
}
fn cargo_box(x,z,tint,across,stacks) {
    let p=group(0,x,0,z);
    if across {rot(p,0,90000,0);solid(x,z,2450,12000,stacks*2700);}
    else {solid(x,z,12000,2450,stacks*2700);}
    let i=0;
    while i<stacks {
        let g=group(p,0,i*2700,0);
        lod(box(g,tint,0,1340,0,12000,2680,2450),x,z,-87500);
        let rib=lod(group(g,0,0,0),x,z,51000);let n=0;
        start_mesh();
        while n<31 {
            let u=n*370-5630;let s= -1;
            while s<=1 {
                let a=1226*s;let b=1274*s;
                quad(u-52,2510,a,u-52,118,a,u+18,118,b,u+18,2510,b);
                quad(u+18,2510,b,u+18,118,b,u+128,118,b,u+128,2510,b);
                quad(u+128,2510,b,u+128,118,b,u+184,118,a,u+184,2510,a);s=s+2;
            }
            n=n+1;
        }
        place_mesh(rib,tint,0,0,0);box(rib,crate_metal,0,2601,0,12040,104,2550);
        box(rib,crate_metal,0,42,0,12040,89,2550);
        let s= -1;
        while s<=1 {
            box(rib,steel,6010*s,1340,0,89,2450,82);
            box(rib,white,6050*s,1840,646,46,484,705);
            box(rib,polished,6080*s,1320,-770,71,2170,54);s=s+2;
        }
        i=i+1;
    }
    return p;
}
fn crane(x,z,yaw) {
    let p=group(0,x,0,z);rot(p,0,yaw,0);
    solid(x,z,7250,8100,27500);
    let s= -1;
    while s<=1 {
        flags(rot(box(p,cargo_gold,s*2780,13600,0,1570,28500,1970),0,0,s*6400),ENGINE_NO_SHADOW);
        flags(box(p,steel,s*3870,2800,0,2640,5520,8000),ENGINE_NO_SHADOW);
        let i=0;
        while i<5 {
            flags(rot(box(p,cargo_gold,0,6200+i*4030,s*840,490,7710,350),0,0,s*54500),ENGINE_NO_SHADOW);i=i+1;
        }
        flags(rot(box(p,steel,s*1220,32900,-7200,117,166,22400),25100,0,0),ENGINE_NO_SHADOW);
        s=s+2;
    }
    flags(box(p,cargo_gold,0,27200,-8400,4310,1960,42000),ENGINE_NO_SHADOW);
    flags(box(p,steel,0,27100,7900,5150,3040,6410),ENGINE_NO_SHADOW);
    flags(box(p,cargo_gold,0,32300,0,3170,11100,2690),ENGINE_NO_SHADOW);
    flags(box(p,windows,0,24800,-4440,3390,3160,3720),ENGINE_NO_SHADOW);
    flags(box(p,steel,0,18300,-23800,97,16300,97),ENGINE_NO_SHADOW);
    flags(box(p,cargo_gold,0,10200,-23800,9140,767,780),ENGINE_NO_SHADOW);
    return p;
}
fn docks() {
    // Painted routes join the center lines on both bridges.
    let s= -1;
    while s<=1 {
        let v=s*96000;
        floor_tile(0,asphalt,-302500,2,v,13000,19200,4100);
        let j=0;
        while j<2 {
            let k=j*2-1;
            flags(box(0,yellow,-502000,19,v+k*142,164000,22,146),ENGINE_NO_SHADOW);
            flags(box(0,white,-502000,19,v+k*7840,164000,22,145),ENGINE_NO_SHADOW);
            j=j+1;
        }
        s=s+2;
    }
    s= -1;
    while s<=1 {
        let x= -576000;if s>0 {x= -444000;}
        flags(box(0,yellow,x,19,0,175,16,176000),ENGINE_NO_SHADOW);
        flags(box(0,white,x+7850,19,0,175,16,174000),ENGINE_NO_SHADOW);
        flags(box(0,white,x-7850,19,0,175,16,174000),ENGINE_NO_SHADOW);s=s+2;
    }
    crane(-610000,58600,90000);crane(-610000,-16850,90000);crane(-610000,-85830,90000);
    customs_shed(-542000,15000,31900,46800,1,1);
    customs_shed(-488000,-55700,45000,35600,1,0);
    customs_shed(-545000,-62000,30800,29700,-1,0);
    customs_shed(-506000,135000,48400,25500,-1,0);
    building(-457000,-131000,36400,18400,2,3,1,3);
    cargo_box(-471000,75200,cargo_red,1,2);
    cargo_box(-485000,52400,cargo_gray,0,1);
    cargo_box(-513000,60200,cargo_green,1,1);
    cargo_box(-533000,74600,cargo_gold,0,3);
    cargo_box(-459000,37500,cargo_gold,0,1);
    cargo_box(-498000,18200,cargo_green,0,2);
    cargo_box(-473000,8600,cargo_red,1,3);
    let j=0;
    while j<8 {
        let tint=cargo_gold;
        if j%3==1 {tint=cargo_red;}if j%3==2 {tint=cargo_green;}
        cargo_box(-603000+j*21900,116000,tint,0,1+j%2);
        cargo_box(-615000+j*21600,-136000,tint,1,2+j%2);j=j+1;
    }
    let i=0;
    while i<7 {
        let z= -120000+i*39600;
        lantern(-586000,z,0,0);lantern(-434000,z,180000,0);i=i+1;
    }
    case_node=group(0,-502000,275,43500);
    bevel(case_node,steel,0,0,0,955,515,591,62);
    box(case_node,yellow,0,70,0,974,116,611);
    bevel(case_node,rubber,0,320,0,386,154,121,33);
    return 1;
}
fn harbor_init() {
    seascape_init();more_water();
    seawall(308930,0,618000,1);
    seawall(0,308930,618000,0);seawall(0,-308930,618000,0);
    west_barrier(-308930,309000);west_barrier(-420070,161000);
    seawall(-635930,0,322000,1);
    seawall(QUAY,160930,216000,0);seawall(QUAY,-160930,216000,0);
    bridge(96000);bridge(-96000);docks();
    return !scene_error;
}
