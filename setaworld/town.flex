// Port Seta. The same footprints feed solid(), the street map and the 3D scene.
import "landmarks.flex";

global facade=0;
global storefront=0;
global windows=0;
global roof=0;
global awning=0;
global stone=0;
global brick=0;
global cyan=0;
global terracotta=0;
global border=0;
global shade=0;
global lamp=0;

fn town_materials() {
    facade=tex(6,0xf5f2ee,625,0,0);
    storefront=tex(7,0xfaf8f5,590,0,0);
    windows=engine_pbr(world,0x446678,610,175,510,0,0);
    roof=mat(0x5e676a,240,740);awning=mat(0xdc9853,0,780);
    stone=mat(0xd3c5a9,0,770);brick=mat(0x986551,0,980);
    cyan=mat(0x20898b,150,520);terracotta=mat(0xbe654c,0,830);
    border=mat(0xe4dec7,0,890);shade=mat(0x4c4947,60,780);
    lamp=light_mat(0xffedc4,650);
    return landmark_materials();
}
fn colonnade(id) {
    if id==1 {return brick;}if id==2 {return terracotta;}if id==3 {return steel;}
    return stone;
}
// Wrap all four elevations into one retained mesh. The atlas is half-width
// per style. Separate bays allow arbitrary building widths and floor counts.
fn elevation(ax,az,bx,bz,bays,tiers,style,base) {
    let u=3+style%2*500;let v=3+style/2*500;
    let j=0;
    while j<tiers {
        let y=base+12600*j;let i=0;
        while i<bays {
            let x0=ax+(bx-ax)*i/bays;let x1=ax+(bx-ax)*(i+1)/bays;
            let z0=az+(bz-az)*i/bays;let z1=az+(bz-az)*(i+1)/bays;
            uv_quad(x0,y+12600,z0,x0,y,z0,x1,y,z1,x1,y+12600,z1,u,v,u+494,v+494);
            i=i+1;
        }
        j=j+1;
    }
    return 1;
}
fn tower_skin(w,d,tiers,style) {
    let a=w/2;let b=d/2;start_mesh();
    let across=max2(1,(w+6500)/13500);let deep=max2(1,(d+6500)/13500);
    elevation(-a,b,a,b,across,tiers,style,0);
    elevation(a,b,a,-b,deep,tiers,style,0);
    elevation(a,-b,-a,-b,across,tiers,style,0);
    elevation(-a,-b,-a,b,deep,tiers,style,0);
    return end_mesh();
}
fn shop_front(g,w,z,style,sign) {
    let p=group(g,0,0,z*sign);if sign<0 {rot(p,0,180000,0);}
    let h=3770;
    let v=style*250+3;
    box(p,windows,0,1925,27,w-540,3320,31);
    if style<4 {
        front_tile(p,storefront,0,125,48,min2(w-400,17900),h,3,v,997,v+244);
        let i= -1;
        while i<=1 {
            box(p,stone,i*9170,1990,110,396,3950,304);
            box(p,steel,i*(w/4+4430),1820,86,121,3540,107);
            i=i+2;
        }
    }else {
        box(p,windows,0,1890,40,w-540,3320,60);
        let x= -w/2+1000;
        while x<w/2 {box(p,steel,x,1860,86,96,3580,144);x=x+2750;}
        box(p,polished,0,3100,80,w,95,160);
    }
    let accent=cyan;if style==1 {accent=terracotta;}if style==2 {accent=steel;}
    if style==3 {accent=awning;}if style==4 {accent=border;}
    box(p,accent,0,3970,290,w+200,230,1100);
    if style==1 {market_canopy(p,w-680,2910,80);}
    if style==3 {
        rot(box(p,terracotta,0,3010,700,min2(w-280,17400),125,1530),16000,0,0);
        box(p,terracotta,0,2820,1410,min2(w-280,17400),250,94);
    }
    return p;
}
// Face the cross street as well as the main street. The two tenancies
// share a lintel and sit in separate recessed bays, with service doors
// towards the alley. Keep the signs on a single mesh per facade.
fn corner_shops(g,w,d,side,seed,style) {
    let p=group(g,side*w/2,0,0);rot(p,0,side*90000,0);
    let awning_colour=terracotta;
    if seed%3==1 {awning_colour=cyan;}
    if seed%3==2 {awning_colour=awning;}
    if style==3 {awning_colour=steel;}
    start_mesh();let s= -1;
    while s<=1 {
        let v=((seed+s*5+12)%4)*250+4;
        let a=d*s/4-d/4+285;let b=a+d/2-570;
        uv_quad(a,3790,61,a,130,61,b,130,61,b,3790,61,4,v,996,v+242);
        box(p,stone,s*(d/2-100),2000,110,385,3920,274);
        if (seed+s)%3==0 {
            rot(box(p,awning_colour,s*d/4,2930,768,d/2-520,90,1600),16300,0,0);
            box(p,awning_colour,s*d/4,2640,1519,d/2-520,181,70);
        }
        s=s+2;
    }
    flags(place_mesh(p,storefront,0,0,0),ENGINE_NO_SHADOW);
    box(p,stone,0,1995,101,395,3895,266);
    box(p,awning_colour,0,3910,352,d+160,221,1040);
    box(p,border,0,4035,391,d+180,51,1032);
    let back=group(g,-side*w/2,0,0);rot(back,0,-side*90000,0);
    box(back,steel,0,1510,58,4200,2950,92);
    box(back,polished,0,2880,489,4760,126,1160);
    box(back,windows,0,2620,31,d-770,1120,39);
    return p;
}
fn building(x,z,w,d,tiers,style,sign,seed) {
    let g=group(0,x,0,z);let top=4100+tiers*12600;let trim=colonnade(style);
    solid(x,z,w,d,top+450);
    lod(box(g,trim,0,2020,0,w,4140,d),x,z,-92000);
    if tiers {
        let walls=shape(g,tower_skin(w,d,tiers,style),facade,0,4100,0);
        lod(walls,x,z,-96000);
        if style==3 {engine_tint(world,walls,0xb5c9d1);}
        if seed%5==1 {engine_tint(world,walls,0xeed6c4);}
        if seed%5==2 {engine_tint(world,walls,0xc0cfcb);}
    }
    lod(box(g,trim,0,top+160,0,w+450,400,d+450),x,z,-79000);
    let roofline=lod(group(g,0,top,0),x,z,200000);
    flags(box(roofline,roof,0,420,0,w-1000,250,d-1000),ENGINE_NO_SHADOW);
    if seed%3 {
        flags(box(roofline,concrete,1450,1560,-800,5400,2500,4280),ENGINE_NO_SHADOW);
        flags(box(roofline,steel,1250,2850,-750,6100,210,5030),ENGINE_NO_SHADOW);
        if tiers>=3 {flags(cylinder(roofline,steel,1050,5140,0,78,6100,8),ENGINE_NO_SHADOW);}
    }
    let details=lod(group(g,0,0,0),x,z,136000);
    box(details,trim,0,4070,0,w+400,370,d+380);
    let shop=4;
    if seed%3!=0 || !tiers {shop=(seed/5)%4;}
    if style==3 {shop=4;}
    if x==258800 && z== -27200 {
        shop=1;
        fruit_stand(details,-4830,d/2+835);fruit_stand(details,-6480,d/2+835);
        solid(x-5655,z+d/2+835,3250,957,1380);
    }
    shop_front(details,w,d/2,shop,sign);
    let street=1;if x<0 {street= -1;}
    if road_dist(x+street*w/2)>road_dist(x-street*w/2) {street= -street;}
    corner_shops(details,w,d,street,seed,style);
    box(details,windows,0,2060,-sign*(d/2+57),w-1220,2730,85);
    box(details,trim,0,2860,-sign*(d/2+141),w,135,257);
    box(details,steel,0,1540,-sign*(d/2+161),2540,2850,121);
    let side= -1;
    while side<=1 {
        box(details,trim,(w/2-127)*side,1975,sign*(d/2+80),320,3990,425);
        if tiers {
            box(details,trim,(w/2-130)*side,top/2,sign*(d/2+45),255,top,276);
            if style==2 || style==0 {
                let j=0;
                while j<min2(tiers*2,4) {
                    let h=4480+j*6300;
                    box(details,border,side*w/4,h,sign*(d/2+540),w/2-620,210,1270);
                    box(details,steel,side*w/4,h+890,sign*(d/2+1100),w/2-620,62,70);
                    box(details,windows,side*w/4,h+490,sign*(d/2+1070),w/2-710,680,72);
                    j=j+1;
                }
            }
        }
        side=side+2;
    }
    return g;
}
fn glass_tower(x,z,w,d,h,colour) {
    let p=group(0,x,0,z);solid(x,z,w,d,h);
    lod(box(p,colour,0,h/2,0,w,h,d),x,z,-89000);
    let i=0;
    while i<h {
        flags(box(p,polished,0,i+190,0,w+340,390,d+300),ENGINE_NO_SHADOW);i=i+3850;
    }
    let ds=lod(group(p,0,0,0),x,z,145000);
    i= -w/2;
    while i<=w/2 {
        box(ds,steel,i,h/2,0,180,h+600,d+490);i=i+3600;
    }
    flags(box(p,concrete,0,h+650,0,w+460,1350,d+520),ENGINE_NO_SHADOW);
    flags(box(p,steel,0,h+2650,0,w*2/3,3350,d*2/3),ENGINE_NO_SHADOW);
    return p;
}
fn block_city(x,z) {
    let seed=mix_seed(x/1000,z/1000);
    let p=group(0,x,0,z);
    flags(box(p,concrete,0,-50,0,80000,230,80000),ENGINE_NO_SHADOW);
    flags(shape(p,slab_mesh,sidewalk,0,127,0),ENGINE_NO_SHADOW);
    let park=(x==240000 && z==144000) || (x== -48000 && z== -144000) ||
        (x==144000 && z== -240000) || (x== -240000 && z==144000);
    if park {return park_scene(p,x,z,seed);}
    if (x==144000 && z==144000) || (x== -240000 && z== -48000) || (x==48000 && z==240000) {
        return service_station(p,x,z,seed);
    }
    let dense=abs1(x)<100000 && abs1(z)<100000;
    let corner=0;
    while corner<4 {
        let sx=2*(corner%2)-1;let sz=2*(corner/2)-1;
        let r=mix_seed(seed,corner);
        let cx=x+sx*18800;let cz=z+sz*20800;
        let w=25920+r%3*2800;let d=21200+(r/4)%3*3600;
        let tiers=1+(r/8)%2;let style=(r/32)%4;
        if x>196000 || z>197000 {tiers=1;if r%5==0 {tiers=0;}}
        if x< -190000 {style=1;tiers=r%2;}
        if dense {tiers=2+r%4;style=3;}
        if x==240000 && z==48000 && corner==3 {
            sol_hotel(cx,cz,29400,25600);
        }else if x==240000 && z== -48000 && corner==3 {
            building(cx,cz,w,d,1,1,1,r);
        }else if dense && (corner==0 || r%5==0) {
            glass_tower(cx,cz,28800,25100,46200+3850*(r%15),windows);
        }else {
            building(cx,cz,w,d,tiers,style,sz,r);
        }
        corner=corner+1;
    }
    return p;
}
