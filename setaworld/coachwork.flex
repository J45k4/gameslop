// Original car bodies. A longitudinal loft cuts working wheel arches out
// of the lower panels. All variants share hubs, tyres and light clusters.
import "coast.flex";

global fleet=0;
global fleet_size=0;
global body_shapes=0;
global axle_mesh=0;
global tyre_mesh=0;
global rim_mesh=0;
global hub_mesh=0;
global car_glass=0;
global car_black=0;
global car_light=0;
global car_side=0;
global car_plate=0;
global car_running=0;
global car_braking=0;
global car_alloy=0;
global car_silver=0;
global car_blue=0;
global car_red=0;
global car_tread=0;
global car_shell=0;
global simple_tyre=0;
global glass_strip=0;
global plate_face=0;
global finishes=0;
global tan_trim=0;
global police_blue=0;
global upholstery=0;
global next_station=0;
global wheel_shadow=0;
global shadow_plane=0;

// Vehicle record. All distances in mm, rate in mm/s. Mode 0 parked,
// 1 traffic, 2 player, 3 patrol. Model 0 coupe, 1 saloon, 2 utility, 3 patrol.
global VX=0;
global VZ=1;
global VANGLE=2;
global SPEED=3;
global MODEL=4;
global DRIVER=5;
global STEER=6;
global SPIN=7;
global ROOT=8;
global CHASSIS=9;
global DETAILS=10;
global TYRES=11;
global TAIL=15;
global BEACON=16;
global BRAKING=18;
global DENT=19;
global CRASH=20;
global DRIFT=21;
global CAR_ROUTE=22;
global LANE=23;
global TICK=24;
global STUCK=25;
global COLOUR=26;
global TRAFFIC_SPEED=28;
global SIREN=30;
global AUX=31;
global WHEELBASE=1350;
global CAR_LENGTH=2220;
global CAR_WIDTH=943;

fn car(i) {return fleet+256*i;}
fn car_name(id) {
    if id==0 {return "Solstice GT";}
    if id==1 {return "Riva S";}
    if id==2 {return "Terra 4x4";}
    return "Sentinel";
}
fn car_colour(n) {
    if n==0 {return 0xe94a19;}
    if n==1 {return 0x365a7c;}
    if n==2 {return 0xe7d9be;}
    if n==3 {return 0xa82f35;}
    if n==4 {return 0x426756;}
    if n==5 {return 0x343b47;}
    if n==6 {return 0xe7b23a;}
    if n==7 {return 0x9ba6ac;}
    return 0x197e86;
}
fn shell_point(p,i,x,y,z) {return en_vec(p+i*24,x,y,z);}
// Smooth normals around the pressed metal shoulders and along the
// longitudinal stations. Keep a crisp edge where the wheel well is cut.
fn skin_vertex(i,k,count) {
    let b=car_shell+i*336+(k%14)*24;
    let u=b;let v=b;if i>0 {u=b-336;}if i<count-1 {v=b+336;}
    let side=1;let p=k%14;if p>7 {side= -1;p=14-p;}
    let x=0;let y=1000;
    if p==1 {x=51;}
    if p==2 {x=299;y=945;}
    if p==3 {x=864;y=508;}
    if p==4 {x=1000;y=37;}
    if p==5 {x=987;y= -68;}
    if p==6 {x=845;y= -509;}
    if p==7 {y= -1000;}
    x=x*side;
    let z=(x*(get(u,0)-get(v,0))+y*(get(u,1)-get(v,1)))/max2(1,get(v,2)-get(u,2));
    if abs1(get(b,2))<=2050 && p>=5 {z=clamp(z,-170,170);}
    if !i {z= -2110;}if i==count-1 {z=2110;}
    let l=max2(1,fixed3_root(x*x+y*y+z*z));
    return vertex(get(b,0),get(b,1),get(b,2),x*1000/l,y*1000/l,z*1000/l,i*1000/count,k*1000/14);
}
fn body_skin() {
    let count=(next_station-car_shell)/336;let i=0;
    while i<count-1 {
        let k=0;
        while k<14 {
            skin_vertex(i,k+1,count);skin_vertex(i,k,count);skin_vertex(i+1,k,count);
            skin_vertex(i,k+1,count);skin_vertex(i+1,k,count);skin_vertex(i+1,k+1,count);
            k=k+1;
        }
        i=i+1;
    }
    return end_mesh();
}
fn sill(z,w,top,mode) {
    let b=next_station;
    let dist=abs1(abs1(z)-WHEELBASE);
    let base=163+31*(mode==2);let radius=388;
    if dist<radius {base=357+fixed3_root(radius*radius-dist*dist);}
    if dist>=radius && dist<422 {base=323;}
    let flare=max2(0,510-dist)*48/510;
    let belt=max2(base+20,top-117);
    let corner=min2(belt-9,base+62);
    let side=w+flare;let tuck=38;
    if abs1(z)>2100 {side=side-45;tuck=76;}
    shell_point(b,0,0,top+21,z);
    shell_point(b,1,w*7/10,top+12,z);
    shell_point(b,2,side-62,top,z);
    shell_point(b,3,side-8,top-53,z);
    shell_point(b,4,side,belt,z);
    shell_point(b,5,side-22,corner,z);
    shell_point(b,6,side-tuck,base,z);
    shell_point(b,7,0,base,z);
    let k=1;
    while k<=6 {shell_point(b,7+k,-get(b,(7-k)*3),get(b,(7-k)*3+1),z);k=k+1;}
    if abs1(z)==2220 {
        k=0;
        while k<14 {
            let a=b+k*24;let c=b+(k+1)%14*24;
            if z<0 {tri(0,477,z,get(a,0),get(a,1),z,get(c,0),get(c,1),z);}
            else {tri(0,477,z,get(c,0),get(c,1),z,get(a,0),get(a,1),z);}
            k=k+1;
        }
    }
    next_station=b+336;return 1;
}
fn make_body(mode) {
    next_station=car_shell;start_mesh();
    let rise=65*(mode!=0)+107*(mode==2);
    sill(-2220,804,624+rise,mode);sill(-2170,904,705+rise,mode);
    sill(-2050,943,763+rise,mode);
    let w=940;let axle= -1;
    while axle<=1 {
        let c=axle*WHEELBASE;let h=854+rise+66*axle;
        sill(c-462,w,h,mode);sill(c-412,w,h+10,mode);
        let i=0;
        while i<=12 {
            let z=c-386*cos1(i*15000)/1000;
            sill(z,w,h+20+(z-c)*27/386,mode);i=i+1;
        }
        sill(c+412,w,h+47,mode);sill(c+463,w,h+47,mode);
        axle=axle+2;
    }
    sill(2090,951,968+rise,mode);sill(2180,924,933+rise,mode);
    sill(2220,881,865+rise,mode);
    return body_skin();
}
// Tinted greenhouse with a raked windscreen, smaller rear quarter lights
// and body-colour A and C pillars. The utility has a long, upright tail.
fn roof_height(mode) {return 1330+(mode!=0)*130+(mode==2)*268;}
fn body_rise(mode) {return 65*(mode!=0)+107*(mode==2);}
fn roof_end(mode) {return 600+200*(mode!=0)+812*(mode==2);}
fn rear_end(mode) {return 1490+55*(mode!=0)+420*(mode==2);}
fn cabin(mode,trim) {
    let rise=body_rise(mode);
    let front=823+rise;let rear=916+rise;
    let h=roof_height(mode);let f= -340-(mode!=0)*80;let b=roof_end(mode);let tail=rear_end(mode);
    let l=679+(mode==2)*75;let r=843;let hood= -1070;
    start_mesh();
    if !trim {
        quad(l,h,f,r,front,hood,-r,front,hood,-l,h,f);
        quad(-l,h,b,-r,rear,tail,r,rear,tail,l,h,b);
    }else {
        quad(-l,h,f,-l,h,b,l,h,b,l,h,f);
        quad(-l+46,h+24,f+51,-l+46,h+24,b-57,l-46,h+24,b-57,l-46,h+24,f+51);
        quad(-l,h,f,-l+46,h+24,f+51,l-46,h+24,f+51,l,h,f);
        quad(l,h,b,l-46,h+24,b-57,-l+46,h+24,b-57,-l,h,b);
    }
    let s= -1;
    while s<=1 {
        let x=s*l;let y=s*r;
        if !trim {
            if s==1 {quad(x,h,b,y,rear,tail,y,front,hood,x,h,f);}
            else {quad(x,h,f,y,front,hood,y,rear,tail,x,h,b);}
        }else {
            let a=58;let c=120;
            if mode==2 {c=91;}
            let edge=x+6*s;let lower=y+8*s;
            if s>0 {
                quad(edge,h,f+a,lower,front,hood+a,lower,front,hood-21,edge,h,f-23);
                quad(edge,h,b+19,lower,rear,tail+20,lower,rear,tail-c,edge,h,b-c);
                quad(x,h,b,edge-46*s,h+24,b-57,edge-46*s,h+24,f+51,x,h,f);
                quad(edge,h,270,lower,868+rise,270,lower,868+rise,171,edge,h,171);
            }else {
                quad(edge,h,f-23,lower,front,hood-21,lower,front,hood+a,edge,h,f+a);
                quad(edge,h,b-c,lower,rear,tail-c,lower,rear,tail+20,edge,h,b+19);
                quad(x,h,f,edge-46*s,h+24,f+51,edge-46*s,h+24,b-57,x,h,b);
                quad(edge,h,171,lower,868+rise,171,lower,868+rise,270,edge,h,270);
            }
        }
        s=s+2;
    }
    return end_mesh();
}
fn alloy_spokes() {
    start_mesh();let i=0;
    while i<10 {
        let a=(i/2)*72000+(i%2)*8000;let b=a-4800+(i%2)*9600;
        let y=cos1(a);let z=sin1(a);let y2=cos1(b);let z2=sin1(b);
        let side= -1;
        while side<=1 {
            let x=126*side;
            let u=y*64/1000;let v=z*64/1000;
            let j=y2*238/1000;let k=z2*238/1000;
            let p=z*14/1000;let q=y*14/1000;
            let r=z2*18/1000;let t=y2*18/1000;
            if side==1 {quad(x,u+p,v-q,x,j+r,k-t,x,j-r,k+t,x,u-p,v+q);}
            else {quad(x,u-p,v+q,x,j-r,k+t,x,j+r,k-t,x,u+p,v-q);}
            side=side+2;
        }
        i=i+1;
    }
    return end_mesh();
}
fn contact_patch() {
    let p=engine_buffer(128*128*4);let y=0;
    while y<128 {
        let x=0;
        while x<128 {
            let d=max2(abs1(x-64),abs1(y-64));
            let h=length2(x-64,y-64);
            store8(p+(y*128+x)*4+3,clamp((65-d)*7,0,131)*clamp((82-h)*7,0,155)/155);
            x=x+1;
        }
        y=y+1;
    }
    let id=engine_texture(world,p,128,128);engine_buffer_free(p,65536);
    wheel_shadow=engine_cutout(world,engine_surface(world,0x151721,240,id,0,0),-1);
    start_mesh();paving(0,0,0,3070,5390,1000,1000);shadow_plane=end_mesh();
    return wheel_shadow;
}
fn plate_label() {
    // A stamped SET 09 registration, five by seven cells per character.
    let rows="011111111111111000000111001110100001000000100000001000110001100001000000100000001000110001011101111000100000001000101111000011000000100000001000100001000011000000100000001000100010111101111100100000000111001100";
    let texels=engine_buffer(256*80*4);let y=0;
    while y<80 {
        let x=0;
        while x<256 {
            let i=(x-20)/6;let j=(y-16)/7;let dark=0;
            if x>=20 && x<236 && y>=16 && y<65 && i%6<5 {
                dark=load8(rows+j*30+i/6*5+i%6)==49;
            }
            if (x==6 || x==249) && y>5 && y<74 {dark=1;}
            if (y==6 || y==73) && x>5 && x<250 {dark=1;}
            let p=texels+4*(y*256+x);let c=0xff9ddafa;if dark {c=0xff372419;}
            store8(p,c&255);store8(p+1,(c>>8)&255);store8(p+2,(c>>16)&255);store8(p+3,255);x=x+1;
        }
        y=y+1;
    }
    let id=engine_texture(world,texels,256,80);engine_buffer_free(texels,256*80*4);
    return engine_pbr(world,0xffffff,0,490,0,310,id);
}
fn garage_init() {
    fleet=engine_buffer(256*48);body_shapes=engine_buffer(9*8);
    car_shell=engine_buffer(48*336);
    let i=0;
    while i<3 {
        put(body_shapes,i*3,make_body(i));
        put(body_shapes,i*3+1,cabin(i,0));put(body_shapes,i*3+2,cabin(i,1));i=i+1;
    }
    car_glass=engine_surface(world,0x1d313f,173,0,0,880);
    upholstery=mat(0x453e39,40,770);tan_trim=mat(0xb39472,350,468);
    police_blue=paint(0x132339);
    car_black=mat(0x121921,320,327);car_alloy=mat(0xbbc5c6,770,311);
    car_silver=mat(0xe4ddca,740,213);car_tread=mat(0x15171b,20,793);
    car_light=light_mat(0xfff0cc,980);car_side=light_mat(0xff921b,610);
    car_running=light_mat(0xd61f18,540);car_braking=light_mat(0xff3322,2610);
    car_plate=mat(0xf9df97,35,469);car_red=light_mat(0xff2421,2750);
    plate_face=plate_label();glass_strip=mat(0x263344,440,302);
    finishes=engine_buffer(9*8);i=0;
    while i<9 {put(finishes,i,paint(car_colour(i)));i=i+1;}
    car_blue=light_mat(0x297fff,3020);
    tyre_mesh=engine_drum(world,352,215,226,32,28);
    rim_mesh=engine_drum(world,245,206,244,10,28);
    hub_mesh=alloy_spokes();
    axle_mesh=engine_drum(world,212,0,184,9,20);
    simple_tyre=engine_drum(world,352,0,228,0,12);
    return contact_patch();
}
fn wheel(v,i,side,end) {
    let parts=get(v,AUX);
    let g=group(get(parts,0),side*834,357,end*WHEELBASE);
    rot(shape(get(parts,1),simple_tyre,car_tread,834*side,357,end*WHEELBASE),0,0,90000);
    rot(cylinder(get(parts,1),car_alloy,side*952,357,end*WHEELBASE,213,10,10),0,0,90000);
    put(v,TYRES+i,g);
    rot(shape(g,tyre_mesh,car_tread,0,0,0),0,0,90000);
    rot(shape(g,rim_mesh,car_alloy,0,0,0),0,0,90000);
    rot(shape(g,axle_mesh,car_black,0,0,0),0,0,90000);
    shape(g,hub_mesh,car_silver,0,0,0);
    rot(cylinder(g,polished,0,0,0,69,265,14),0,0,90000);
    return g;
}
fn panel_line(s,z,top,slant) {
    let b=top-126;
    // Follow the shoulder at the top and the undercut above the sill.
    quad(s*938,top-18,z-9,s*945,b,z+slant-9,s*945,b,z+slant+9,s*938,top-18,z+9);
    quad(s*945,b,z+slant-9,s*926,245,z+slant-9,s*926,245,z+slant+9,s*945,b,z+slant+9);
    return 1;
}
fn weatherstrip(p,mode) {
    let rise=body_rise(mode);
    let h=roof_height(mode);let l=679+(mode==2)*75;
    let f= -340-(mode!=0)*80;let b=roof_end(mode);let tail=rear_end(mode);
    let rear=916+rise;
    start_mesh();let s= -1;
    while s<=1 {
        panel_line(s,-755,851+rise,39);
        panel_line(s,644,941+rise,-104);
        if mode {panel_line(s,115,893+rise,-32);}
        let x=(l+16)*s;let u=862*s;
        quad(x,h,f,x,h,b,x+s*10,h-25,b+30,x+s*10,h-25,f-38);
        quad(x,h,245,u,891+rise,245,u,891+rise,183,x,h,183);
        quad(u,850+rise,-1021,u,943+rise,tail,u,914+rise,tail,u,823+rise,-1021);
        quad(s*(l+1),h+5,b+4,s*849,rear+3,tail+3,s*811,rear+3,tail+3,s*(l-35),h+5,b+4);
        quad(s*(l+1),h+5,f-4,s*849,826+rise,-1074,s*811,826+rise,-1074,s*(l-35),h+5,f-4);
        s=s+2;
    }
    quad(-l,h+3,b+1,-l-3,h-10,b+38,l+3,h-10,b+38,l,h+3,b+1);
    place_mesh(p,car_black,0,0,0);
    start_mesh();let j=1;
    while j<=7 {
        let a=j*125;let y=lerp(h,rear,a)+5;let z=lerp(b,tail,a)+4;let w=lerp(l,843,a)-53;
        quad(-w,y,z,-w,y-3,z+4,w,y-3,z+4,w,y,z);j=j+1;
    }
    flags(place_mesh(p,glass_strip,0,0,0),ENGINE_NO_SHADOW);
    return 1;
}
fn interior(p,mode,parts) {
    let c=body_rise(mode);let h=roof_height(mode);
    box(p,car_black,0,880+c,127,1620,112,2010);
    box(p,upholstery,0,952+c,694,1340,117,322);
    box(p,car_black,0,h-67,-313,224,69,55);
    let s= -1;
    while s<=1 {
        rot(bevel(p,upholstery,s*416,958+c,211,451,358,146,58),11900,0,0);
        bevel(p,car_black,s*416,1147+c,268,268,156,141,54);
        s=s+2;
    }
    let steering=engine_drum(world,171,150,30,7,18);
    rot(shape(p,steering,car_black,-414,975+c,-469),65100,0,0);
    let driver=put(parts,7,group(p,-416,940+c,0));
    bevel(driver,mat(0x273b42,0,790),0,59,15,409,198,235,77);
    bevel(driver,mat(0x754c35,0,700),0,233,-15,193,229,206,88);
    bevel(driver,car_black,0,316,5,217,96,230,41);
    return 1;
}
fn fenders(p,side) {
    // Narrow tan overfenders and a sill cap on the utility.
    start_mesh();let axle= -1;
    while axle<=1 {
        let i=0;
        while i<10 {
            let a=i*18000;let b=a+18000;
            let x=side*998;let z=axle*WHEELBASE;
            quad(x,355+sin1(a)*480/1000,z+cos1(a)*480/1000,
                 x,355+sin1(a)*383/1000,z+cos1(a)*383/1000,
                 x,355+sin1(b)*383/1000,z+cos1(b)*383/1000,
                 x,355+sin1(b)*480/1000,z+cos1(b)*480/1000);
            i=i+1;
        }
        axle=axle+2;
    }
    place_mesh(p,tan_trim,0,0,0);
    box(p,tan_trim,side*933,305,0,78,129,1810);
    return 1;
}
fn front_trim(p,mode,patrol_car) {
    let c=body_rise(mode);
    if !mode {
        bevel(p,car_black,0,320,-2227,867,165,74,25);
        box(p,car_alloy,0,312,-2268,850,14,9);
        box(p,car_black,0,553,-2226,681,89,31);
        box(p,car_silver,0,556,-2252,97,32,14);
        return 1;
    }
    // The saloon's chrome grille sits above the rubber bumper. The 4x4
    // has a deep contrasting valance, inset fog lamps and a skid plate.
    let trim=car_black;
    if mode==2 {trim=tan_trim;}
    if patrol_car {trim=police_blue;}
    let h=117;if mode==2 {h=195;}
    bevel(p,trim,0,379+c,-2191,1795,h,243,51);
    box(p,car_alloy,0,428+c,-2309,1662,19,21);
    bevel(p,car_black,0,324+c,-2311,885,109,42,18);
    bevel(p,car_alloy,0,550+c,-2248,714,206,68,31);
    bevel(p,car_black,0,551+c,-2286,671,171,24,10);
    let bars=4;if mode==2 {bars=2;}
    let i=0;
    while i<bars {
        box(p,car_silver,0,470+c+(2*i+1)*81/bars,-2303,647,12,16);i=i+1;
    }
    if mode==2 {
        bevel(p,tan_trim,0,341,-2223,1491,192,87,28);
        bevel(p,car_alloy,0,305,-2276,910,121,22,10);
        box(p,car_black,0,550+c,-2318,104,75,31);
    }else {
        box(p,car_alloy,0,549+c,-2314,15,168,12);
    }
    let s= -1;
    while s<=1 {
        // Paired reflectors and amber corner markers.
        bevel(p,car_black,s*588,552+c,-2219,492,187,94,23);
        bevel(p,car_alloy,s*568,552+c,-2268,403,163,25,10);
        bevel(p,car_light,s*558,552+c,-2285,348,118,16,7);
        box(p,car_silver,s*559,552+c,-2297,24,125,14);
        bevel(p,car_side,s*787,552+c,-2265,80,161,39,13);
        bevel(p,car_black,s*620,355+c,-2310,263,112,39,17);
        bevel(p,car_light,s*620,355+c,-2330,202,67,13,6);
        if mode==2 {
            box(p,car_black,s*293,309,-2293,146,49,21);
            box(p,car_black,s*163,550+c,-2309,34,168,13);
        }else {
            box(p,car_silver,s*212,550+c,-2307,8,157,8);
        }
        s=s+2;
    }
    return 1;
}
fn car_trim(p,mode,paint_id,parts,patrol_car) {
    let rise=body_rise(mode);
    weatherstrip(p,mode);interior(p,mode,parts);
    front_trim(p,mode,patrol_car);
    let s= -1;
    while s<=1 {
        bevel(p,car_black,s*959,894+rise,-646,260,121,179,49);
        put(parts,4+(s+1)/2,bevel(p,paint_id,s*970,939+rise,-668,248,81,184,34));
        box(p,car_silver,s*960,881+rise,-546,177,73,11);
        box(p,car_black,s*934,228,0,60,78,1800);
        let handle=369;if mode {handle= -62;}
        box(p,car_black,s*943,776+rise,handle,24,58,197);
        box(p,car_silver,s*954,785+rise,handle,27,35,174);
        if mode {box(p,car_silver,s*952,785+rise,500,27,39,173);}
        box(p,car_side,s*918,538+rise,-1964,41,61,125);
        let pipes=1+(!mode);let i=0;
        while i<pipes {
            let x=s*(607-i*136);
            rot(cylinder(p,car_silver,x,235,2226,63,145,16),90000,0,0);
            rot(cylinder(p,car_black,x,235,2300,51,4,16),90000,0,0);i=i+1;
        }
        if !mode {
            bevel(p,car_black,s*564,536,-2201,487,144,76,30);
            bevel(p,car_light,s*558,551,-2240,415,78,41,16);
            box(p,car_side,s*757,546,-2258,67,61,32);
            rot(box(p,car_black,s*545,1022,2030,74,152,124),-6800,0,0);
            box(p,car_side,s*770,436,2225,121,30,17);
            box(p,car_black,s*936,352,0,29,44,1820);
            rot(box(p,car_black,s*946,555,805,32,308,156),-5400,0,0);
            i=0;
            while i<3 {box(p,car_alloy,s*966,474+i*75,806,9,13,142);i=i+1;}
            box(p,car_light,s*611,322,-2249,185,69,42);
        }else {
            box(p,car_silver,s*950,456+rise,0,35,28,1834);
        }
        if mode==2 {
            fenders(p,s);box(p,car_black,s*604,roof_height(mode)+61,503,92,93,1970);
            box(p,car_alloy,0,roof_height(mode)+101,510+s*742,1310,48,90);
            box(p,car_black,s*809,1329,854,52,504,79);
        }
        s=s+2;
    }
    if !mode {
        put(parts,6,bevel(p,paint_id,0,1115,2060,1740,56,242,24));
        box(p,car_black,0,1087,2060,1721,15,237);
    }
    box(p,car_black,0,219,2183,1550,164,188);
    box(p,car_black,0,182,-2169,1690,69,204);
    bevel(p,car_black,0,459+rise,2221,542,204,49,22);
    box(p,car_plate,0,463+rise,2250,475,143,17);
    front_tile(p,plate_face,0,393+rise,2261,470,141,0,0,1000,1000);
    box(p,polished,0,714+rise,2247,134,25,24);
    return p;
}
fn tail_mesh(mode) {
    let rise=body_rise(mode);start_mesh();let i= -1;
    while i<=1 {
        let a=307;let b=801;
        if i<0 {a= -801;b= -307;}
        let y=757+rise;
        quad(a,y,2248,a,y-45,2248,b,y-45,2248,b,y,2248);
        quad(a,y-76,2248,a,y-106,2248,b,y-106,2248,b,y-76,2248);
        i=i+2;
    }
    return end_mesh();
}
fn add_car(x,z,yaw,model,colour,driver) {
    if fleet_size>=48 {scene_error=7;return 0;}
    let v=car(fleet_size);fleet_size=fleet_size+1;
    put(v,VX,x);put(v,VZ,z);put(v,VANGLE,yaw);put(v,MODEL,model);
    put(v,DRIVER,driver);put(v,COLOUR,colour);
    let mode=model;if model==3 {mode=1;}
    let m=get(finishes,colour);let rise=body_rise(mode);
    let root=put(v,ROOT,group(0,x,street_y(x,z),z));rot(root,0,-yaw,0);
    let parts=put(v,AUX,engine_buffer(64));
    put(parts,0,group(root,0,0,0));put(parts,1,group(root,0,0,0));
    let body=put(v,CHASSIS,group(root,0,0,0));
    let fine=put(v,DETAILS,group(body,0,0,0));
    put(parts,2,shape(body,get(body_shapes,mode*3),m,0,0,0));
    shape(body,get(body_shapes,mode*3+1),car_glass,0,0,0);
    put(parts,3,shape(body,get(body_shapes,mode*3+2),m,0,0,0));
    box(body,car_black,0,336,0,1470,352,3900);
    bevel(body,car_black,0,706+rise,2205,1710,185,75,31);
    put(v,TAIL,shape(body,tail_mesh(mode),car_running,0,0,0));
    flags(shape(root,shadow_plane,wheel_shadow,0,27,0),ENGINE_NO_SHADOW);
    car_trim(fine,mode,m,parts,model==3);
    if model==3 {
        box(body,steel,0,1530,71,1220,117,344);
        put(v,BEACON,box(body,car_red,-357,1610,71,502,119,302));
        put(v,BEACON+1,box(body,car_blue,357,1610,71,502,119,302));
        box(body,police_blue,0,501,0,1890,429,1794);
        box(body,yellow,0,751,0,1920,76,1788);
        let s= -1;
        while s<=1 {
            box(body,police_blue,s*881,465,-2048,91,359,280);
            box(body,police_blue,s*879,466,2023,96,358,308);
            box(body,yellow,s*917,747,2025,43,66,294);
            s=s+2;
        }
        box(body,police_blue,0,358,2228,1716,256,38);
    }
    wheel(v,0,-1,-1);wheel(v,1,1,-1);wheel(v,2,-1,1);wheel(v,3,1,1);
    return v;
}
