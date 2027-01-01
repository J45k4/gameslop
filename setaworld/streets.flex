// The physical map is shared by movement, traffic, sight lines and the HUD.
import "geometry.flex";

global asphalt=0;
global sidewalk=0;
global turf=0;
global concrete=0;
global white=0;
global yellow=0;
global rubber=0;
global steel=0;
global polished=0;
global sea=0;
global signal_red=0;
global signal_green=0;
global stripe_white=0;
global stripe_gold=0;
global zebra=0;
global road_mesh=0;
global slab_mesh=0;
global stripe_side=0;

global BLOCK=96000;
global COAST=309000;
global QUAY= -528000;
global QUAY_X=108000;
global QUAY_Z=161000;
global solids=0;
global solid_count=0;
global cells=0;
global links=0;
global links_used=0;

fn district(x,z) {
    if x< -309000 {
        if x> -420000 {return "The Narrows";}
        return "Breakwater";
    }
    if x>=238000 {return "Palm Strand";}
    if z>213000 {return "South Marina";}
    if z< -195000 {return "Mistral Park";}
    if x< -151000 {return "West End";}
    if x<91000 && z<102000 && z> -108000 {return "Civic Center";}
    if z<0 {return "Vista Heights";}
    return "Old Town";
}
fn on_land(x,z,r) {
    if abs1(z)<=COAST-r && abs1(x)<=COAST-r {return 1;}
    if abs1(z)<=QUAY_Z-r && abs1(x-QUAY)<=QUAY_X-r {return 1;}
    return x>=QUAY && x<= -288000 && abs1(abs1(z)-BLOCK)<=9600-r;
}
fn road_dist(n) {return abs1(((n+1000*BLOCK+BLOCK/2)%BLOCK)-BLOCK/2);}
fn street_y(x,z) {
    if x< -COAST {return 0;}
    let u=road_dist(x);let v=road_dist(z);
    if u<8000 || v<8000 {return 0;}
    if x>288000 || z>288000 || x< -288000 || z< -288000 {return 0;}
    return 125;
}
// A 32 m uniform grid is shared by all traffic and pedestrian sweeps.
// Expand each registered footprint by the largest moving body radius.
fn tile_x(x) {return clamp((x+672000)/32000,0,31);}
fn tile_z(z) {return clamp((z+352000)/32000,0,21);}
fn index_solid(b) {
    let z=tile_z(get(b,1)-1800);
    while z<=tile_z(get(b,3)+1800) {
        let x=tile_x(get(b,0)-1800);
        while x<=tile_x(get(b,2)+1800) {
            let key=z*32+x;
            if links_used>=8192 {scene_error=9;return 0;}
            let entry=links+links_used*16;links_used=links_used+1;
            put(entry,0,b);put(entry,1,get(cells,key));put(cells,key,entry);
            x=x+1;
        }
        z=z+1;
    }
    return b;
}
fn solid(x,z,w,d,height) {
    if solid_count>=1536 {scene_error=6;return 0;}
    let b=solids+solid_count*40;solid_count=solid_count+1;
    put(b,0,x-w/2);put(b,1,z-d/2);put(b,2,x+w/2);put(b,3,z+d/2);
    put(b,4,height);return index_solid(b);
}
fn obstructed(x,z,r,feet) {
    if !on_land(x,z,r) {return 1;}
    let it=get(cells,tile_z(z)*32+tile_x(x));
    while it {
        let b=get(it,0);
        if x>get(b,0)-r && x<get(b,2)+r && z>get(b,1)-r && z<get(b,3)+r && feet<get(b,4) {
            let dx=x-clamp(x,get(b,0),get(b,2));let dz=z-clamp(z,get(b,1),get(b,3));
            if dx*dx+dz*dz<r*r {return 1;}
        }
        it=get(it,1);
    }
    return 0;
}
// Segment/AABB slabs in parts per million. Both the chase camera and the
// muzzle use this query so a clear view over a wall cannot shoot through it.
fn axis_near(p,v,a,b) {
    if v>0 {return (a-p)*1000000/v;}if v<0 {return (b-p)*1000000/v;}
    if p<a || p>b {return 1000000000;}return -1;
}
fn axis_far(p,v,a,b) {
    if v>0 {return (b-p)*1000000/v;}if v<0 {return (a-p)*1000000/v;}
    // Rays parallel to this slab never leave it. Both segment fractions
    // and longer muzzle rays in micrometres use this routine.
    if p<a || p>b {return -1;}return 1000000000;
}
fn trace_world(x,y,z,dx,dy,dz,r) {
    let hit=1000000;let b=solids;let end=b+solid_count*40;
    let x0=min2(x,x+dx)-r;let x1=max2(x,x+dx)+r;
    let z0=min2(z,z+dz)-r;let z1=max2(z,z+dz)+r;
    while b<end {
        if x1>=get(b,0) && x0<=get(b,2) && z1>=get(b,1) && z0<=get(b,3) && min2(y,y+dy)<get(b,4)+r {
            let a=axis_near(x,dx,get(b,0)-r,get(b,2)+r);
            let d=axis_near(z,dz,get(b,1)-r,get(b,3)+r);
            let t=max2(0,max2(a,d));
            if t<hit {
                t=max2(t,axis_near(y,dy,-500,get(b,4)+r));
                if t<hit && t<=axis_far(x,dx,get(b,0)-r,get(b,2)+r) &&
                   t<=axis_far(z,dz,get(b,1)-r,get(b,3)+r) && t<=axis_far(y,dy,-500,get(b,4)+r) {hit=t;}
            }
        }
        b=b+40;
    }
    if dy<0 && y+dy<r {hit=min2(hit,max2(0,(y-r)*1000000/(-dy)));}
    return hit;
}

fn road_materials() {
    asphalt=tex(1,0x8b929a,810,1,2);road_surface=asphalt;
    // At low resolution avoid a grazing reflection over the entire street
    // from the software renderer's per-vertex lighting.
    light_road=engine_pbr(world,0x41474c,0,1000,0,1000,0);
    sidewalk=tex(3,0xe9e5db,820,1,4);
    turf=tex(5,0xc6ce9e,920,1,0);
    concrete=mat(0xb8b3a5,0,810);white=mat(0xebe9d9,0,710);
    yellow=mat(0xeeb641,0,690);rubber=mat(0x1d2125,0,860);
    steel=mat(0x354352,580,420);polished=mat(0xb7bdbe,860,260);
    sea=engine_pbr(world,0x246e80,390,320,680,0,0);
    signal_red=light_mat(0xef4829,1550);signal_green=light_mat(0x3cd991,1250);
    start_mesh();let i=0;
    while i<8 {
        paving(-6050,0,i*10000-38250,130,3500,1000,1000);
        paving(6050,0,i*10000-38250,130,3500,1000,1000);
        i=i+1;
    }
    paving(0,0,-36450,14200,340,1000,1000);paving(0,0,36450,14200,340,1000,1000);
    stripe_white=end_mesh();
    start_mesh();paving(-130,0,0,110,72500,1000,1000);paving(130,0,0,110,72500,1000,1000);
    stripe_gold=end_mesh();
    start_mesh();i=0;
    while i<14 {paving(-6500+1000*i,0,0,460,2250,1000,1000);i=i+1;}
    zebra=end_mesh();
    start_mesh();paving(0,0,0,16000,80000,4000,20000);road_mesh=end_mesh();
    start_mesh();paving(0,0,0,80000,80000,20000,20000);slab_mesh=end_mesh();
    start_mesh();paving(-7680,0,0,100,76500,1000,1000);paving(7680,0,0,100,76500,1000,1000);
    stripe_side=end_mesh();return 1;
}
fn road_strip(x,z,across) {
    let p=group(0,x,0,z);if across {rot(p,0,90000,0);}
    flags(shape(p,road_mesh,asphalt,0,0,0),ENGINE_NO_SHADOW);
    let lines=lod(group(p,0,0,0),x,z,176000);
    flags(shape(lines,stripe_white,white,0,13,0),ENGINE_NO_SHADOW);
    flags(shape(lines,stripe_gold,yellow,0,14,0),ENGINE_NO_SHADOW);
    flags(shape(lines,stripe_side,white,0,14,0),ENGINE_NO_SHADOW);
    flags(shape(lines,zebra,white,0,16,-38300),ENGINE_NO_SHADOW);
    flags(shape(lines,zebra,white,0,16,38300),ENGINE_NO_SHADOW);
    return p;
}
fn road_grid() {
    let x= -288000;
    while x<=288000 {
        let z= -288000;
        while z<=288000 {
            floor_tile(0,asphalt,x,0,z,16000,16000,4000);
            if x<288000 {road_strip(x+48000,z,1);}
            if z<288000 {road_strip(x,z+48000,0);}
            z=z+BLOCK;
        }
        x=x+BLOCK;
    }
    // Continuous sidewalks along the waterfront and base slabs behind
    // the seawalls. The crossing clearances match the two bridge decks.
    let s= -1;
    while s<=1 {
        floor_tile(0,sidewalk,0,0,s*302500,618000,13000,4000);
        floor_tile(0,sidewalk,s*302500,0,0,13000,592000,4000);
        s=s+2;
    }
    flags(box(0,concrete,0,-2325,0,618000,3850,618000),ENGINE_NO_SHADOW);
    floor_tile(0,asphalt,QUAY,-5,0,216000,322000,5200);
    flags(box(0,concrete,QUAY,-2325,0,216000,3850,322000),ENGINE_NO_SHADOW);
    return 1;
}
