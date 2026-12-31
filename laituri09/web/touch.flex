// Match touches by identifier so one thumb can keep moving while another
// leaves the screen. Positive actions use the game's regular key bindings.
global qw_touch_mode=0;
global qw_contacts=0;
global qw_move= -1;
global qw_look= -2;
global qw_fire= -3;
global qw_aim= -4;
fn qw_touch_ready() {
    // Joining from the browser dialog can draw the pads before the
    // canvas has received a touch event.
    if !qw_contacts {
        let p=alloc(256);if p<=0 {return 0;}
        qw_contacts=h_zero(p,256);
    }
    qw_touch_mode=1;return 1;
}

fn qw_release_touches() {
    if qw_contacts {h_zero(qw_contacts,256);}
    return 0;
}
fn qw_contact(action) {
    let p=qw_contacts;
    while p<qw_contacts+256 {
        if load64(p)==action {return p;}
        p=p+32;
    }
    return 0;
}
fn qw_pad(draw,x,y,cx,cy,r,action,label) {
    if !draw {
        let dx=x-cx;let dy=y-cy;
        return dx*dx+dy*dy<=(r+6)*(r+6);
    }
    let p=qw_contact(action);let line=q_paper;
    if p {line=q_teal;}
    qw_circle(cx,cy,r,q_ink,line);
    if action==qw_move {
        let dx=0;let dy=0;
        if p {
            dx=load64(p+16)-cx;dy=load64(p+24)-cy;
            let scale=en_max(60,en_max(en_max(dx,-dx),en_max(dy,-dy)));
            dx=dx*52/scale;dy=dy*52/scale;
        }
        qw_circle(cx+dx,cy+dy,36,line,line);
    }else if action==41 {
        q_rect_at(cx-12,cy-15,8,30,line,245);q_rect_at(cx+4,cy-15,8,30,line,245);
    }else {q_center(q_label,label,cx,cy-10,line);}
    return 0;
}
fn qw_controls(draw,x,y) {
    if qw_pad(draw,x,y,938,54,39,41,0) {return 41;}
    if qw_pad(draw,x,y,156,464,112,qw_move,0) {return qw_move;}
    if qw_pad(draw,x,y,338,541,57,6,"KYYKKY") {return 6;}
    if qw_pad(draw,x,y,1144,470,82,qw_fire,"AMMU") {return qw_fire;}
    if qw_pad(draw,x,y,994,384,58,qw_aim,"TÄHTÄÄ") {return qw_aim;}
    if qw_pad(draw,x,y,983,538,58,21,"LATAA") {return 21;}
    if qw_pad(draw,x,y,1190,296,58,44,"HYPPY") {return 44;}
    if q_duel && qn_teams() && qw_pad(draw,x,y,828,538,57,8,"KÄYTÄ") {return 8;}
    if q_training() && x<265 && y>=620 {return 8;}
    if q_duel && x>=1030 && y<=100 {return 43;}
    if x>=q_ammo_left && y>=610 {return 20;}
    return qw_look;
}
fn qw_stick(x,y,down) {
    q_key(4,down && x<132,0);q_key(7,down && x>180,0);
    q_key(26,down && y<440,0);q_key(22,down && y>488,0);
    return 1;
}
// kind 1 starts a contact, 2 moves it and 0 releases or cancels it.
fn qw_touch(kind,id,x,y) {
    if !qw_touch_ready() {return 0;}
    if !qw_live() {
        if kind==1 {
            qw_event(GUI_MOUSE_DOWN,0,x,y,0,0,1);
            qw_event(GUI_MOUSE_UP,0,x,y,0,0,1);
        }
        return 1;
    }
    let p=qw_contacts;
    if kind==1 {
        let action=qw_controls(0,x,y);
        p=qw_contact(0);
        if !p || qw_contact(action) {return 0;}
        en_vec(p,action,id,x);store64(p+24,y);
    }else {
        while p<qw_contacts+256 && (!load64(p) || load64(p+8)!=id) {p=p+32;}
        if p>=qw_contacts+256 {return 0;}
    }
    let action=load64(p);
    if action==qw_move {qw_stick(x,y,kind!=0);}
    else if kind==2 {
        if action<0 {qw_event(GUI_MOUSE_MOVE,0,x,y,2*(x-load64(p+16)),2*(y-load64(p+24)),0);}
    }else if action==qw_fire || action==qw_aim {
        let event=GUI_MOUSE_UP;if kind {event=GUI_MOUSE_DOWN;}
        qw_event(event,0,x,y,0,0,1+2*(action==qw_aim));
    }else if action>0 {q_key(action,kind,0);}
    store64(p+16,x);store64(p+24,y);
    if !kind {store64(p,0);}
    if !qw_live() {qw_release_touches();}
    return 1;
}
