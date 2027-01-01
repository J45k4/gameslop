// Multitouch commands. Keep physical keys separate so lifting one finger
// never cancels a held key or the input from a second finger.
import "menus.flex";

global touch_mode=0;
global contacts=0;
global touches=0;
global pad_x=0;
global pad_y=0;
global pad_id=0;
global touch_bits=0;

global PAD=1;
global PAN=2;
global FIRE=3;
global GAS=4;
global REVERSE=5;
global BRAKE=6;
global JUMP=7;
global USE=8;
global AIM=9;
global SWITCH=10;
global RELOAD=11;
global BEEP=12;

fn use_touch(on) {touch_mode=on;return 0;}
fn touch_clear() {
    pad_id=0;pad_x=0;pad_y=0;touch_bits=0;touches=0;
    if contacts {
        let i=0;
        while i<10 {put(contacts,i*4,0);i=i+1;}
    }
    return 0;
}
fn touch_held(k) {
    if !touches {return 0;}
    if k==87 {return pad_y< -23 || (touch_bits&(1<<GAS))!=0;}
    if k==83 {return pad_y>28 || (touch_bits&(1<<REVERSE))!=0;}
    if k==65 {return pad_x< -21;}
    if k==68 {return pad_x>21;}
    if k==16 {return sq(pad_x)+sq(pad_y)>sq(81);}
    if k==32 {return (touch_bits&(1<<BRAKE))!=0;}
    if k==74 {return (touch_bits&(1<<FIRE))!=0;}
    return 0;
}
fn circle_at(x,y,a,b,r) {return sq(x-a)+sq(y-b)<=sq(r);}
fn touch_action(x,y) {
    if circle_at(x,y,1189,616,82) {if car_id {return GAS;}return FIRE;}
    if circle_at(x,y,1033,608,69) {if car_id {return BRAKE;}return JUMP;}
    if circle_at(x,y,1193,455,71) {if car_id {return REVERSE;}return AIM;}
    if circle_at(x,y,1047,456,62) {if car_id {return FIRE;}return RELOAD;}
    if circle_at(x,y,908,528,61) {if car_id {return BEEP;}return SWITCH;}
    if circle_at(x,y,1194,308,63) {return USE;}
    if !pad_id && x<438 && y>340 {return PAD;}
    return PAN;
}
fn read_fingers() {
    let i=0;touch_bits=0;touches=0;
    while i<10 {
        let p=contacts+32*i;
        if get(p,0) {touch_bits=touch_bits | (1<<get(p,1));touches=touches+1;}
        i=i+1;
    }
    return touches;
}
fn pad_move(x,y) {
    let dx=x-168;let dy=y-529;
    let length=max2(102,length2(dx,dy));
    pad_x=dx*102/length;pad_y=dy*102/length;return 0;
}
fn single_key(k) {key(k,1);key(k,0);return 1;}
// phase 0 starts a contact, 1 moves it, 2 releases or cancels it.
fn touch(id,phase,x,y) {
    touch_mode=1;
    if !contacts || id<0 {return 0;}
    let i=0;let slot=0;let blank=0;id=id+1;
    while i<10 {
        let p=contacts+i*32;
        if get(p,0)==id {slot=p;}
        if !get(p,0) && !blank {blank=p;}
        i=i+1;
    }
    if phase==2 {
        if id==pad_id {pad_id=0;pad_x=0;pad_y=0;}
        if slot {put(slot,0,0);read_fingers();}
        return 0;
    }
    if phase==1 {
        if !slot || !active() {return 0;}
        let action=get(slot,1);
        if action==PAN || action==FIRE {
            look((x-get(slot,2))*2,(y-get(slot,3))*2);
        }
        if action==PAD {pad_move(x,y);}
        put(slot,2,x);put(slot,3,y);return 1;
    }
    if !active() {return menu_click(x,y,0);}
    if within(x,y,947,12,126,87) {return set_menu(1);}
    if within(x,y,816,12,131,87) {return single_key(67);}
    if within(x,y,0,0,410,124) {return set_menu(3);}
    if circle_at(x,y,124,224,110) {return set_menu(2);}
    if down_ms || !blank || slot {return 0;}
    if within(x,y,429,573,416,88) && car_id && service_here() {return single_key(71);}
    let a=touch_action(x,y);
    if a==USE {return single_key(69);}
    if a==SWITCH {return single_key(81);}
    if a==RELOAD {return single_key(82);}
    if a==BEEP {return single_key(72);}
    if a==AIM {zoom=!zoom;return 1;}
    if a==JUMP {want_jump=1;return 1;}
    if a==FIRE {tap_fire=1;}
    if a==PAD {pad_id=id;pad_move(x,y);}
    put(blank,0,id);put(blank,1,a);put(blank,2,x);put(blank,3,y);
    read_fingers();return 1;
}
fn touch_button(x,y,r,label,action) {
    let bg=ink;let fg=paper;
    if action==GAS || (action==FIRE && !car_id) {bg=sand;fg=ink;}
    if (touch_bits&(1<<action)) || (action==AIM && zoom) {bg=aqua;fg=ink;}
    disc(x,y,r,bg,194);ring(x,y,r,fg,2);
    center(2,label,x,y-9,fg);return 1;
}
fn touch_status() {
    map_draw(1);
    let hp_c=aqua;if hp<36 {hp_c=coral;}
    rect(39,327,171,13,ink,205);rect(42,330,165*hp/100,7,hp_c,255);
    text(3,district(px,pz),236,167,paper);
    text(8,"TAP MAP",236,199,muted_text);
    right_text(7,join("$",num(cash)),1242,34,paper);
    if heat {right_text(8,join(join("PATROL   ",num(1+chase_ms/1000)),"s"),1242,78,coral);}
    if car_id {
        right_text(8,car_name(get(car_id,MODEL)),1241,151,sand);
        right_text(7,join(num(speed_kmh(car_id))," km/h"),1241,180,paper);
    }else {
        let name=weapon_name();if reload_ms {name="RELOADING";}
        right_text(8,name,1241,151,sand);
        right_text(7,join(num(rounds()),join(" / ",num(reserve()))),1241,180,paper);
    }
    return 1;
}
fn touch_hud() {
    if !navigation() && !finish_ms {
        rect(33,31,171,60,ink,188);center(3,"Jobs",118,49,paper);
    }
    rect(834,31,100,60,ink,181);center(2,"View",884,51,paper);
    rect(951,31,110,60,ink,181);center(2,"Pause",1006,51,paper);
    disc(168,529,114,ink,104);ring(168,529,114,paper,2);
    disc(168+pad_x,529+pad_y,48,paper,152);
    if !pad_id {
        let legend="MOVE";if car_id {legend="STEER";}
        center(8,legend,168,521,ink);
    }
    if car_id {
        touch_button(1189,616,71,"GAS",GAS);
        touch_button(1033,608,59,"BRAKE",BRAKE);
        touch_button(1193,455,56,"REV",REVERSE);
        touch_button(1047,456,51,"FIRE",FIRE);
        touch_button(908,528,48,"HORN",BEEP);
        touch_button(1194,308,52,"EXIT",USE);
    }else {
        touch_button(1189,616,71,"FIRE",FIRE);
        touch_button(1033,608,59,"JUMP",JUMP);
        touch_button(1193,455,56,"AIM",AIM);
        touch_button(1047,456,51,"RELOAD",RELOAD);
        touch_button(908,528,48,"SWAP",SWITCH);
        if near_car() {touch_button(1194,308,52,"DRIVE",USE);}
    }
    if note_ms {banner(note,0);}
    else if car_id && service_here() && speed_kmh(car_id)<3 {banner("Tap to respray   /   $100",0);}
    else if world_ms<9200 {
        if car_id {banner("Steer left or right   /   Hold GAS",0);}
        else {banner("Drag to look around",0);}
    }
    if diagnostics {debug_line();}
    return 1;
}
