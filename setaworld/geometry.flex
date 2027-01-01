// All dimensions are millimetres. Y is up, north is -Z and yaw turns clockwise.
import "engine";

global world=0;
global scene_error=0;
global vertices=0;
global normal=0;
global vertex_count=0;
global materials=0;
global sky_ready=0;
global sun_yaw=0;
global detail_list=0;
global detail_count=0;
global last_detail_x=10000000;
global last_detail_z=10000000;
global economy=0;
global light_surfaces=0;
global surfaces_used=0;
global road_surface=0;
global light_road=0;

fn min2(a,b) {if a<b {return a;}return b;}
fn max2(a,b) {if a>b {return a;}return b;}
fn abs1(a) {if a<0 {return -a;}return a;}
fn clamp(v,lo,hi) {return max2(lo,min2(hi,v));}
fn lerp(a,b,f) {return a+(b-a)*f/1000;}
fn toward(a,b,step) {return a+clamp(b-a,-step,step);}
fn angle(a) {return ((a%360000)+540000)%360000-180000;}
fn bearing(dx,dz) {return fixed3_atan2_mdeg(dx,-dz);}
fn sq(v) {return v*v;}
fn length2(x,z) {return fixed3_root(x*x+z*z);}
fn sin1(a) {return fixed3_sin(a)/1000;}
fn cos1(a) {return fixed3_cos(a)/1000;}
fn mix_seed(a,b) {
    let n=(a*982451653+b*1013904223+2147483647)&2147483647;
    n=((n^(n>>15))*1103515245)&2147483647;return n^(n>>12);
}
fn get(p,i) {return load64(p+i*8);}
fn put(p,i,v) {store64(p+i*8,v);return v;}
fn scene_init() {
    world=engine_create(1440,810,24000,ENGINE_AUTO);
    if !world {return 0;}
    materials=engine_buffer(13*8);vertices=engine_buffer(32*49152);
    normal=engine_buffer(24);detail_list=engine_buffer(24000*32);light_surfaces=engine_buffer(1024*8);
    if !materials || !vertices || !normal || !detail_list || !light_surfaces {return 0;}
    return world;
}
fn receive_map(slot,p,w,h) {
    if slot<0 || slot>12 || !p || w<1 || h<1 || w>2048 || h>2048 {return 0;}
    if slot {
        return put(materials,slot,engine_texture(world,p,w,h));
    }
    let buf=engine_buffer(w*h*24);if !buf {return 0;}
    let i=0;
    while i<w*h {
        let c=0;
        while c<3 {
            let v=load8(p+4*i+c);
            // Recover square-root encoded HDR radiance from the offline probe.
            store64(buf+24*i+8*c,v*v*2097152/65025);c=c+1;
        }
        i=i+1;
    }
    sky_ready=engine_environment(world,buf,w,h);
    engine_buffer_free(buf,w*h*24);return sky_ready;
}
fn mat(rgb,metal,rough) {return engine_pbr(world,rgb,metal,rough,0,0,0);}
fn paint(rgb) {return engine_pbr(world,rgb,430,245,860,0,0);}
fn light_mat(rgb,n) {return engine_pbr(world,rgb,80,330,200,n,0);}
fn tex(slot,rgb,rough,repeat,normal_slot) {
    let id=engine_pbr(world,rgb,0,rough,0,0,get(materials,slot));
    if normal_slot && get(materials,normal_slot) {id=engine_maps(world,id,get(materials,normal_slot),0);}
    if repeat {id=engine_wrap(world,id,ENGINE_REPEAT,ENGINE_REPEAT);}
    return id;
}
fn pos(id,x,y,z) {engine_position(world,id,x,y,z);return id;}
fn rot(id,x,y,z) {engine_rotation(world,id,x,y,z);return id;}
fn group(parent,x,y,z) {
    let id=engine_group(world,parent);if !id {scene_error=1;}
    return pos(id,x,y,z);
}
fn flags(id,mask) {engine_flags(world,id,mask);return id;}
fn visible(id,on) {if on {return flags(id,0);}return flags(id,ENGINE_HIDDEN);}
fn shape(parent,mesh,surface,x,y,z) {
    let id=engine_add(world,parent,mesh,surface);
    if !mesh || !surface || !id {scene_error=2;return 0;}
    if surface==road_surface && surfaces_used<1024 {
        put(light_surfaces,surfaces_used,id);surfaces_used=surfaces_used+1;
    }
    return pos(id,x,y,z);
}
fn box(parent,m,x,y,z,w,h,d) {return shape(parent,engine_box(world,w,h,d),m,x,y,z);}
fn bevel(parent,m,x,y,z,w,h,d,r) {
    return shape(parent,engine_rounded_box(world,w,h,d,r,2),m,x,y,z);
}
fn cylinder(parent,m,x,y,z,r,h,sides) {
    return shape(parent,engine_drum(world,r,0,h,0,sides),m,x,y,z);
}
// Static subtrees carry small details near the camera. Large buildings keep
// their silhouettes at distance but only cast into the local shadow map.
fn lod(id,x,z,range) {
    let entry=detail_list+32*detail_count;
    if detail_count>=24000 {scene_error=3;return id;}
    put(entry,0,id);put(entry,1,x);put(entry,2,z);put(entry,3,range);
    detail_count=detail_count+1;return id;
}
fn detail_update(x,z,force) {
    if !force && sq(x-last_detail_x)+sq(z-last_detail_z)<16000000 {return 0;}
    last_detail_x=x;last_detail_z=z;
    let i=0;
    while i<detail_count {
        let entry=detail_list+32*i;let range=get(entry,3);
        let d2=sq(x-get(entry,1))+sq(z-get(entry,2));
        let mask=0;
        if range<0 {
            if d2>sq(range) || economy {mask=ENGINE_NO_SHADOW;}
        }else {
            if economy {range=range*2/3;}
            if d2>sq(range) {mask=ENGINE_HIDDEN;}
        }
        flags(get(entry,0),mask);i=i+1;
    }
    return 1;
}

// A scratch triangle list for UV-mapped architectural parts and car panels.
// Supply a quad in counterclockwise order, starting at its upper-left corner.
fn start_mesh() {vertex_count=0;return 0;}
fn vertex(x,y,z,nx,ny,nz,u,v) {
    if vertex_count>=49152 {scene_error=4;return 0;}
    vertex_count=engine_vertex(vertices,vertex_count,x,y,z,nx,ny,nz,u,v);
    return vertex_count;
}
fn face_normal(ux,uy,uz,vx,vy,vz) {
    en_vec(normal,uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx);
    return fixed3_normalize(normal);
}
fn uv_quad(ax,ay,az,bx,by,bz,cx,cy,cz,dx,dy,dz,u0,v0,u1,v1) {
    if !face_normal(bx-ax,by-ay,bz-az,dx-ax,dy-ay,dz-az) {return 0;}
    let nx=get(normal,0)/1000;let ny=get(normal,1)/1000;let nz=get(normal,2)/1000;
    vertex(ax,ay,az,nx,ny,nz,u0,v0);vertex(bx,by,bz,nx,ny,nz,u0,v1);
    vertex(cx,cy,cz,nx,ny,nz,u1,v1);vertex(ax,ay,az,nx,ny,nz,u0,v0);
    vertex(cx,cy,cz,nx,ny,nz,u1,v1);vertex(dx,dy,dz,nx,ny,nz,u1,v0);
    return 1;
}
fn quad(ax,ay,az,bx,by,bz,cx,cy,cz,dx,dy,dz) {
    return uv_quad(ax,ay,az,bx,by,bz,cx,cy,cz,dx,dy,dz,0,0,1000,1000);
}
fn tri(ax,ay,az,bx,by,bz,cx,cy,cz) {
    if !face_normal(bx-ax,by-ay,bz-az,cx-ax,cy-ay,cz-az) {return 0;}
    let x=get(normal,0)/1000;let y=get(normal,1)/1000;let z=get(normal,2)/1000;
    vertex(ax,ay,az,x,y,z,500,0);vertex(bx,by,bz,x,y,z,0,1000);
    vertex(cx,cy,cz,x,y,z,1000,1000);return 1;
}
fn end_mesh() {
    let id=engine_mesh(world,vertices,vertex_count);if !id {scene_error=5;}
    return id;
}
fn place_mesh(parent,m,x,y,z) {return shape(parent,end_mesh(),m,x,y,z);}
fn paving(x,y,z,w,d,u,v) {
    let a=x-w/2;let b=z-d/2;
    return uv_quad(a,y,b,a,y,b+d,a+w,y,b+d,a+w,y,b,0,0,u,v);
}
fn floor_tile(parent,m,x,y,z,w,d,repeat) {
    start_mesh();paving(0,0,0,w,d,w*1000/repeat,d*1000/repeat);
    return flags(place_mesh(parent,m,x,y,z),ENGINE_NO_SHADOW);
}
fn front_tile(parent,m,x,y,z,w,h,u0,v0,u1,v1) {
    start_mesh();let l= -w/2;let r=w/2;
    uv_quad(l,h,0,l,0,0,r,0,0,r,h,0,u0,v0,u1,v1);
    return flags(place_mesh(parent,m,x,y,z),ENGINE_NO_SHADOW);
}
fn lighting() {
    engine_background(world,0xa6c8dc);
    engine_sun(world,573,744,374,770,1850);
    engine_sun_colour(world,0xffe6be);
    engine_sun_radius(world,12);
    if sky_ready {engine_sky(world,sun_yaw,0,1350);}
    engine_haze(world,0,0);
    engine_profile(world,ENGINE_ADAPTIVE,16667);
    engine_limits(world,1200,0,268435456,180);
    return engine_effects(world,ENGINE_SHADOW|ENGINE_POST|ENGINE_DEPTH,2048,1040);
}
