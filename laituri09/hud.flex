import "gui/draw.flex";
import "match.flex";
import "online-menu.flex";

global q_window=0;
global q_canvas=0;
global q_small=0;
global q_label=0;
global q_copy=0;
global q_value=0;
global q_big=0;
global q_display=0;
global q_ammo_left=0;
global q_color=0;
global q_fill=0;
global q_line=0;
global q_rect=0;
global q_mx= -1;
global q_my= -1;
global q_num=0;
global q_gold=0xffb534;
global q_paper=0xfff8e9;
global q_ink=0x0b161f;
global q_teal=0x67ede2;
global q_red=0xff6353;
global q_quality=0;
global q_quality_notice=0;
global q_labels=0;
global q_label_next=0;

// Fill the whole window with the camera. Fit the original 1280x720 HUD
// inside it, keeping the crosshair at the centre at every aspect ratio.
global q_screen_w=1280;
global q_screen_h=720;
global q_input_w=1280;
global q_input_h=720;
global q_hud_w=1280;
global q_hud_h=720;
global q_frame_w=1280;
global q_frame_h=720;
fn q_layout() {
    if !gui_window_pixel_size(q_window,q_rect) {return 0;}
    let w=load64(q_rect);let h=load64(q_rect+8);
    if w<1 || h<1 {return 1;}
    q_screen_w=w;q_screen_h=h;
    q_input_w=en_max(1,gui_width(q_window));q_input_h=en_max(1,gui_height(q_window));
    q_hud_w=en_min(w,(h*16+4)/9);q_hud_h=en_min(h,(w*9+8)/16);
    // Keep the 3D pixel budget at 720p on large displays. The SDK can
    // further reduce the backing image on a software renderer.
    let scale=100000;
    if w*h>1280*720 {scale=fixed3_root(1280*720*10000000000/(w*h));}
    q_frame_w=en_max(1,(w*scale+50000)/100000);
    q_frame_h=en_max(1,(h*scale+50000)/100000);
    q_frame_w=en_min(q_frame_w,64*q_frame_h);q_frame_h=en_min(q_frame_h,64*q_frame_w);
    q_mx= -1;q_my= -1;return 1;
}
fn q_ui_x(x) {return ((q_screen_w-q_hud_w)*640+x*q_hud_w+640)/1280;}
fn q_ui_y(y) {return ((q_screen_h-q_hud_h)*360+y*q_hud_h+360)/720;}
fn q_pointer(x,y) {
    // Invert the rounded edges at the centre of each input pixel.
    q_mx=(((2*x+1)*q_screen_w-(q_screen_w-q_hud_w)*q_input_w)*640-1)/(q_hud_w*q_input_w);
    q_my=(((2*y+1)*q_screen_h-(q_screen_h-q_hud_h)*q_input_h)*360-1)/(q_hud_h*q_input_h);
    return 1;
}
fn q_hud_open(w) {
    q_labels=engine_buffer(64*80);if q_labels {gui__zero(q_labels,64*80);}
    q_window=w;q_canvas=load64(gui__record(w)+8);
    q_color=gui__symbol("SDL_SetRenderDrawColor");q_line=gui__symbol("SDL_RenderDrawLine");
    q_fill=gui__symbol("SDL_RenderFillRect");q_rect=alloc(16);q_num=alloc(32);
    if !q_layout() {return 0;}
    gui__int("SDL_SetRenderDrawBlendMode",q_canvas,1,0,0,0,0);
    q_small=gui_font_open("monospace",16,1);
    q_label=gui_font_open("sans-serif",16,1);q_copy=gui_font_open("sans-serif",19,0);
    q_value=gui_font_open("Impact",29,0);q_big=gui_font_open("Impact",50,0);
    q_display=gui_font_open("Impact",110,0);
    if !q_small || !q_label || !q_copy || !q_value || !q_big || !q_display {return 0;}
    // Fontconfig can substitute a wider face for Impact. Reserve space
    // once so the panel stays put as the weapon and round count change.
    let label=en_max(gui_text_width(q_value,q_gun_name(0)),gui_text_width(q_value,q_gun_name(1)));
    q_ammo_left=en_min(1007,1171-gui_text_width(q_big,"30")-16-label-18);
    return 1;
}
fn q_hud_close() {
    if q_labels {q_text_reset();engine_buffer_free(q_labels,64*80);q_labels=0;}
    gui_font_close(q_display);gui_font_close(q_big);gui_font_close(q_value);
    gui_font_close(q_copy);gui_font_close(q_label);gui_font_close(q_small);
    syscall(11,q_num,32,0,0,0,0);syscall(11,q_rect,16,0,0,0,0);return 1;
}
fn q_ink_set(rgb,a) {return ffi_call_i32(q_color,q_canvas,rgb>>16,(rgb>>8)&255,rgb&255,a,0);}
fn q_pixels(x,y,w,h,rgb,a) {
    if w<1 || h<1 {return 0;}
    q_ink_set(rgb,a);
    gui__put32(q_rect,x);gui__put32(q_rect+4,y);gui__put32(q_rect+8,w);gui__put32(q_rect+12,h);
    return ffi_call_i32(q_fill,q_canvas,q_rect,0,0,0,0);
}
fn q_rect_at(x,y,w,h,rgb,a) {
    if !x && !y && w==1280 && h==720 {return q_pixels(0,0,q_screen_w,q_screen_h,rgb,a);}
    // Round shared edges once so adjacent translucent strips meet exactly.
    let left=q_ui_x(x);let top=q_ui_y(y);
    return q_pixels(left,top,q_ui_x(x+w)-left,q_ui_y(y+h)-top,rgb,a);
}
fn q_stroke(x,y,u,v,rgb,a) {
    q_ink_set(rgb,a);return ffi_call_i32(q_line,q_canvas,q_ui_x(x),q_ui_y(y),q_ui_x(u),q_ui_y(v),0);
}
// Cache short HUD labels as transparent SDK layers. Include the bytes of
// the label itself because the clock and scores share a scratch string.
fn q_text_reset() {
    if !q_labels {return 1;}
    let i=0;
    while i<64 && load64(q_labels+i*80) {gui_texture_close(load64(q_labels+i*80));i=i+1;}
    gui__zero(q_labels,64*80);q_label_next=0;return 1;
}
fn q_label_draw(tex,x,y,w,h) {
    return gui_texture_draw(q_window,tex,q_ui_x(x),q_ui_y(y),
                            en_max(1,(w*q_hud_w+640)/1280),en_max(1,(h*q_hud_h+360)/720));
}
fn q_text(font,s,x,y,rgb) {
    if !load8(s) {return 1;}
    let cache=q_labels && h_len(s)<40;
    if (!cache || q_mode!=1) && q_hud_w==1280 && q_hud_h==720 {
        return gui_text_draw(q_window,font,s,rgb,q_ui_x(x),q_ui_y(y));
    }
    let i=0;
    while cache && i<64 && load64(q_labels+80*i) {
        let t=q_labels+80*i;
        if load64(t+8)==font && load64(t+16)==rgb && h_equal(t+40,s) {
            return q_label_draw(load64(t),x,y,load64(t+24),load64(t+32));
        }
        i=i+1;
    }
    let w=gui_text_width(font,s);let h=gui_font_height(font);
    let tex=gui_texture_layer(q_window,w,h);
    if tex && gui_texture_target(q_window,tex) {
        let ok=gui_texture_clear(q_window) && gui_text_layer_draw(q_window,font,s,rgb,0,0);
        h_assert(gui_texture_target(q_window,0),"restore HUD");
        if ok {
            let drawn=q_label_draw(tex,x,y,w,h);
            if !cache {gui_texture_close(tex);return drawn;}
            let t=q_labels+80*q_label_next;q_label_next=(q_label_next+1)%64;
            if load64(t) {gui_texture_close(load64(t));}
            en_vec(t,tex,font,rgb);
            store64(t+24,w);store64(t+32,h);h_copy(t+40,s,h_len(s)+1);
            return drawn;
        }
    }
    if tex {gui_texture_close(tex);}
    return gui_text_draw(q_window,font,s,rgb,q_ui_x(x),q_ui_y(y));
}
fn q_center(font,s,x,y,rgb) {return q_text(font,s,x-gui_text_width(font,s)/2,y,rgb);}
fn q_right(font,s,x,y,rgb) {return q_text(font,s,x-gui_text_width(font,s),y,rgb);}
fn q_numstr(n) {
    let i=15;store8(q_num+i,0);
    while 1 {i=i-1;store8(q_num+i,48+n%10);n=n/10;if !n {return q_num+i;}}
    return q_num;
}
fn q_clockstr() {
    let seconds=100;if qn_phase==4 && !qn_game {seconds=300;}
    let n=en_max(0,seconds-(q_time/1000));
    if qn_phase==4 && qn_game==1 && qn_planted {n=en_max(0,(qn_fuse+999)/1000);}
    store8(q_num,48+n/60);store8(q_num+1,58);
    store8(q_num+2,48+(n%60)/10);store8(q_num+3,48+n%10);store8(q_num+4,0);return q_num;
}
fn q_stripes(x,y,h,color) {
    let i=0;
    while i<h {
        let j=0;while j<3 {q_rect_at(x+(h-i)/2+j*16,y+i,10,1,color,255);j=j+1;}
        i=i+1;
    }
    return 1;
}
fn q_hot(x,y,w,h) {return q_mx>=x && q_mx<x+w && q_my>=y && q_my<y+h;}
fn q_gun_name(n) {if n {return "M4";}return "AK-47";}
fn q_choice(x,n) {
    let color=q_paper;let fill=0x263645;
    if q_hot(x,377,196,54) {fill=0x405464;}
    if q_weapon==n {color=q_gold;fill=0x2d3538;}
    q_rect_at(x,377,196,54,fill,246);
    q_rect_at(x+15,392,25,24,0x08131b,200);
    q_center(q_small,q_numstr(n+1),x+27,395,color);
    q_text(q_value,q_gun_name(n),x+57,386,color);
    if q_weapon==n {q_rect_at(x,428,196,3,q_gold,255);}
    return 1;
}
fn q_shade() {
    let i=0;let left=0;
    while i<160 {
        let opacity=render__limit(247-(i*i*245/22000),0,246);
        let right=q_ui_x((i+1)*6);
        q_pixels(left,0,right-left,q_screen_h,0x05101b,opacity);left=right;i=i+1;
    }
    return 1;
}
fn q_solo_objective() {return q_solo_mode==1 || q_solo_mode==2;}
fn q_solo_name(game) {
    if game<0 {return "VARTIJAT";}
    if !game {return "DM";}
    if game==1 {return "POMMI";}
    if game==2 {return "PANTTIVANGIT";}
    if game==Q_TRAINING {return "HARJOITUS";}
    return "AIM 1v1";
}
fn q_level_name(level) {
    if !level {return "HELPPO";}if level==1 {return "NORMAALI";}return "VAIKEA";
}
fn q_next_field(game) {
    if game==Q_TRAINING {return 1;}
    if game==3 {q_aim_choice=7-q_aim_choice;}
    else {q_field_choice=(q_field_choice+1)%3;}
    return 1;
}
fn q_field_tabs(draw,game,x,y,width) {
    let first=0;let count=3;
    if game==3 {first=3;count=2;}
    let i=0;
    while i<count {
        let left=x+(width+8)*i/count;let right=x+(width+8)*(i+1)/count-8;
        let id=first+i;
        if draw {qnu_tab(left,y,right-left,43,q_field_name(id),q_chosen_field(game)==id);}
        else if q_hot(left,y,right-left,43) {
            if game==3 {q_aim_choice=id;}else {q_field_choice=id;}
            return 1;
        }
        i=i+1;
    }
    return 0;
}
// Draw and hit-test the same rectangles, including the unequal mode tabs.
fn q_solo_settings(draw) {
    let x=70;let mode= -1;
    while mode<=Q_TRAINING {
        let w=90;
        if !mode {w=44;}if mode==1 {w=70;}if mode==2 {w=126;}if mode==3 {w=78;}
        if mode==Q_TRAINING {w=103;}
        if draw {qnu_tab(x,179,w,44,q_solo_name(mode),q_solo_mode==mode);}
        else if q_hot(x,179,w,44) {q_solo_mode=mode;return 1;}
        x=x+w+5;mode=mode+1;
    }
    if q_solo_mode==Q_TRAINING {
        if draw {
            q_text(q_copy,"Harjoittele sarjatulen hallintaa omaan tahtiin.",70,234,q_paper);
            q_rect_at(70,271,536,96,q_ink,210);
            q_rect_at(70,271,4,96,q_teal,255);
            q_text(q_small,"AMPUMARATA",90,287,q_teal);
            q_right(q_small,"5 m    /    10 m    /    15 m",586,287,q_paper);
            q_text(q_copy,"E tyhjentää taulut. Varalippaita riittää.",90,322,q_paper);
        }
        return 0;
    }
    if draw {
        let desc="Pudota viisi vastustajaa ennen ajan loppua.";
        if !q_solo_mode {desc="Kaikki kaikkia vastaan. Eniten pudotuksia saanut voittaa.";}
        if q_solo_mode==3 {desc="Kohtaa yksi botti kaksintaistelussa.";}
        if q_solo_objective() {desc=qnu_task(q_solo_mode,q_solo_team);}
        q_text(q_copy,desc,70,234,q_paper);
        q_text(q_small,"KENTTÄ",70,284,0xc0cfd7);q_text(q_small,"K",174,284,q_teal);
        q_text(q_small,"VAIKEUSTASO",70,337,0xc0cfd7);
    }
    if q_field_tabs(draw,q_solo_mode,204,271,402) {return 1;}
    if q_solo_objective() && qnu_squad(draw,0) {return 1;}
    let level=0;
    while level<3 {
        x=204+137*level;
        if draw {qnu_tab(x,324,128,43,q_level_name(level),q_difficulty==level);}
        else if q_hot(x,324,128,43) {q_difficulty=level;return 1;}
        level=level+1;
    }
    return 0;
}
fn q_quality_label() {if q_quality {return "F4 LAATU";}return "F4 NOPEUS";}
fn q_solo_keys() {
    q_text(q_small,"WASD   LIIKU",70,591,q_paper);
    q_text(q_small,"HIIRI   AMMU / TÄHTÄÄ",243,591,q_paper);
    q_text(q_small,"R     LATAA",478,591,q_paper);
    q_text(q_small,"VÄLI   HYPPÄÄ",70,617,q_paper);
    q_text(q_small,"CTRL    KYYKISTY",243,617,q_paper);
    if q_solo_mode==Q_TRAINING {q_text(q_small,"E   TYHJENNÄ",478,617,q_paper);}
    else if q_solo_objective() {q_text(q_small,"E     KÄYTÄ",478,617,q_paper);}
    else {q_text(q_small,"Q     VAIHDA",478,617,q_paper);}
    q_text(q_small,"F3 FPS",70,643,q_paper);
    q_text(q_small,q_quality_label(),139,643,q_teal);
    q_text(q_small,"F11     KOKO NÄYTTÖ",243,643,q_paper);
    q_text(q_small,"ESC   POISTU",478,643,q_paper);
    let sound="M      ÄÄNET";let tint=q_paper;
    if qs_muted {sound="M      ÄÄNET POIS";tint=q_gold;}
    q_text(q_small,sound,70,669,tint);
    if !q_mode {
        if q_solo_mode==Q_TRAINING {q_text(q_small,"NUOLET  PELITILA",243,669,q_teal);}
        else {q_text(q_small,"NUOLET  TILA / TASO",243,669,q_teal);}
        if q_solo_objective() {q_text(q_small,"T     JOUKKUE",478,669,q_teal);}
    }
    return 1;
}
fn q_menu() {
    q_shade();
    let top=62;if !q_mode {top=25;}
    let label="YKSINPELI   /   VARTIJAT";if !q_mode {label="YKSINPELI   /   BOTIT";}
    if q_solo_mode==Q_TRAINING {label="YKSINPELI   /   HARJOITUS";}
    q_stripes(68,top,20,q_gold);q_text(q_small,label,137,top+2,q_paper);
    let goal="3 ERÄVOITTOA   /   1:40";
    if !q_solo_mode {goal="10 PUDOTUSTA   /   5 MIN";}
    if q_mode {goal=q_field_name(q_chosen_field(-1));}
    if q_solo_mode==Q_TRAINING {goal="EI AIKARAJAA";}
    q_right(q_small,goal,606,top+2,q_teal);
    let button="ALOITA ERÄ";let title="LAITURI";let sub="Pudota viisi vastustajaa ennen ajan loppua.";
    let sub2="Kolme erävoittoa ratkaisee ottelun.";
    if q_mode==2 {
        title="TAUKO";sub="Peli on pysäytetty.";sub2="Palaa kentälle painamalla Enter.";button="JATKA";
    }
    if q_mode==3 {
        title="ERÄVOITTO";if !q_won {title="ERÄTAPPIO";}
        sub="Alue on hallussa.";if !q_won {sub="Vastustajat pitivät asemansa.";}
        if q_time>=100000 && !q_won {sub="Aika loppui.";}
        sub2="Kolme erävoittoa ratkaisee ottelun.";button="SEURAAVA ERÄ";
        if q_wins==3 || q_losses==3 {
            title="VOITTO";if !q_won {title="TAPPIO";}
            button="UUSI OTTELU";sub2="Ottelu päättyi. Pelaa uudelleen.";
        }
    }
    let face=q_display;if gui_text_width(face,title)>515 {face=q_big;}
    if !q_mode {
        q_text(face,title,65,43,q_paper);
        q_text(q_display,"09",83+gui_text_width(q_display,title),43,q_gold);
        if q_solo_mode>=0 {button="ALOITA OTTELU";}
        if q_solo_mode==Q_TRAINING {button="ALOITA HARJOITUS";}
        q_solo_settings(1);
    }
    else {
        q_text(face,title,65,123,q_paper);
        if q_training() {q_text(q_small,"AMPUMARATA",70,258,q_teal);}
        else {
            q_text(q_value,q_numstr(q_wins),69,248,q_teal);q_text(q_value,"/",102,248,q_paper);
            q_text(q_value,q_numstr(q_losses),133,248,q_red);
        }
        if q_shots {
            q_text(q_small,"OSUMATARKKUUS",191,258,0xd3dce2);
            q_right(q_small,q_numstr(100*q_hits/q_shots),355,258,q_gold);q_text(q_small,"%",357,258,q_gold);
        }
        q_text(q_copy,sub,70,286,q_paper);q_text(q_copy,sub2,70,313,0xd3dce2);
    }
    q_text(q_small,"ASE",70,396,0xc0cfd7);q_choice(204,0);q_choice(410,1);
    qnu_button(70,448,536,60,button,"ENTER  >",1);
    if !q_mode {qnu_button(70,520,536,48,"MONINPELI","N  >",0);}
    else {qnu_button(70,520,536,48,"PÄÄVALIKKO","BACKSPACE",0);}
    return q_solo_keys();
}
fn q_radar() {
    let ox=37;let oy=35;
    q_rect_at(25,23,152,192,q_ink,197);
    let i=0;while i<q_wall_count {
        let p=q_walls+i*40;
        q_rect_at(ox+(load64(p)+16000)/250,oy+(load64(p+16)+21000)/250,
            en_max(2,(load64(p+8)-load64(p))/250),en_max(2,(load64(p+24)-load64(p+16))/250),0x92afb9,165);
        i=i+1;
    }
    if qn_phase==4 && qn_game {qnu_targets(ox,oy);}
    i=0;while i<5 {
        let b=q_foes+i*96;
        if load64(b+16)>0 {
            let visible=load64(b+48) || load64(b+40) || load64(b+72)>1100 && load64(b+64)>540;
            let tint=q_red;
            if qn_phase==4 {
                let slot=load64(b+80);visible=0;
                if slot!=q_watch && qn_present(slot) {
                    visible=(qn_teams() && qn_team(slot)==qn_team(qn_me)) || load64(b+48);
                    tint=qn_color(slot);
                }
            }
            if visible {
                q_rect_at(ox+(load64(b)+16000)/250-3,oy+(load64(b+8)+21000)/250-3,7,7,tint,255);
            }
        }
        i=i+1;
    }
    let px=q_px;let pz=q_pz;let yaw=q_yaw;
    if qn_phase==4 && q_watch>=0 && qn_present(q_watch) {
        let p=qn_slot(q_watch);px=load64(p+40);pz=load64(p+56);yaw=load64(p+64);
    }
    let x=ox+(px+16000)/250;let y=oy+(pz+21000)/250;
    i= -3;while i<=3 {
        let a=yaw+i*7000;
        q_stroke(x,y,x+fixed3_sin(a)*16/1000000,y-fixed3_cos(a)*16/1000000,q_teal,175);i=i+1;
    }
    q_rect_at(x-3,y-3,7,7,q_teal,255);
    q_rect_at(25,23,32,3,q_teal,255);q_rect_at(145,212,32,3,q_teal,255);return 1;
}
fn q_cross() {
    let gap=5+q_bloom/220+q_move*3-q_aim/400;
    let sign= -1;
    while sign<=1 {
        let x=640+sign*gap;let y=360+sign*gap;
        if sign<0 {x=x-9;y=y-9;}
        if q_aim<750 {
            q_rect_at(x-1,358,11,4,0,195);q_rect_at(638,y-1,4,11,0,195);
            q_rect_at(x,359,9,2,0xecfff5,255);q_rect_at(639,y,2,9,0xecfff5,255);
        }
        if q_marker {
            let color=q_paper;if q_frag>790 {color=q_red;}
            let j= -1;while j<=1 {
                q_stroke(640+sign*9,360+j*9,640+sign*17,360+j*17,color,255);
                q_stroke(641+sign*9,360+j*9,641+sign*17,360+j*17,color,255);
                j=j+2;
            }
        }
        sign=sign+2;
    }
    let size=2;let color=q_gold;if q_aim>=750 {size=4;color=0xff4832;}
    let dot=en_max(1,(size*q_hud_h+360)/720);
    q_pixels((q_screen_w-dot+1)/2,(q_screen_h-dot+1)/2,dot,dot,color,255);
    return 1;
}
fn q_feed_color(seat,side) {
    if !q_duel {if !seat {return q_teal;}return q_red;}
    if qn_teams() {return qnu_color(side);}
    return qn_color(seat);
}
fn q_feed_sight(x,y) {
    q_rect_at(x-5,y-5,11,11,q_gold,255);q_rect_at(x-4,y-4,9,9,q_ink,255);
    q_rect_at(x-1,y-1,3,3,q_gold,255);
    q_rect_at(x-8,y,5,1,q_gold,255);q_rect_at(x+4,y,5,1,q_gold,255);
    q_rect_at(x,y-8,1,5,q_gold,255);q_rect_at(x,y+4,1,5,q_gold,255);
    return 1;
}
fn q_feed_draw() {
    let age=0;let y=85;
    while age<Q_FEED_ROWS {
        let row=q_feed_entry(age);
        if row {
            let i=load8(row+8);let j=load8(row+9);
            let killer=row+16;let victim=row+32;
            if i==qn_me {killer="SINÄ";}if j==qn_me {victim="SINÄ";}
            let gun=q_gun_name(load8(row+10));if load8(row+10)==2 {gun="KARBIINI";}
            let head=load8(row+11);
            let end=1243-gui_text_width(q_small,victim);
            let tag=end-30-22*head-gui_text_width(q_small,gun);
            let x=tag-24-gui_text_width(q_small,killer);
            q_rect_at(x,y,1255-x,32,q_ink,226);
            if i==qn_me {q_rect_at(x,y,3,32,q_teal,255);}
            if j==qn_me {q_rect_at(1252,y,3,32,q_red,255);}
            q_text(q_small,killer,x+12,y+7,q_feed_color(i,load8(row+12)));
            q_rect_at(tag,y+4,end-tag-12,24,0x354450,214);
            q_text(q_small,gun,tag+9,y+7,q_gold);
            if head {q_feed_sight(end-28,y+16);}
            q_text(q_small,victim,end,y+7,q_feed_color(j,load8(row+13)));
            y=y+36;
        }
        age=age+1;
    }
    return 1;
}
fn q_range_hud() {
    q_rect_at(25,23,255,124,q_ink,216);q_rect_at(25,23,66,3,q_teal,255);
    q_text(q_small,"OSUMAT",43,40,q_paper);
    q_right(q_small,q_numstr(q_hits),187,40,q_teal);
    q_center(q_small,"/",198,40,0xaabdc7);
    q_text(q_small,q_numstr(q_shots),210,40,q_paper);
    q_text(q_small,"NAPAKYMPIT",43,69,q_paper);
    q_right(q_small,q_numstr(q_bulls),261,69,q_gold);
    q_rect_at(43,97,218,1,0x596566,230);
    q_text(q_small,"TARKKUUS",43,111,q_paper);
    let percent=0;if q_shots {percent=100*q_hits/q_shots;}
    q_right(q_small,q_numstr(percent),241,111,q_teal);q_right(q_small,"%",261,111,q_teal);
    q_rect_at(25,646,220,49,q_ink,212);
    q_text(q_small,"E",43,662,q_gold);q_text(q_small,"TYHJENNÄ TAULUT",70,662,q_paper);
    return 1;
}
fn q_hud() {
    if qn_phase && (qn_phase!=4 || q_mode!=1) {return qnu_screen();}
    if q_mode==3 {q_menu();return q_feed_draw();}
    if q_mode!=1 {return q_menu();}
    if q_hurt && (!qn_phase || q_watch<0) {
        let i=0;while i<30 {
            let a=(30-i)*q_hurt/65;
            let x=3*i*q_hud_w/1280;let w=3*(i+1)*q_hud_w/1280-x;
            let y=2*i*q_hud_h/720;let h=2*(i+1)*q_hud_h/720-y;
            q_pixels(x,0,w,q_screen_h,0xce2d1f,a);q_pixels(q_screen_w-x-w,0,w,q_screen_h,0xce2d1f,a);
            q_pixels(0,y,q_screen_w,h,0xce2d1f,a);q_pixels(0,q_screen_h-y-h,q_screen_w,h,0xce2d1f,a);
            i=i+1;
        }
        q_rect_at(618+q_attacker,283,45,5,q_red,245);
    }
    if !q_training() && (!qn_phase || qn_game!=3) {q_radar();}
    if !q_training() && !qn_tab {q_feed_draw();}
    if q_training() {q_range_hud();}
    else if qn_phase==4 {
        if qnu_live() {return 1;}
    }else {
        q_rect_at(536,23,208,54,q_ink,212);q_rect_at(536,23,49,3,q_teal,255);
        q_rect_at(695,23,49,3,q_red,255);q_center(q_value,q_numstr(q_wins),560,33,q_teal);
        q_center(q_value,q_numstr(q_losses),720,33,q_red);
        let clock=q_paper;if q_time>=90000 {clock=q_red;}
        q_center(q_value,q_clockstr(),640,33,clock);
        q_rect_at(1066,23,189,54,q_ink,212);q_text(q_small,"VASTUSTAJAT",1083,41,q_paper);
        q_right(q_value,q_numstr(q_alive),1237,33,q_red);
    }
    q_cross();
    if !q_training() {q_health();}
    let a=q_mag();let color=q_paper;if load64(a)<6 {color=q_red;}
    q_rect_at(q_ammo_left,621,1255-q_ammo_left,74,q_ink,212);
    q_text(q_value,q_gun_name(q_weapon),q_ammo_left+18,640,q_gold);
    q_right(q_big,q_numstr(load64(a)),1171,628,color);
    q_text(q_copy,"/",1181,649,0xaabdc7);
    if q_training() {q_text(q_copy,"∞",1199,649,q_teal);}
    else {q_text(q_copy,q_numstr(load64(a+8)),1199,649,q_paper);}
    return q_weapon_status(a);
}
fn q_health() {
    let health=q_teal;if q_hp<=30 {health=q_red;}
    q_rect_at(25,621,234,74,q_ink,212);q_rect_at(44,645,23,7,health,255);q_rect_at(52,637,7,23,health,255);
    q_text(q_value,q_numstr(q_hp),82,630,q_paper);
    let i=0;while i<10 {
        q_rect_at(44+i*20,671,17,7,0x596566,255);
        q_rect_at(44+i*20,671,17*render__limit(q_hp-i*10,0,10)/10,7,health,255);i=i+1;
    }
    return 1;
}
fn q_weapon_status(a) {
    if q_load {
        q_rect_at(555,426,170,5,q_ink,200);q_rect_at(555,426,170*q_load/(2050-250*q_weapon),5,q_gold,255);
        q_center(q_small,"LADATAAN",640,438,q_paper);
    }else if !load64(a) {
        let text="R   LATAA";if !load64(a+8) {text="VAIHDA ASE";}
        q_center(q_small,text,640,431,q_gold);
    }
    if q_frag {
        let text="PUDOTUS";if q_headshot {text="PÄÄOSUMA";}
        q_rect_at(565,527,150,35,q_ink,196);q_center(q_small,text,640,536,q_gold);
    }
    return 1;
}
