// Seafront vegetation, municipal fixtures, parks and repair bays.
import "town.flex";

global palm_top=0;
global palm_bark=0;
global trunk=0;
global palm_leaf=0;
global leaf_dark=0;
global bench_wood=0;
global foam=0;
global pump_blue=0;

fn frond_texture() {
    // Each narrow blade has its own taper, twist and sun-bleached edge.
    let p=engine_buffer(256*512*4);let y=0;
    while y<512 {
        let x=0;
        while x<256 {
            let d=abs1(x-128);let j=y-d*54/100-d*d/140;
            let seed=mix_seed(j/11,x/128);let l=0;
            if j>8 && j<490 {l=(49+sin1(j*370)*63/1000+seed%16)*(490-j)/(545-j);}
            let k=j%11;let a=0;
            if d<l && k>=0 && k<9-d*4/max2(1,l) {a=255;}
            let n=seed%31+max2(0,8-k)*3+d/6;
            if d<max2(1,5-y/115) {a=255;n=99;}
            let q=p+(256*y+x)*4;
            store8(q,35+n);store8(q+1,65+n);store8(q+2,18+n/2);store8(q+3,a);
            x=x+1;
        }
        y=y+1;
    }
    let texid=engine_texture(world,p,256,512);engine_buffer_free(p,256*512*4);
    let id=engine_pbr(world,0xf5ffd8,0,710,0,0,texid);
    return engine_translucency(world,engine_cutout(world,id,88),575);
}
fn palm_crown() {
    start_mesh();let i=0;
    while i<23 {
        let a=i*137500;let dx=sin1(a);let dz=cos1(a);
        let width=790-i*9;let len=4110-i*70+mix_seed(i,35)%660;
        let lift=2440+i*183;
        let j=0;
        while j<6 {
            let r0=len*j/6;let r1=len*(j+1)/6;
            let h0=lift*j/6-5670*j*j/36;
            let h1=lift*(j+1)/6-5670*(j+1)*(j+1)/36;
            let x0=dx*r0/1000;let x1=dx*r1/1000;
            let z0=dz*r0/1000;let z1=dz*r1/1000;
            let ox=dz*width/1000;let oz= -dx*width/1000;
            let roll=sin1(a*4)*180/1000;
            uv_quad(x0-ox,h0-roll,z0-oz,x1-ox,h1-roll,z1-oz,
                x1+ox,h1+roll,z1+oz,x0+ox,h0+roll,z0+oz,0,j*1000/6,1000,(j+1)*1000/6);
            j=j+1;
        }
        i=i+1;
    }
    return end_mesh();
}
fn flora_init() {
    palm_leaf=frond_texture();palm_top=palm_crown();
    leaf_dark=mat(0x505825,0,720);bench_wood=mat(0x935435,0,710);
    foam=mat(0xb7d2cb,80,480);pump_blue=mat(0x187ba0,240,310);
    let p=engine_buffer(128*16);let i=0;
    while i<62 {
        let r=206-i*85/62;
        if i<4 {r=r+90-20*i;}
        if i>57 {r=r+(i-57)*38;}
        put(p,i*4,r+12);put(p,i*4+1,i*135);
        put(p,i*4+2,r-9);put(p,i*4+3,i*135+55);i=i+1;
    }
    trunk=engine_lathe(world,p,124,10);engine_buffer_free(p,128*16);
    let coarse=0;
    let proxy=engine_buffer(32);
    put(proxy,0,220);put(proxy,1,0);put(proxy,2,134);put(proxy,3,8300);
    coarse=engine_lathe(world,proxy,2,8);engine_buffer_free(proxy,32);
    if coarse {engine_lod(world,trunk,coarse,160);}
    palm_bark=tex(3,0x89765a,940,0,0);
    return trunk && palm_top && palm_leaf;
}
fn palm(x,z,seed) {
    let p=lod(group(0,x,0,z),x,z,239000);
    let scale=860+seed%610;
    engine_scale(world,p,scale);
    rot(p,(seed/2)%6700-3350,(seed%360)*1000,(seed/7)%4800-2400);
    lod(shape(p,trunk,palm_bark,0,0,0),x,z,-78000);
    lod(shape(p,palm_top,palm_leaf,0,8370,0),x,z,-75000);
    let knot=shape(p,engine_sphere(world,433,8),leaf_dark,0,8120,0);
    flags(knot,ENGINE_NO_SHADOW);
    solid(x,z,395,395,8300*scale/1000);
    return p;
}
fn bench(x,z,yaw) {
    let p=lod(group(0,x,120,z),x,z,54000);rot(p,0,yaw,0);
    let s= -1;
    while s<=1 {
        box(p,steel,630*s,231,0,72,462,460);
        rot(box(p,steel,630*s,578,244,64,594,66),10000,0,0);
        s=s+2;
    }
    let i=0;
    while i<4 {
        box(p,bench_wood,0,474,-204+i*136,1730,57,120);i=i+1;
    }
    box(p,bench_wood,0,665,237,1730,149,58);
    box(p,bench_wood,0,832,266,1730,149,58);
    if yaw {solid(x,z,540,1710,980);}else {solid(x,z,1710,540,980);}
    return p;
}
fn lantern(x,z,yaw,traffic) {
    let p=lod(group(0,x,0,z),x,z,112000);rot(p,0,yaw,0);
    lod(cylinder(p,steel,0,3580,0,73,7160,8),x,z,-78000);
    box(p,steel,1230,7160,0,2570,90,90);
    box(p,steel,2460,7100,0,1100,155,490);
    box(p,lamp,2460,7003,0,894,56,372);
    cylinder(p,steel,0,405,0,150,810,8);
    if traffic {
        box(p,steel,0,4270,0,462,1290,345);
        let j=0;
        while j<3 {
            let m=rubber;if j==2 {m=signal_green;}
            rot(cylinder(p,m,0,4650-j*387,192,145,82,12),90000,0,0);
            box(p,steel,0,4820-j*387,238,371,49,274);j=j+1;
        }
    }
    solid(x,z,170,170,7160);
    return p;
}
fn park_scene(p,x,z,seed) {
    let side= -1;
    while side<=1 {
        let end= -1;
        while end<=1 {
            let a=x+side*19100;let b=z+end*19100;
            floor_tile(p,turf,side*19100,155,end*19100,30800,30800,4600);
            palm(a+6600,b+5400,mix_seed(seed,a+b));
            palm(a-8700,b+9100,mix_seed(seed,a-b));
            palm(a+4600,b-7900,mix_seed(seed,b-a));
            bench(x+side*2950,b,side*90000);
            end=end+2;
        }
        side=side+2;
    }
    let pond=lod(group(p,0,135,0),x,z,158000);
    cylinder(pond,stone,0,265,0,3600,530,32);
    cylinder(pond,sea,0,540,0,3280,40,32);
    cylinder(pond,border,0,1350,0,390,2150,16);
    cylinder(pond,stone,0,2180,0,1800,290,24);
    cylinder(pond,foam,0,2340,0,1530,86,24);
    solid(x,z,6700,6700,2510);
    return p;
}
fn service_station(p,x,z,seed) {
    let roofid=group(p,0,0,0);
    lod(box(roofid,border,0,5280,0,25500,540,19700),x,z,-76000);
    flags(box(roofid,pump_blue,0,5420,0,25700,289,19900),ENGINE_NO_SHADOW);
    flags(box(roofid,yellow,0,5160,0,25700,135,19900),ENGINE_NO_SHADOW);
    let s= -1;
    while s<=1 {
        let a=s*7100;
        solid(x+a,z,1920,9700,4950);
        box(roofid,concrete,a,250,0,1920,485,9700);
        box(roofid,border,a,2500,0,702,5100,702);
        let i= -1;
        while i<=1 {
            let g=lod(group(roofid,a,460,i*3050),x,z,65000);
            box(g,pump_blue,0,672,0,780,1320,1190);
            box(g,border,0,1520,0,920,650,1260);
            box(g,rubber,0,1590,0,945,328,750);
            box(g,cyan,0,1660,0,951,116,547);i=i+2;
        }
        s=s+2;
    }
    service_sign(p,x,z);
    building(x,z-25300,18200,12000,0,1,1,10);
    return p;
}
fn waterfront() {
    let z= -288000;
    while z<288000 {
        let x= -288000;
        while x<288000 {
            block_city(x+48000,z+48000);
            let seed=mix_seed(x,z);
            if seed%3 {palm(x+10900,z+31800,seed);}
            if seed%4 {palm(x+52600,z+85200,seed/7);}
            lantern(x+9080,z+9230,180000,1);
            lantern(x+86900,z+86900,0,0);
            x=x+BLOCK;
        }
        let i=0;
        while i<4 {
            let a=z+11500+i*24000;
            palm(299050,a,mix_seed(a,5));palm(a,301100,mix_seed(0,a));
            if i%2 {bench(303000,a,90000);lantern(297020,a+5300,180000,0);}
            i=i+1;
        }
        z=z+BLOCK;
    }
    return 1;
}
fn city_init() {
    solids=engine_buffer(1536*40);cells=engine_buffer(32*22*8);links=engine_buffer(8192*16);
    road_materials();town_materials();
    if !flora_init() {return 0;}
    road_grid();waterfront();
    return !scene_error;
}
