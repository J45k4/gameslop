// The native menu persists the player's choices in SDL's settings directory.
import "io/atomic.flex";
global qv_path=0;
// Changes are previewed against the live arena, even while paused.
global qv_visible=0;
global qv_row=0;
global qv_error=0;

fn qv_load() {
    if !gui_init() || !gui__sdl {return 0;}
    let dir=gui__call("SDL_GetPrefPath","Gameslop","Laituri09",0,0,0,0);
    if !dir {return 0;}
    qv_path=h_cat(dir,"graphics.bin");gui__call("SDL_free",dir,0,0,0,0,0);
    let fd=syscall(2,qv_path,0xa0800,0,0,0,0);if fd<0 {return 0;}
    let p=h_take(5+QV_ROWS);let n=syscall(0,fd,p,5+QV_ROWS,0,0,0);
    syscall(3,fd,0,0,0,0,0);
    return qv_decode(p,n);
}
fn qv_save() {return qv_path && file_atomic_save(qv_path,qv_data,4+QV_ROWS);}

fn qv_button(draw) {
    let x=344;let y=520;let w=262;
    if qn_phase {x=70;y=482;w=468;}
    if draw {return qnu_button(x,y,w,48,"GRAFIIKKA","F2  >",0);}
    return q_hot(x,y,w,48);
}
fn qv_open() {
    if q_mode==1 {q_mode=2;q_release();}
    qv_visible=1;qv_row=0;q_quality_notice=0;return 1;
}
fn qv_fullscreen(on) {
    if !gui_fullscreen(q_window,on) {qv_error="Näyttötilan vaihto epäonnistui.";return 0;}
    q_layout();return 1;
}
fn qv_locked(row) {
    if engine_backend(q_live_scene)!=ENGINE_SOFTWARE {return 0;}
    return row==QV_SIZE || (row==QV_SHADOW && platform_macos());
}
fn qv_apply(row,value) {
    qv_error=0;
    if row==QV_FULL && !qv_fullscreen(value) {return 0;}
    if row<0 {
        if qv_get(QV_FULL) && !qv_fullscreen(0) {return 0;}
        qv_defaults();
    }else {qv_put(row,value);}
    if row<0 || row==QV_SIZE {qv_fit(q_screen_w,q_screen_h);}
    if row<=QV_LIGHT {q_effects(q_live_scene);}
    if !qv_save() {qv_error="Muutokset ovat voimassa vain tämän pelin ajan.";}
    return 1;
}
fn qv_toggle(row) {return qv_apply(row,!qv_get(row));}
fn qv_title(row) {
    if row==QV_QUALITY {return "KUVATILA";}
    if row==QV_SIZE {return "3D-TARKKUUS";}
    if row==QV_SHADOW {return "VARJOT";}
    if row==QV_LIGHT {return "KIRKKAUS";}
    if row==QV_CAP {return "FPS-RAJA";}
    if row==QV_FULL {return "NÄYTTÖTILA";}
    return "MITTARIT";
}
fn qv_hint(row) {
    if row==QV_QUALITY {
        if qm_device {return "F4 vaihtaa varjokartan tarkkuutta.";}
        return "Laatu lisää jälkikäsittelyä. F4 vaihtaa kuvatilaa.";
    }
    if row==QV_SIZE {return "3D-kuvan yläraja. Valikot säilyvät tarkkoina.";}
    if row==QV_SHADOW {return "Pienempi varjokartta keventää piirtämistä.";}
    if row==QV_LIGHT {return "Kirkkaus vaikuttaa vain pelimaailmaan.";}
    if row==QV_CAP {return "Pienempi raja vähentää näytönohjaimen kuormaa.";}
    if row==QV_FULL {return "F11 vaihtaa ikkunan ja koko näytön välillä.";}
    return "F3 näyttää nopeuden ja kuvataajuuden pelissä.";
}
fn qv_name(row,index) {
    if row==QV_QUALITY {if index {return "LAATU";}return "NOPEUS";}
    if row==QV_SIZE {
        if !index {return "540p";}if index==1 {return "720p";}
        if index==2 {return "900p";}return "1080p";
    }
    if row==QV_SHADOW {if !index {return "POIS";}return q_numstr(qv_shadow_size(index));}
    if row==QV_LIGHT {
        if !index {return "75 %";}if index==1 {return "100 %";}
        if index==2 {return "125 %";}return "150 %";
    }
    if row==QV_CAP {if !qv_fps(index) {return "VAPAA";}return q_numstr(qv_fps(index));}
    if row==QV_FULL {if index {return "KOKO NÄYTTÖ";}return "IKKUNA";}
    if index {return "FPS + NOPEUS";}return "POIS";
}
fn qv_rows(draw) {
    let row=0;
    while row<QV_ROWS {
        let y=152+row*55;let count=qv_choices(row);
        if draw {
            let tint=0xc0cfd7;
            if row==qv_row {tint=q_teal;q_rect_at(56,y+8,4,28,q_teal,255);}
            q_text(q_small,qv_title(row),70,y+13,tint);
        }
        if qv_locked(row) {
            if draw {
                let info="AUTOMAATTINEN";
                if qm_device {info="1280 × 720";}
                if row==QV_SHADOW {info="KUVATILAN MUKAAN";}
                q_rect_at(216,y,432,44,q_ink,226);q_center(q_label,info,432,y+11,0xc0cfd7);
            }
        }else {
            let i=0;
            while i<count {
                let x=216+440*i/count;let w=216+440*(i+1)/count-8-x;
                if draw {qnu_tab(x,y,w,44,qv_name(row,i),qv_get(row)==i);}
                else if q_hot(x,y,w,44) {qv_row=row;return qv_apply(row,i);}
                i=i+1;
            }
        }
        row=row+1;
    }
    return 1;
}
fn qv_menu() {
    q_shade();
    q_stripes(68,39,20,q_gold);q_text(q_small,"LAITURI 09   /   ASETUKSET",137,41,q_paper);
    q_text(q_big,"GRAFIIKKA",68,72,q_paper);
    q_rect_at(463,83,185,39,q_ink,222);
    q_text(q_small,"3D",478,93,q_teal);
    q_right(q_small,q_numstr(engine_width(q_live_scene)),554,93,q_paper);
    q_text(q_small,"×",563,93,q_teal);
    q_text(q_small,q_numstr(engine_height(q_live_scene)),581,93,q_paper);
    qv_rows(1);
    q_rect_at(70,548,578,53,q_ink,230);q_rect_at(70,548,4,53,q_teal,255);
    if qv_error {q_text(q_copy,qv_error,88,561,q_red);}
    else {q_text(q_copy,qv_hint(qv_row),88,561,q_paper);}
    qnu_button(70,617,227,52,"OLETUKSET","R",0);
    qnu_button(309,617,339,52,"TAKAISIN","ESC  >",1);
    q_text(q_small,"NUOLET   VALITSE",70,681,q_paper);
    if !qv_error {q_right(q_small,"AUTOMAATTINEN TALLENNUS",648,681,q_teal);}
    return 1;
}
fn qv_input(ev) {
    let kind=gui_event_kind(ev);
    if kind==GUI_KEY_DOWN && !gui_event_repeat(ev) {
        let key=gui_event_code(ev);
        if key==41 || key==59 || key==40 || key==42 {qv_visible=0;return 1;}
        if key==21 {return qv_apply(-1,0);}
        if key==60 || key==61 || key==68 {return q_key(key,1,0);}
        if key==81 || key==82 {
            let step=1;if key==82 {step= -1;}
            qv_row=(qv_row+step+QV_ROWS)%QV_ROWS;
            while qv_locked(qv_row) {qv_row=(qv_row+step+QV_ROWS)%QV_ROWS;}
        }
        if key==79 || key==80 {
            let count=qv_choices(qv_row);let step=1;if key==80 {step= -1;}
            return qv_apply(qv_row,(qv_get(qv_row)+step+count)%count);
        }
    }
    if kind==GUI_MOUSE_MOVE && q_hot(56,152,592,QV_ROWS*55) {
        let row=(q_my-152)/55;if !qv_locked(row) {qv_row=row;}
    }
    if kind==GUI_MOUSE_DOWN && gui_event_button(ev)==1 {
        if q_hot(309,617,339,52) {qv_visible=0;return 1;}
        if q_hot(70,617,227,52) {return qv_apply(-1,0);}
        return qv_rows(0);
    }
    return 1;
}
