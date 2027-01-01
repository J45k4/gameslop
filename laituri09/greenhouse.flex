// Kasvihuone. Daylight propagation hall, winter garden and seed archive.
import "engine";
import "arena.flex";
import "yard.flex";

global qh_error=0;
global qh_exterior=0;
global qh_chalk=0;
global qh_frame=0;
global qh_metal=0;
global qh_gold=0;
global qh_clay=0;
global qh_water=0;
global qh_lamp=0;
global qh_wood=0;
global qh_window=0;
global qh_foliage=0;
global qh_flower=0;
global qh_fern=0;
global qh_jade=0;
global qh_lime=0;
global qh_shade=0;
global qh_pink=0;
global qh_flame=0;
global qh_label=0;
global qh_panel=0;
global qh_east=0;
global qh_west=0;

fn qh_place(e,g,mesh,mat,x,y,z) {
    let n=engine_add(e,g,mesh,mat);
    if !n || !mesh || !mat || !engine_position(e,n,x,y,z) {qh_error=1;}
    if qh_exterior {engine_flags(e,n,ENGINE_NO_SHADOW);}
    return n;
}
fn qh_group(e,x,y,z,a) {
    let g=engine_group(e,0);
    if !g || !engine_position(e,g,x,y,z) || !engine_rotation(e,g,0,a,0) {qh_error=1;}
    return g;
}
fn qh_box(e,g,m,x,y,z,w,h,d) {return qh_place(e,g,engine_box(e,w,h,d),m,x,y,z);}
fn qh_rail(e,g,m,x,y,u,v,z,w) {
    let dx=u-x;let dy=v-y;
    let n=qh_box(e,g,m,(x+u)/2,(y+v)/2,z,fixed3_root(dx*dx+dy*dy),w,w);
    engine_rotation(e,n,0,0,fixed3_atan2_mdeg(dy,dx));return n;
}
fn qh_round(e,g,m,x,y,z,r,h) {
    return qh_place(e,g,engine_drum(e,r,0,h,en_min(r/2,en_min(25,h/3)),20),m,x,y,z);
}
fn qh_sign(e,g,m,x,y,z,w,h,angle) {
    let n=qh_place(e,g,engine_plane(e,w,h,1,1),m,x,y,z);
    engine_rotation(e,n,90000,angle,0);engine_flags(e,n,ENGINE_NO_SHADOW);return n;
}
// A split leaf above a seed, paired with a compact KASVI wordmark.
fn qh_print(x,y) {
    if x<140 {
        let u=x-69;let v=y-89;let k=render__abs(u);
        if u*u+(y-107)*(y-107)<82 {return 1;}
        if k<4 || k>54 || y<13 || y>94 {return 0;}
        let r=(k-5)*(k-5)+v*v;
        return r<4356 && (k-53)*(k-53)+(v+67)*(v+67)<4356 &&
               render__abs(k+v*2/3)>3;
    }
    if x>=480 || y<21 || y>=105 {return 0;}
    let letter=(x-140)/70;let u=(x-140)%70;let v=y-21;
    if u>=60 {return 0;}
    if !letter {return u<14 || render__abs(u-13-render__abs(v-42))<10;}
    if letter==2 {
        let dx=u-30;let dy=v-23;
        if v>60 || (v>23 && dx>=0) {dy=v-60;}
        return dx*dx*16+dy*dy*25<=14400 && dx*dx*169+dy*dy*225>=38025;
    }
    if letter==4 {return u>=8 && u<24;}
    if letter==3 {v=83-v;}
    let dist=render__abs(u-30);
    return render__abs(dist-v/4-3)<8 || (letter==1 && v>48 && v<62 && dist<18);
}
// The two irrigation districts have their own colour and code.
fn qh_display(x,y,east) {
    let accent=0x9de474;
    if east {accent=0xffac55;}
    if x<12 || y<12 || x>=244 || y>=244 {return 0x41665b;}
    if y<40 || y>217 {return 0x183734;}
    if y<44 || y>213 {return accent;}
    let u=x-38;let v=y-58;
    if u>=0 && u<180 && v>=0 && v<114 {
        let a=render__abs(u%100-40);let b=render__abs(v-57);
        let lit=a<=40 && a+b<86 && (a>24 || b>41);
        if u>=100 {
            if east {lit=b<8 || (lit && (b>41 || (u>140)==(v<57)));}
            else {lit=a<9 || (u<140 && u>112 && render__abs(140-u-v)<12);}
        }
        if lit {return 0xf3ffde;}
    }
    if x>=38 && x<218 && y>=189 && y<202 && (x-38)%18<14 {
        if x<152+east*34 {return accent;}return 0x284f43;
    }
    return 0x0b2827;
}
// Four strips on one shared atlas. Shade the leaf bases where the crown
// closes over them. The veins fork outwards and narrow towards the edge.
fn qh_blade(p,x,y,noise) {
    let strip=x/64;let k=render__abs(x%64-32);
    let rib=(y+72-k-k*k/62+(qy_grain(x,y,9)-128)/24)%23;
    let shade=noise/2+(qy_grain(x,y,11)-128)/10+en_min(48,y/3)-56;
    if strip==3 {
        // Fine radial streaks on each folded petal.
        shade=shade+(qy_grain(x,y/9,3)-128)/6-k/2;
        return qy_pixel(p,0xfff3e7,shade);
    }
    let c=0xd6e8ac;if strip==1 {c=0xf8f8c8;}if strip==2 {c=0xbfdcc5;}
    shade=shade-k/2+(qy_grain(x,y,4)-128)/12;
    if rib<3 {shade=shade+42-k;}
    if rib>20 {shade=shade-14;}
    if k<=1 {shade=shade+65-y/7;}
    if k>29 {shade=shade+12;}
    return qy_pixel(p,c,shade);
}
// Cedar slats. A shallow chamfer either side of the gap catches the light
// as the player walks by. Grain bends around the knots in each board.
fn qh_cedar(p,x,y,noise,normal) {
    let board=x/32;let u=x%32;let seed=qy_hash(board,2);
    let dx=u-9-seed%15;let dy=(y-54-qy_hash(board,3)*3/2)/4;
    let r=dx*dx+dy*dy;
    let wave=(qy_grain(x,y/6,12)-128)/18+dx*90/(r+32);
    let grain=qy_grain(144+x*3+wave,y/9,5)-128;
    let nail=7*(u-17)*(u-17)+(en_min(y,511-y)-23)*(en_min(y,511-y)-23);
    if normal {
        let tilt=grain/18;
        if u<4 {tilt= -68;}else if u>29 {tilt=68;}
        if nail<10 {tilt=(u-17)*17;}
        return qy_pixel(p,0x8080ff+tilt*65536,0);
    }
    let c=0xb17b51;
    let d=noise/2+grain/7+(seed-128)/7+(qy_grain(x,y/7,7)-128)/8;
    if r<30 {d=d-32+r;}
    if u<2 {c=0x291e18;d=noise/2;}else if u<4 {d=d+22;}else if u>29 {d=d-28;}
    if nail<13 {c=0x372d25;if nail<8 {c=0x988577;}d=noise/2;}
    return qy_pixel(p,c,d-en_max(0,40-en_min(y,511-y)));
}
// Leaf veins, enamel plate, cedar, cabinet labels and surface detail.
fn qh_map(e,kind) {
    let w=512;let h=512;
    if kind==2 {h=128;}
    if kind==1 || kind==4 || kind==5 || kind==8 {w=256;h=256;}
    let data=engine_buffer(w*h*4);if !data {qh_error=1;return 0;}
    let i=0;
    while i<w*h {
        let x=i%w;let y=i/w;let hash=qy_hash(x,y);let noise=(hash-128)/11;
        let c=0x9ba6a2;
        if kind==2 {
            c=0x09483c;noise=noise/2;
            if qh_print(x,y) {c=0xf3ffcf;if x<140 {c=0xc9f45d;}}
            if y>113 && y<119 && x>140 && x<478 {c=0xd4e996;}
        }else if kind==4 || kind==5 {c=qh_display(x,y,kind==5);noise=noise/3;}
        else if kind==7 {
            // Bark chips, grit and pale flecks of perlite in the soil.
            c=0x493227;noise=(hash-128)/4+(qy_grain(x,y,5)-128)/4;
            if qy_grain(x,y,2)>220 {noise=noise+61;}
            if qy_hash(x/2,y/7)<23 {noise=noise+26;}
            noise=noise-en_max(0,24-en_min(en_min(x,y),511-en_max(x,y)));
        }else if kind==8 {
            // Recessed, weather-streaked louvres on the end wall.
            c=0x526a70;noise=noise/2+(qy_grain(x,y/6,5)-128)/9;
            if y%16<3 {noise=noise-48;}else if y%16<5 {noise=noise+25;}
            if x<5 || x>250 {noise=noise-24;}
        }
        let p=data+i*4;
        if kind==1 {qh_blade(p,x,y,noise);}
        else if kind==3 || kind==6 {qh_cedar(p,x,y,noise,kind==6);}
        else {qy_pixel(p,c,noise);}
        i=i+1;
    }
    let tex=engine_texture(e,data,w,h);engine_buffer_free(data,w*h*4);
    if !tex {qh_error=1;}return tex;
}
// Paired leaflets grow from a continuous spine. Three triangles per
// leaflet are enough for a broad root, a bend and a fine hanging tip.
fn qh_fronds(e,coarse) {
    let stride=9;if coarse {stride=3;}
    let count=12*12*2*stride;
    let data=engine_buffer(count*32);if !data {return 0;}
    let i=0;
    while i<count {
        let blade=i/(24*stride);let row=i/(2*stride)%12;let side=1-2*(i/stride%2);
        let angle=blade*137508+qy_hash(blade,3)*84;
        let ca=fixed3_cos(angle);let sa=fixed3_sin(angle);
        let reach=937+blade%4*112;let height=1200+qy_hash(blade,5)*2;
        let bend=1250+qy_hash(blade,4);
        let width=(216+qy_hash(row,blade)/5)*fixed3_sin(7500+row*15000)/1000000;
        let k=i%stride;
        // Distant leaflets keep the outline and lose the inner crease.
        if coarse && k==1 {k=7;}
        let tip=k==7;let edge=k==1 || k>=4;
        let t=row*1000;
        if !edge {if k {t=t+1000;}}
        else if tip {t=t+580;}
        else if k==5 || k==8 {t=t+875;}else {t=t+138;}
        t=t/12;
        let d=width*edge*(5+6*tip)/11;
        let r=reach*t/1000+d*3/5;
        let y=t*(height-bend*t/1000)/1000-d*(230+tip*330)/1000;
        let offset=side*(d-7*(1-edge))+fixed3_sin(t*180)*(qy_hash(blade,9)-128)/1000000;
        let slope=2*bend*t/1000-height;let len=fixed3_root(slope*slope+reach*reach);
        let tilt=side*(130+edge*308+tip*420);
        let nx=slope*ca/len/1000-tilt*sa/1000000;
        let nz=slope*sa/len/1000+tilt*ca/1000000;
        let u=125+250*(blade%3)+side*edge*(56+tip*62);
        i=engine_vertex(data,i,(r*ca-offset*sa)/1000000,y,(r*sa+offset*ca)/1000000,
                        nx,reach*1000/len,nz,u,t);
    }
    let id=engine_mesh(e,data,count);engine_buffer_free(data,count*32);return id;
}
// Each crown is one shared mesh. The outer leaves arch down over the
// planter, the younger ones grow upright. Give each blade its own bend,
// sideways sweep and twist rather than rotating a flat fan.
fn qh_rosette(e,kind,coarse) {
    let leaves=16;let steps=8;
    if kind==2 {leaves=8;steps=6;}
    if coarse {steps=steps/2;}
    // At the stem and tip both edges meet the midrib. Each half blade
    // needs just one triangle in the first and last strips.
    let count=leaves*(steps-1)*12;
    let data=engine_buffer(count*32);if !data {return 0;}
    let i=0;let blade=0;
    while blade<leaves {
        let ring=blade%4;let age=qy_hash(blade,4);
        let a=blade*137508+qy_hash(blade,3)*84;
        let ca=fixed3_cos(a);let sa=fixed3_sin(a);
        let reach=316+ring*127+age/2;
        let height=1440-ring*138+qy_hash(blade,7);
        let width=121+qy_hash(blade,2)/3;let bend=1000+ring*55+age/2;
        let sweep=qy_hash(blade,9)-128;let twist=qy_hash(blade,6)-128;
        let strip=age%3;
        if kind==2 {
            width=86+age/6;reach=120+ring*56;sweep=sweep/4;
            height=820-ring*77+age/3;bend=485;strip=3;
        }
        let j=0;
        while j<steps*12 {
            let k=j%6;let side=1-2*(j/6%2);
            let edge=k==1 || k==2 || k==5;
            let row=j/12+(k==1 || k==4 || k==5);
            let t=row*1000/steps;
            let r=reach*t/1000;let y=t*(height-bend*t/1000)/1000;
            let arch=fixed3_sin(t*180);
            let spread=width*arch/1000000*(580+t)/1000;
            let roll=twist*(t-260)/250;
            let fold=205+qy_hash(blade,row)/3;
            if kind==2 {fold= -270;roll=roll/2;}
            let delta=edge*side*spread+sweep*arch/1000000;
            y=y-edge*spread*(fold+side*roll)/1000;
            let x=(r*ca-delta*sa)/1000000;let z=(r*sa+delta*ca)/1000000;
            if coarse {x=x*96/100;z=z*96/100;}
            let slope=2*bend*t/1000-height;
            let len=fixed3_root(slope*slope+reach*reach);
            let across=roll+side*fold*(1+4*edge)/3;
            let nx=slope*ca/len/1000-across*sa/1000000;
            let nz=slope*sa/len/1000+across*ca/1000000;
            if (j>=12 || k>=3) && (j<(steps-1)*12 || k<3) {
                let u=125+strip*250+edge*side*118;
                i=engine_vertex(data,i,x,y,z,nx,reach*1000/len,nz,u,t);
            }
            j=j+1;
        }
        blade=blade+1;
    }
    let id=engine_mesh(e,data,count);engine_buffer_free(data,count*32);return id;
}
fn qh_cluster(e,kind) {
    // At a distance keep every leaf, simplifying only its curvature.
    let near=qh_rosette(e,kind,0);let far=qh_rosette(e,kind,1);
    engine_lod(e,near,far,145);
    return near;
}
fn qh_grow(e,g,mesh,m,x,y,z,size,angle) {
    let n=qh_place(e,g,mesh,m,x,y,z);
    if mesh==qh_flower || (mesh==qh_foliage && size<490) {engine_flags(e,n,ENGINE_NO_SHADOW);}
    if !engine_scale(e,n,size) || !engine_rotation(e,n,0,angle,0) {qh_error=1;}
    return n;
}
fn qh_palm(e,g,x,y,z,h) {
    // Taper the trunk and model the collars left by old fronds in the
    // profile itself. No separate cylinders or rings around the stem.
    let rings=12;if qh_exterior {rings=5;}
    let bytes=(rings*2+3)*16;
    let profile=engine_buffer(bytes);if !profile {qh_error=1;return 0;}
    store64(profile,0);store64(profile+8,0);
    let i=0;
    while i<=rings {
        let p=profile+16+i*32;let r=161-48*i/rings+qy_hash(i,7)/16;
        let v=h*i/rings;
        store64(p,r);store64(p+8,v);
        if i<rings {store64(p+16,r+18);store64(p+24,v+45);}
        else {store64(p+16,0);store64(p+24,h);}
        i=i+1;
    }
    let trunk=engine_lathe(e,profile,2*rings+3,16);engine_buffer_free(profile,bytes);
    qh_place(e,g,trunk,qh_wood,x,y,z);
    qh_grow(e,g,qh_fern,qh_shade,x,y+h-30,z,1620,x*2);
    qh_grow(e,g,qh_fern,qh_jade,x,y+h+110,z,1390,x*3+49000);
    qh_grow(e,g,qh_foliage,qh_lime,x,y+h+155,z,1130,z*4);return 1;
}
// A pressed reflector and a bowl planter each replace a plain cylinder.
fn qh_fixture(e,bowl) {
    let p=engine_buffer(96);if !p {qh_error=1;return 0;}
    if bowl {
        en_vec(p,0,0,214);en_vec(p+24,0,318,64);
        en_vec(p+48,422,210,465);en_vec(p+72,395,0,395);
    }else {
        en_vec(p,0,0,534);en_vec(p+24,0,534,48);
        en_vec(p+48,268,237,112);en_vec(p+72,282,0,282);
    }
    let id=engine_smooth_lathe(e,p,6,20);engine_buffer_free(p,96);return id;
}
fn qh_basket(e,g,bowl,x,z,h) {
    qh_round(e,g,qh_frame,x,(h+10300)/2,z,19,10300-h);
    qh_rail(e,g,qh_frame,x,h,x-436,h-790,z,29);
    qh_rail(e,g,qh_frame,x,h,x+436,h-790,z,29);
    qh_place(e,g,bowl,qh_water,x,h-1110,z);
    qh_round(e,g,qh_gold,x,h-752,z,498,110);
    qh_grow(e,g,qh_fern,qh_jade,x,h-731,z,1010,z*44);
    qh_grow(e,g,qh_foliage,qh_lime,x,h-700,z,760,z*31);
    qh_grow(e,g,qh_flower,qh_pink,x,h-475,z,725,z*21);return 1;
}


// Service cabinets below the growing trays are solid cover. Flowers and
// fronds are deliberately low on the central beds to preserve sight lines.
fn qh_bed(e,x,z,w,d,h,kind) {
    quay_wall(x,z,w/2,d/2,h);
    let angle=0;
    if d>w {let t=w;w=d;d=t;angle=90000;}
    let g=qh_group(e,x,0,z,angle);let high=h>1500;
    let enamel=qh_chalk;if kind%3==1 {enamel=qh_water;}
    qh_box(e,g,qh_frame,0,120,0,w-156,240,d-156);
    qh_place(e,g,engine_rounded_box(e,w-60,h-290,d-60,80,2),enamel,0,h/2+40,0);
    qh_box(e,g,qh_frame,0,h-160,0,w-50,90,d-50);
    qh_place(e,g,engine_rounded_box(e,w,130,d,42,2),qh_chalk,0,h-65,0);
    qh_place(e,g,engine_plane(e,w-200,d-200,1,1),qh_clay,0,h+2,0);
    let s= -1;
    while s<=1 {
        qh_box(e,g,qh_panel,0,h/2+13,s*(d/2-36),w-426,h-566,46);
        qh_box(e,g,qh_gold,s*(w/2-152),h/2+13,0,62,h-444,d-36);
        qh_box(e,g,qh_frame,s*(w/2-21),h/2,0,32,h-540,d-392);
        qh_box(e,g,qh_lamp,s*(w/2-3),h-449,0,20,45,d-646);
        if high {
            let m=qh_west;if x>0 {m=qh_east;}
            let size=en_min(h-957,d-560);
            qh_sign(e,g,m,s*(w/2+2),h/2-57,0,size,size,90000*s);
            qh_box(e,g,qh_frame,0,h-453,s*(d/2-22),w-322,74,62);
            let wide=en_min(w-830,2432);
            qh_box(e,g,qh_chalk,0,h/2,s*d/2,wide+64,wide/4+64,60);
            qh_sign(e,g,qh_label,0,h/2,s*(d/2+34),wide,wide/4,(1-s)*90000);
        }
        s=s+2;
    }
    let count=w/575;let i=0;
    while i<count {
        let hash=qy_hash(i+kind,x+z);let px=(i*2+1-count)*(w-365)/count/2;
        let size=440+hash/2;let pos=d*(2*(i%2)-1)/5+qy_hash(i,x)-128;
        if high {size=1040+hash*2;}
        let m=qh_jade;if i%3==1 {m=qh_lime;}
        let leaf=qh_foliage;if i%3==2 {leaf=qh_fern;m=qh_shade;}
        qh_grow(e,g,leaf,m,px,h,pos,size,hash*1331);
        px=px+qy_hash(z,i)-128;
        qh_grow(e,g,qh_foliage,qh_jade,px,h,-pos,size*3/4,hash*2721);
        if i%2==kind%2 || !high {
            let bloom=qh_flame;if kind%2 {bloom=qh_pink;}
            qh_grow(e,g,qh_flower,bloom,px,h+size/3,-pos,size*3/4,hash*302);
        }
        i=i+1;
    }
    if high {qh_palm(e,g,(w/3)*(2*(kind%2)-1),h,0,1860+kind*240);}
    return 1;
}

// A barrel vault with an enamel bow at each bay and continuous purlins.
// The glazed roof and exterior plantings let the sun through.
fn qh_atrium(e) {
    // Keep the full-length glazing and purlins out of the local truss bounds.
    let roof=qh_group(e,0,0,0,0);let i=0;
    let shade=qh_fixture(e,0);let bowl=qh_fixture(e,1);
    while i<=16 {
        let a=i*11250;
        let x=16400*fixed3_cos(a)/1000000;let y=3600+8100*fixed3_sin(a)/1000000;
        qh_box(e,roof,qh_frame,x,y,0,92,114,43000);
        if i<16 {
            let u=16400*fixed3_cos(a+11250)/1000000;
            let v=3600+8100*fixed3_sin(a+11250)/1000000;
            qh_exterior=1;
            let p=qh_box(e,roof,qh_window,(x+u)/2,(y+v)/2+48,0,
                         fixed3_root((u-x)*(u-x)+(v-y)*(v-y)),20,43000);
            engine_rotation(e,p,0,0,fixed3_atan2_mdeg(v-y,u-x));qh_exterior=0;
            let z= -21400;let truss=0;
            while z<=21400 {
                if (z+21400)%(3*5350)==0 {truss=qh_group(e,0,0,0,0);}
                qh_rail(e,truss,qh_chalk,x,y-90,u,v-90,z,222);
                qh_rail(e,truss,qh_frame,x,y-545,u,v-545,z,86);
                qh_rail(e,truss,qh_gold,x,y-545+(i%2)*455,u,v-90-(i%2)*455,z,48);
                z=z+5350;
            }
        }
        i=i+1;
    }
    let s= -1;
    while s<=1 {
        let x=s*16300;let wall=qh_group(e,0,0,0,0);
        qh_box(e,wall,qh_chalk,x,385,0,420,770,42800);
        qh_box(e,wall,qh_water,x,782,0,520,136,42800);
        qh_box(e,wall,qh_window,x,2200,0,75,2800,42800);
        qh_box(e,wall,qh_frame,x,2440,0,130,96,42800);
        let z= -21400;let hanging=0;let garden=0;
        while z<=21400 {
            qh_box(e,wall,qh_chalk,x,1820,z,306,3640,302);
            qh_box(e,wall,qh_water,x,750,z,464,1500,428);
            if z<21400 {
                // Two adjacent bays share their lights and a hanging basket.
                // The outdoor plantings can leave the view independently.
                if z%10700==0 {
                    hanging=qh_group(e,0,0,0,0);garden=qh_group(e,0,0,0,0);
                }
                qh_box(e,wall,qh_frame,x,2100,z+2675,124,3000,95);
                qh_rail(e,wall,qh_chalk,x-s*40,2340,x-s*1130,6370,z,130);
                qh_round(e,hanging,qh_gold,s*5320,9530,z,28,2760);
                qh_place(e,hanging,shade,qh_frame,s*5320,7894,z);
                qh_round(e,hanging,qh_lamp,s*5320,7882,z,455,39);
                if z%10700 {qh_basket(e,hanging,bowl,s*9190,z,5420+qy_hash(z/100,s)*4);}
                qh_exterior=1;
                let b=0;
                while b<4 {
                    let k=qy_hash(b+20,z/100);let m=qh_jade;
                    if k>120 {m=qh_shade;}
                    qh_grow(e,garden,qh_foliage,m,x+s*6000,175,z+630+b*1350,3760+k*10,k*1040);
                    b=b+1;
                }
                qh_palm(e,garden,x+s*7700,200,z+2800,4190+qy_hash(4,z/100)*12);
                qh_exterior=0;
            }
            z=z+5350;
        }
        s=s+2;
    }
    return 1;
}

// At each end of the house a pair of automatic doors sits below the
// sample archive, set back from the play boundary.
fn qh_archive(e,z,angle) {
    let g=qh_group(e,0,0,z,angle);
    qh_box(e,g,qh_chalk,0,1510,-370,32900,3020,610);
    qh_box(e,g,qh_frame,0,3160,-100,32700,280,640);
    qh_box(e,g,qh_water,0,4480,-380,30700,2420,580);
    qh_box(e,g,qh_frame,0,5720,-100,30700,310,720);
    qh_box(e,g,qh_chalk,0,5910,-100,30600,72,671);
    qh_box(e,g,qh_frame,0,2450,120,5610,4900,510);
    qh_box(e,g,qh_chalk,0,4090,391,5280,1470,72);
    qh_sign(e,g,qh_label,0,4090,430,5150,1310,0);
    qh_box(e,g,qh_lamp,0,2930,410,4890,94,58);
    let s= -1;
    while s<=1 {
        qh_box(e,g,qh_water,s*1200,1380,370,2300,2760,72);
        qh_box(e,g,qh_frame,s*1200,1790,410,1880,1300,52);
        qh_box(e,g,qh_metal,s*1200,1790,440,1690,1110,40);
        qh_box(e,g,qh_gold,s*2590,1310,380,171,2620,90);
        qh_box(e,g,qh_lamp,s*260,1280,501,53,660,128);
        let x=4410;
        while x<=14500 {
            qh_box(e,g,qh_frame,s*x,1660,-15,2770,1860,158);
            qh_box(e,g,qh_metal,s*x,1660,76,2540,1620,40);
            qh_box(e,g,qh_metal,s*x,4470,-52,2720,1680,125);
            qh_box(e,g,qh_frame,s*x,3130,60,106,4760,120);
            qh_box(e,g,qh_chalk,s*(x-1480),2830,0,263,5660,355);
            qh_box(e,g,qh_gold,s*(x-1480),1440,101,103,2880,211);
            x=x+2960;
        }
        let i=0;
        while i<5 {
            x=1540+i*2920;
            let h=fixed3_root(16400*16400-x*x)*81/164-2270;
            qh_box(e,g,qh_frame,s*x,5900+h/2,-117,74,h,113);
            qh_box(e,g,qh_window,s*x,5900+h/2,-197,2990,h,48);
            i=i+1;
        }
        s=s+2;
    }
    return 1;
}
fn qh_floor(e) {
    let tile=qmat_floor(e,0xf7fffb,754,4,4);
    let p=engine_plane(e,4100,4300,1,1);let g=qh_group(e,0,0,0,0);
    qh_exterior=1;
    qh_box(e,g,qh_shade,0,-230,0,66000,205,49000);
    let x= -14350;
    while x<16000 {
        let z= -19350;
        while z<21000 {qh_place(e,g,p,tile,x,0,z);z=z+4300;}
        x=x+4100;
    }
    let s= -1;
    while s<=1 {
        qh_box(e,g,qh_frame,s*1890,0,0,128,6,42600);
        qh_box(e,g,qh_gold,s*1740,0,0,62,6,42600);
        qh_box(e,g,qh_chalk,s*15600,0,0,154,6,42600);
        qh_box(e,g,qh_water,0,0,s*15100,31200,6,130);
        let z= -20250;
        while z<21000 {
            qh_box(e,g,qh_chalk,s*1590,0,z,85,6,760);z=z+1500;
        }
        s=s+2;
    }
    qh_exterior=0;return 1;
}
fn qh_leaf(e,colour,texture) {
    return engine_translucency(e,engine_pbr(e,colour,0,542,30,0,texture),390);
}
fn quay_greenhouse(e) {
    qh_exterior=0;qh_error=0;
    if !qy_sky(e) || !engine_sun(e,-800,965,225,475,1440) ||
       !engine_sun_colour(e,0xffedcc) {return 0;}
    let paint=qy_map(e,1,0xf2f1e9);let vein=qh_map(e,1);
    qh_chalk=engine_pbr(e,0xfffaeb,90,480,112,0,paint);
    qh_frame=engine_pbr(e,0x183535,185,540,80,0,paint);
    qh_metal=engine_pbr(e,0xffffff,425,390,110,0,qh_map(e,8));
    qh_water=engine_pbr(e,0x147974,130,450,114,0,paint);
    qh_gold=engine_pbr(e,0xf9b446,244,532,125,0,paint);
    qh_clay=engine_pbr(e,0xffffff,0,930,0,0,qh_map(e,7));
    qh_lamp=engine_pbr(e,0xffe6ba,0,750,0,1700,0);
    qh_wood=engine_pbr(e,0x987045,0,790,0,0,qy_map(e,2,0xf0e3c9));
    qh_window=engine_surface(e,0x8acfdc,42,0,75,280);
    qh_label=engine_pbr(e,0xffffff,35,610,0,136,qh_map(e,2));
    qh_panel=engine_maps(e,engine_pbr(e,0xffffff,0,590,36,0,qh_map(e,3)),qh_map(e,6),0);
    qh_west=engine_pbr(e,0xffffff,0,535,140,188,qh_map(e,4));
    qh_east=engine_pbr(e,0xffffff,0,535,140,188,qh_map(e,5));
    qh_lime=qh_leaf(e,0x9ab958,vein);qh_jade=qh_leaf(e,0x639c59,vein);
    qh_shade=qh_leaf(e,0x32774e,vein);qh_pink=qh_leaf(e,0xff5793,vein);
    qh_flame=qh_leaf(e,0xff8a41,vein);
    qh_foliage=qh_cluster(e,0);qh_fern=qh_fronds(e,0);qh_flower=qh_cluster(e,2);
    engine_lod(e,qh_fern,qh_fronds(e,1),156);
    qh_floor(e);qh_atrium(e);
    qh_archive(e,-21500,0);qh_archive(e,21500,180000);
    qh_bed(e,-5630,10950,6300,2150,2380,1);
    qh_bed(e,5450,10700,5300,2300,2280,2);
    qh_bed(e,-6800,4400,2600,5850,1030,3);
    qh_bed(e,-11800,6800,3100,2400,2900,4);
    qh_bed(e,10900,2100,4700,2400,2550,3);
    qh_bed(e,4350,3150,2350,5400,1080,2);
    qh_bed(e,-2180,6550,3400,1520,950,2);
    qh_bed(e,-4750,-3600,6950,2350,2470,2);
    qh_bed(e,5700,-4600,3400,2800,2430,1);
    qh_bed(e,-12400,-9400,2800,6900,1100,0);
    qh_bed(e,-6410,-10670,3640,4300,2500,3);
    qh_bed(e,-6530,-14600,4600,1660,1100,3);
    qh_bed(e,8500,-11100,6500,2200,2630,4);
    qh_bed(e,12500,-14500,2800,2500,900,0);
    qh_bed(e,12400,12100,2100,4600,1130,1);
    qh_bed(e,2350,-8600,3100,1400,1130,1);
    return !qh_error;
}
