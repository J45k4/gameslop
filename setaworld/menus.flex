import "display.flex";

fn within(x,y,l,t,w,h) {return x>=l && x<l+w && y>=t && y<t+h;}
fn hot(l,t,w,h) {return within(cursor_x,cursor_y,l,t,w,h);}
fn hint(x,y,k,s) {
    let n=keycap(x,y,k);
    text(2,s,x+n+10,y+2,paper);return 1;
}
fn item(x,y,w,h,title,key,selected) {
    let fill=0x284150;let fg=paper;
    if hot(x,y,w,h) {fill=0x405e6c;}
    if selected {fill=sand;fg=ink;}
    rect(x,y,w,h,fill,248);text(2,title,x+19,y+(h-18)/2,fg);
    if touch_mode {right_text(3,">",x+w-18,y+(h-24)/2,fg);}
    else {right_text(1,key,x+w-18,y+(h-13)/2,fg);}
    return 1;
}
fn launch_caption() {
    // Keep the entire front and passenger side of the car clear.
    fade(0,720,1280,-324,0x07121b,219);
    fade(0,0,1280,235,0x07121b,134);
    syscall(110,0,0,821,720,0x07121b,224);
    rect(64,223,51,4,sand,255);
    text(8,"PORT SETA     /     FREE ROAM",131,215,paper);
    logo(59,252,558);
    if touch_mode {
        item(67,423,324,65,"Enter the city","TAP   >",1);
        item(67,502,154,58,"City map",">",0);item(236,502,155,58,"Jobs",">",0);
        text(2,"Use the left stick to move. Drag on the right to look.",69,651,paper);
        return 1;
    }
    item(67,423,324,61,"Enter the city","ENTER   >",1);
    hint(69,511,"M","City map");hint(223,511,"F","Jobs");
    text(1,"WASD    MOVE & DRIVE       E    ENTER CAR       ESC    PAUSE",69,657,paper);
    if diagnostics {debug_line();}
    return 1;
}
fn controls_menu() {
    rect(0,0,1280,720,0x07141e,190);
    logo(53,50,335);text(8,"PAUSED    /    PORT SETA",60,141,sand);
    item(59,213,393,62,"Resume","ENTER   >",1);
    item(59,287,393,55,"City map","M",0);
    item(59,354,393,55,"Jobs","F",0);
    let sound="Sound on";if muted {sound="Sound off";}
    item(59,421,393,55,sound,"V",0);
    item(59,488,393,55,"Return to Palm Strand","BACKSPACE",0);
    item(59,555,393,55,"Slop Launcher","L",0);
    rect(521,86,701,530,ink,205);
    text(4,"Controls",559,117,paper);
    rect(558,168,621,1,paper,54);
    if touch_mode {
        text(3,"On foot",559,200,sand);
        text(2,"Push the stick farther to sprint. Drag on the right to look.",559,242,paper);
        text(2,"Tap AIM to zoom. Hold FIRE and drag to track a target.",559,277,paper);
        text(3,"Driving",559,337,sand);
        text(2,"Tap DRIVE beside a car. Hold GAS or REV and use the stick",559,379,paper);
        text(2,"to steer. Hold BRAKE until stopped before tapping EXIT.",559,414,paper);
        text(2,"Tap the mini-map to navigate or the job name to switch jobs.",559,470,paper);
    }else {
        hint(559,199,"WASD","Move or drive");hint(895,199,"E","Enter or exit car");
        hint(559,244,"SHIFT","Sprint");hint(895,244,"SPACE","Jump or handbrake");
        hint(559,289,"MOUSE","Look around");hint(895,289,"C","Change camera");
        hint(559,334,"LMB","Fire");hint(895,334,"RMB","Aim");
        hint(559,379,"1 / 2","Sidearm or SMG");hint(895,379,"R","Reload");
        hint(559,424,"ARROWS","Look or drive");hint(895,424,"J","Fire with keyboard");
        hint(559,469,"H","Horn or siren");hint(895,469,"F3","Frame stats");
    }
    rect(558,517,621,1,paper,54);
    text(2,"Fuel stations refill health and ammo and repair your car.",559,538,aqua);
    if touch_mode {text(2,"Stop at a station and tap the $100 respray prompt.",559,570,paper);}
    else {text(2,"Press G there for a $100 respray to shake the patrol.",559,570,paper);}
    text(1,"Returning to Palm Strand ends your current job.",60,648,muted_text);
    if diagnostics {debug_line();}
    return 1;
}
fn map_menu() {
    rect(0,0,1280,720,0x08151f,242);
    text(5,"Port Seta",38,39,paper);text(1,"CITY MAP",263,57,sand);
    map_draw(0);
    rect(841,111,401,536,ink,246);
    text(1,"CURRENT DISTRICT",870,146,sand);text(4,district(px,pz),868,175,paper);
    rect(869,226,344,1,paper,45);
    disc(884,263,7,paper,255);text(2,"Parked vehicle",911,254,paper);
    disc(884,304,8,aqua,255);rect(879,303,10,3,ink,255);rect(883,299,3,10,ink,255);
    text(2,"Fuel station",911,295,paper);
    disc(884,345,7,coral,255);text(2,"Hostile",911,336,paper);
    ring(884,386,10,sand,2);disc(884,386,5,sand,255);text(2,"Destination",911,377,paper);
    rect(869,422,344,1,paper,45);
    if mission {
        text(3,contract(mission),870,450,sand);text(2,next_task(),870,489,paper);
        text(1,"End the job to set a custom waypoint.",870,526,muted_text);
    }else {
        text(3,"Choose a destination",870,451,paper);
        text(2,"Select a road to place a waypoint.",870,489,muted_text);
        if waypoint {
            let s="Right-click the map to clear it.";
            if touch_mode {s="Tap your waypoint to clear it.";}
            text(1,s,870,527,sand);
        }
    }
    item(870,565,342,51,"Jobs","F   >",0);
    if touch_mode {item(37,656,231,53,"Pause menu","",0);}
    else {hint(40,672,"M","Close map");hint(242,672,"ESC","Pause menu");}
    item(1050,38,191,46,"Resume","ENTER",1);
    return 1;
}
fn job_blurb(i) {
    if i==1 {return "Race eight gates in 110 seconds.";}
    if i==2 {return "Take a parcel across both bridges.";}
    if i==3 {return "Clear the docks and grab the case.";}
    if i==4 {return "Hit six targets on the waterfront.";}
    return "Leave the current job.";
}
fn job_menu() {
    rect(0,0,1280,720,0x08151f,184);syscall(110,0,0,1036,720,0x06121d,228);
    text(5,"Jobs",57,45,paper);text(1,"OPTIONAL    /    PORT SETA",199,65,sand);
    let i=1;
    while i<=4 {
        let y=120+(i-1)*102;let bg=0x1b3240;let fg=paper;let caption=muted_text;let accent=sand;
        if job_select==i {bg=sand;fg=ink;caption=ink;accent=ink;}
        rect(60,y,620,92,bg,241);
        text(1,pad(i),83,y+20,accent);text(3,contract(i),130,y+16,fg);
        text(2,job_blurb(i),130,y+53,caption);
        right_text(3,join("$",num(fee(i))),655,y+17,accent);
        if mission==i {right_text(1,"ACTIVE",656,y+55,fg);}
        else if completed&(1<<(i-1)) {right_text(1,"DONE",656,y+55,fg);}
        i=i+1;
    }
    if mission {item(60,528,620,54,"End job and free roam","X",!job_select);}
    let action="Start job";if mission==job_select {action="Restart job";}
    if !job_select {action="End job";}
    item(60,608,295,54,action,"ENTER",1);
    item(369,608,311,54,"Back","F",0);
    if lap_best {text(8,join("BEST COAST RUN    ",timer(lap_best)),736,138,aqua);}
    let legend="Use the arrow keys to select a job. Starting one replaces the current job.";
    if touch_mode {legend="Tap a job to start it. Starting one replaces the current job.";}
    text(1,legend,61,686,paper);
    return 1;
}
fn draw_ui() {
    if menu_mode==2 {return map_menu();}
    if menu_mode==3 {return job_menu();}
    if paused {return controls_menu();}
    if intro {return launch_caption();}
    return live_hud();
}
fn set_menu(mode) {
    menu_mode=mode;cursor_x= -1;cursor_y= -1;
    if mode==3 {job_select=max2(1,mission);}
    intro=0;
    return pause_now(mode!=0);
}
fn resume_game() {return set_menu(0);}
fn choose_job(id) {start_job(id);return resume_game();}
fn menu_key(k) {
    if k==77 {if menu_mode==2 {return resume_game();}return set_menu(2);}
    if k==70 {if menu_mode==3 {return resume_game();}return set_menu(3);}
    if k==27 || k==80 {
        if paused && menu_mode==1 {return resume_game();}
        return set_menu(1);
    }
    if menu_mode==3 {
        if k==13 {return choose_job(job_select);}
        if k==88 {return choose_job(0);}
        if k==38 || k==87 {job_select=job_select-1;if job_select<1 {job_select=4;}}
        if k==40 || k==83 {job_select=job_select%4+1;}
    }else if k==13 {return resume_game();}
    if menu_mode==1 {
        if k==86 {muted=!muted;}
        if k==76 {go_back=1;}
        if k==8 {recover();return resume_game();}
    }
    return 0;
}
fn mouse_at(x,y) {
    cursor_x=x;cursor_y=y;
    if menu_mode==3 && hot(60,120,620,408) {job_select=1+(y-120)/102;}
    return paused;
}
fn menu_click(x,y,button) {
    mouse_at(x,y);
    if intro {
        if touch_mode {
            if hot(67,502,154,58) {return set_menu(2);}
            if hot(236,502,155,58) {return set_menu(3);}
            return resume_game();
        }
        if hot(65,500,130,45) {return set_menu(2);}
        if hot(210,500,125,45) {return set_menu(3);}
        return resume_game();
    }
    if menu_mode==1 {
        if hot(59,213,393,62) {return resume_game();}
        if hot(59,287,393,55) {return set_menu(2);}
        if hot(59,354,393,55) {return set_menu(3);}
        if hot(59,421,393,55) {muted=!muted;}
        if hot(59,488,393,55) {recover();return resume_game();}
        if hot(59,555,393,55) {go_back=1;}
    }
    if menu_mode==2 {
        if touch_mode && hot(37,656,231,53) {return set_menu(1);}
        if hot(1050,38,191,46) {return resume_game();}
        if hot(870,565,342,51) {return set_menu(3);}
        if !mission && hot(37,111,778,536) {
            map_setup(0);
            let u=m_x+(x-m_left)*1000000/m_scale;let v=m_z+(y-m_top)*1000000/m_scale;
            if button==2 || (touch_mode && waypoint && circle_at(x,y,map_x(mark_x),map_z(mark_z),29)) {waypoint=0;}
            else if on_land(u,v,0) {
                mark_x=u;mark_z=v;waypoint=1;set_goal();
            }
        }
    }
    if menu_mode==3 {
        if hot(60,120,620,408) {return choose_job(job_select);}
        if mission && hot(60,528,620,54) {return choose_job(0);}
        if hot(60,608,295,54) {return choose_job(job_select);}
        if hot(369,608,311,54) {return resume_game();}
    }
    return 0;
}
