// The page implements only canvas primitives. Layout, map projection and
// every interaction live here and in the Flexscript simulation.
import "jobs.flex";

global ink=0x101d28;
global paper=0xfff8e9;
global sand=0xffc15d;
global aqua=0x68e4c4;
global coral=0xff6952;
global muted_text=0xacbdc4;
global txt=0;
global txt_index=0;
global m_x=0;
global m_z=0;
global m_left=0;
global m_top=0;
global m_scale=0;
global m_small=0;
global slow_frames=0;
global intro=1;
global go_back=0;

fn buffer_text() {
    txt_index=(txt_index+1)%32;
    return txt+txt_index*144;
}
fn join(a,b) {
    let dst=buffer_text();let i=0;let j=0;
    while i<143 && load8(a+i) {store8(dst+i,load8(a+i));i=i+1;}
    while i<143 && load8(b+j) {store8(dst+i,load8(b+j));j=j+1;i=i+1;}
    store8(dst+i,0);return dst;
}
fn num(n) {
    let p=buffer_text()+46;let value=abs1(n);store8(p,0);
    p=p-1;store8(p,48+value%10);value=value/10;
    while value {p=p-1;store8(p,48+value%10);value=value/10;}
    if n<0 {p=p-1;store8(p,45);}
    return p;
}
fn pad(n) {if n<10 {return join("0",num(n));}return num(n);}
fn timer(t) {
    return join(join(num(t/60000),":"),join(pad(t/1000%60),join(".",num(t/100%10))));
}
fn rect(x,y,w,h,c,a) {
    if w<1 || h<1 {return 0;}
    return syscall(101,x,y,w,h,c,a);
}
fn line(x1,y1,x2,y2,c,w) {return syscall(102,x1,y1,x2,y2,c,w);}
fn text(font,s,x,y,c) {return syscall(103,font,s,x,y,c,255);}
fn measure(font,s) {return syscall(104,font,s,0,0,0,0);}
fn center(font,s,x,y,c) {return text(font,s,x-measure(font,s)/2,y,c);}
fn right_text(font,s,x,y,c) {return text(font,s,x-measure(font,s),y,c);}
fn disc(x,y,r,c,a) {return syscall(105,x,y,r,c,a,0);}
fn ring(x,y,r,c,w) {return syscall(105,x,y,r,c,255,w);}
fn fade(x,y,w,h,c,a) {return syscall(106,x,y,w,h,c,a);}
fn logo(x,y,w) {return syscall(107,x,y,w,0,0,0);}
fn keycap(x,y,k) {
    let w=max2(23,measure(1,k)+12);
    rect(x,y,w,22,paper,240);center(1,k,x+w/2,y+4,ink);return w;
}
fn arrow(x,y,a,s,c) {
    let dx=sin1(a);let dz= -cos1(a);
    let u=x+dx*s/1000;let v=y+dz*s/1000;
    let x1=x-dx*s/1800;let y1=y-dz*s/1800;
    let d=dz*s/1600;let r=dx*s/1600;
    line(x1+d,y1-r,u,v,c,max2(2,s/3));line(x1-d,y1+r,u,v,c,max2(2,s/3));
    line(x,y,u,v,c,max2(2,s/3));return 1;
}
fn map_x(x) {return m_left+(x-m_x)*m_scale/1000000;}
fn map_z(z) {return m_top+(z-m_z)*m_scale/1000000;}
fn map_w(d) {return max2(1,d*m_scale/1000000);}
fn map_box(x,z,w,d,c) {
    let u=map_x(x-w/2);let v=map_z(z-d/2);
    let a=map_x(x+w/2);let b=map_z(z+d/2);
    if m_small && (a<m_left-96 || b<m_top-96 || u>m_left+96 || v>m_top+96) {return 0;}
    return rect(u,v,max2(1,a-u),max2(1,b-v),c,255);
}
fn map_dot(x,z,r,c) {
    let u=map_x(x);let v=map_z(z);
    if m_small && sq(u-m_left)+sq(v-m_top)>sq(93) {return 0;}
    disc(u,v,r+2,ink,245);return disc(u,v,r,c,255);
}
fn map_cross(x,z) {
    let u=map_x(x);let v=map_z(z);
    if m_small && sq(u-m_left)+sq(v-m_top)>sq(87) {return 0;}
    let r=9;if m_small {r=7;}
    disc(u,v,r+1,ink,255);disc(u,v,r,aqua,255);
    rect(u-5,v-1,10,3,ink,255);rect(u-1,v-5,3,10,ink,255);return 1;
}
fn map_setup(small) {
    m_small=small;
    if small {
        m_x=px;m_z=pz;m_left=122;m_top=562;m_scale=935;
        if touch_mode {m_left=124;m_top=224;}
        if car_id {m_scale=665;}
    }else {
        m_x= -163000;m_z=0;m_left=427;m_top=379;m_scale=760;
    }
    return 1;
}
fn map_draw(small) {
    map_setup(small);let land=0x344953;let road=0x8a9b9e;let water=0x1b5467;
    if small {
        disc(m_left,m_top,93,0x0a141d,219);ring(m_left,m_top,90,paper,1);
        syscall(108,m_left,m_top,87,0,0,0);
        disc(m_left,m_top,90,water,248);
    }else {
        rect(37,111,778,536,water,255);
    }
    map_box(0,0,618000,618000,land);map_box(QUAY,0,216000,322000,land);
    let i= -3;
    while i<=3 {
        map_box(i*BLOCK,0,13500,591000,road);map_box(0,i*BLOCK,591000,13500,road);
        i=i+1;
    }
    map_box(-576000,0,14200,204000,road);map_box(-444000,0,14200,204000,road);
    map_box(-432000,-96000,288000,16400,road);map_box(-432000,96000,288000,16400,road);
    map_box(240000,144000,70000,70000,0x4f7961);
    map_box(-48000,-144000,70000,70000,0x4f7961);
    map_box(144000,-240000,70000,70000,0x4f7961);
    map_box(-240000,144000,70000,70000,0x4f7961);
    let b=solids;let end=b+solid_count*40;
    while b<end {
        let w=get(b,2)-get(b,0);let h=get(b,3)-get(b,1);
        if w>6100 && h>6100 {
            map_box(get(b,0)+w/2,get(b,1)+h/2,w,h,0x243640);
        }
        b=b+40;
    }
    if !small {
        center(1,"BREAKWATER",map_x(QUAY),map_z(-34000),paper);
        center(1,"CIVIC CENTER",map_x(0),map_z(47000),paper);
        center(1,"PALM STRAND",map_x(232000),map_z(-43000),paper);
        center(1,"SOUTH MARINA",map_x(-46000),map_z(236000),paper);
        center(1,"OLD TOWN",map_x(69000),map_z(144000),paper);
        center(1,"VISTA HEIGHTS",map_x(64000),map_z(-149000),paper);
        center(1,"WEST END",map_x(-212000),map_z(34000),paper);
        center(1,"MISTRAL PARK",map_x(-97000),map_z(-240000),paper);
    }
    i=0;
    while i<fleet_size {
        let v=car(i);
        if get(v,DRIVER)==0 {map_dot(get(v,VX),get(v,VZ),3,0xe6e1d1);}
        if get(v,DRIVER)==3 {map_dot(get(v,VX),get(v,VZ),5,0x5ca7ff);}
        i=i+1;
    }
    i=sentries;
    while i<population {
        let a=actor(i);
        if get(a,A_HP)>0 {map_dot(get(a,AX),get(a,AZ),4,coral);}
        i=i+1;
    }
    map_cross(144000,144000);map_cross(-240000,-48000);map_cross(48000,240000);
    if navigation() {
        let u=map_x(goal_x);let v=map_z(goal_z);let d=length2(u-m_left,v-m_top);
        if small && d>77 {u=m_left+(u-m_left)*77/d;v=m_top+(v-m_top)*77/d;}
        disc(u,v,8,ink,255);disc(u,v,5,sand,255);ring(u,v,10,sand,2);
    }
    let cx=map_x(px);let cy=map_z(pz);
    disc(cx,cy,12,ink,232);arrow(cx,cy,yaw,10,0xffffff);
    if small {
        syscall(109,0,0,0,0,0,0);
        disc(m_left,m_top-88,10,ink,241);center(1,"N",m_left,m_top-95,paper);
    }
    return 1;
}
fn objective_hud() {
    if !navigation() && !finish_ms {
        if world_ms<22000 && !touch_mode {
            rect(33,31,217,40,ink,205);
            keycap(43,40,"F");text(2,"Jobs",76,41,paper);
            rect(132,41,1,20,paper,70);keycap(148,40,"M");text(2,"Map",181,41,paper);
        }
        return 0;
    }
    if finish_ms {
        rect(33,31,363,85,ink,223);rect(33,31,5,85,aqua,255);
        text(1,"JOB COMPLETE",54,44,aqua);
        text(4,contract(last_job),52,66,paper);
        right_text(3,join("+$",num(job_reward)),378,69,sand);
        return 0;
    }
    rect(33,31,365,86,ink,212);rect(33,31,4,86,sand,255);
    let name=contract(mission);if !mission {name="Waypoint";}
    text(3,name,52,43,sand);
    let task=next_task();
    if mission==1 && stage {
        task=join(join("Gate ",num(stage))," / 8");
        right_text(3,timer(max2(0,110000-mission_ms)),380,43,paper);
    }
    if mission==3 && stage==1 {task=join(task,join("   ",join(num(min2(guard_count,5))," / 5")));}
    if mission==4 && stage {
        let n=0;let j=0;
        while j<6 {n=n+((target_mask>>j)&1);j=j+1;}
        task=join(task,join("    ",join(num(n)," / 6")));
    }
    text(2,task,52,82,paper);
    if mission==4 && stage {return 1;}
    let d=length2(px-goal_x,pz-goal_z);let relative=angle(bearing(goal_x-px,goal_z-pz)-yaw);
    let x=640+clamp(relative*4/1000,-188,188);
    let y=71;
    if abs1(relative)<53000 {
        let depth=max2(1,((goal_x-cam_x)*sin1(yaw)-(goal_z-cam_z)*cos1(yaw))/1000);
        let horizontal=((goal_x-cam_x)*cos1(yaw)+(goal_z-cam_z)*sin1(yaw))/1000;
        let vertical=2200-cam_y;
        let z=depth*cos1(pitch)+vertical*sin1(pitch);
        if z>0 {
            x=clamp(640+horizontal*(360*focal/1000)/z,78,1202);
            y=clamp(347-(vertical*cos1(pitch)-depth*sin1(pitch))*(360*focal/1000000)/z,99,560);
        }
    }
    if mission==3 && stage==1 && d<34000 {return 1;}
    let s=join(num(d/1000)," m");let w=measure(2,s)+34;
    rect(x-w/2,y-14,w,29,ink,225);center(2,s,x,y-9,paper);
    if abs1(relative)>=53000 {
        let sign=1;if relative<0 {sign= -1;}
        arrow(x+sign*(w/2+17),y,90000*sign,11,sand);
    }else {
        line(x-8,y+20,x,y+28,sand,4);line(x+8,y+20,x,y+28,sand,4);
    }
    return 1;
}
fn status_hud() {
    if touch_mode {return touch_status();}
    map_draw(1);
    let hcolour=aqua;if hp<36 {hcolour=coral;}
    rect(40,662,164,9,ink,236);rect(43,664,158*hp/100,5,hcolour,255);
    text(7,district(px,pz),225,611,paper);
    if car_id {text(8,car_name(get(car_id,MODEL)),226,647,sand);}
    else {text(8,"PORT SETA",226,647,0xe3e9e9);}
    right_text(7,join("$",num(cash)),1242,34,paper);
    if heat {
        let i=0;
        while i<3 {
            let c=ink;if i<heat {c=coral;if (world_ms/300)%2 && chase_ms>3000 {c=sand;}}
            rect(1146+i*33,78,29,7,c,241);i=i+1;
        }
        right_text(8,join(join("PATROL   ",num(1+chase_ms/1000)),"s"),1242,94,paper);
    }
    if car_id {
        let speed=speed_kmh(car_id);
        let gear="D";if get(car_id,SPEED)<0 {gear="R";}else if speed==0 {gear="N";}
        let c=paper;if get(car_id,BRAKING) {c=coral;}
        right_text(6,num(speed),1170,587,paper);
        text(3,gear,1186,602,c);text(8,"KM/H",1187,631,paper);
        rect(1049,664,183,6,ink,190);
        rect(1049,664,min2(183,speed*183/160),6,sand,255);
    }
    if !car_id || zoom || draw_ms || reload_ms {
        let y=595;if car_id {y=494;}
        right_text(8,weapon_name(),1234,y-15,sand);
        right_text(9,num(rounds()),1176,y+5,paper);
        text(8,join("/ ",num(reserve())),1184,y+29,paper);
        if reload_ms {
            rect(1103,y+63,132,5,ink,200);
            rect(1103,y+63,132-132*reload_ms/(1040+weapon*355),5,sand,255);
            right_text(8,"RELOADING",1233,y+77,paper);
        }
    }
    return 1;
}
fn reticle() {
    if car_id && !zoom && !draw_ms {return 0;}
    let x=640;let y=360;let gap=6+kick/120+walk_speed/2200;
    if zoom {gap=max2(4,gap-2);}
    if !zoom && !draw_ms && !car_id {disc(x,y,3,ink,180);disc(x,y,2,paper,227);return 1;}
    let c=paper;if hit_ms {c=sand;if kill_mark {c=coral;}}
    let i=0;
    while i<4 {
        let a=i*90000+45000*(hit_ms>0);
        let u=sin1(a);let v=cos1(a);
        let ax=x+gap*u/1000;let ay=y+gap*v/1000;
        let bx=x+(gap+7)*u/1000;let by=y+(gap+7)*v/1000;
        line(ax,ay,bx,by,ink,4);line(ax,ay,bx,by,c,2);
        i=i+1;
    }
    disc(x,y,2,c,252);return 1;
}
fn banner(s,k) {
    let extra=0;if k {extra=37;}
    let w=measure(2,s)+extra+42;
    rect(640-w/2,591,w,46,ink,221);
    if k {keycap(655-w/2,603,k);}
    center(2,s,640+extra/2,604,paper);return 1;
}
fn debug_line() {
    let backend="WebGPU";if engine_backend(world)==ENGINE_WEBGL2 {backend="WebGL 2";}
    if engine_backend(world)==ENGINE_SOFTWARE {backend="Software";}
    let s=join(backend,join("   ",join(num(fps)," FPS   ")));
    s=join(s,join(num(engine_width(world)),join(" x ",num(engine_height(world)))));
    s=join(s,join("   draws ",num(engine_stat(world,ENGINE_BATCHES))));
    s=join(s,join("   triangles ",num(engine_stat(world,ENGINE_TRIANGLES))));
    s=join(s,join("   nodes ",num(engine_count(world))));
    s=join(s,join("   position ",join(num(px/1000),join(", ",num(pz/1000)))));
    rect(175,689,930,26,ink,225);center(1,s,640,695,paper);return 1;
}
fn live_hud() {
    fade(0,0,1280,145,ink,110);fade(0,720,1280,-164,ink,141);
    if hurt_ms {
        rect(0,0,1280,720,0x961716,hurt_ms/6);
        let a=angle(damage_dir-yaw);
        arrow(640+sin1(a)*88/1000,360-cos1(a)*88/1000,a,16,coral);
    }
    if impact {rect(0,0,1280,720,0xfcd3a2,impact/3);}
    if down_ms {
        rect(0,0,1280,720,ink,151);center(6,"KNOCKED OUT",640,290,paper);
        center(3,"Returning to Palm Strand",640,385,sand);return 1;
    }
    status_hud();objective_hud();reticle();
    if touch_mode {return touch_hud();}
    if note_ms {banner(note,0);}
    else if !car_id {
        let v=near_car();
        if v && !zoom && !draw_ms {banner(join("Drive   /   ",car_name(get(v,MODEL))),"E");}
        else if mission && mission<3 && !v {banner("Find a parked car on the map","M");}
    }else if speed_kmh(car_id)<3 && service_here() {banner("Respray and lose patrol   /   $100","G");}
    else if speed_kmh(car_id)<3 && !mission {banner("Leave vehicle","E");}
    if world_ms<16300 && !note_ms && !mission && !zoom && !draw_ms {
        let hint="WASD   Move     •     Shift   Sprint     •     Click to aim & fire";
        if car_id {hint="WASD   Drive     •     Space   Handbrake     •     C   Camera";}
        center(8,hint,640,666,paper);
    }
    if diagnostics {debug_line();}
    return 1;
}
