import "engine";
import "touch.flex";
import "harbor.flex";
import "audio.flex";

global last_time=0;
global remainder=0;
global paused=0;
global fps=0;
global frames=0;
global report_time=0;
global sim_ticks=0;
global muted=0;
global diagnostics=0;
global device_type=0;
global saved_money=0;
global saved_jobs=0;
global saved_lap=0;
global saved_mute=0;

fn samples(n) {if !active() || muted {return 0;}audio_enabled=1;return audio_block(n);}
fn active() {return !paused && !intro;}
fn leaving() {return go_back;}
fn focus_lost() {
    if active() {set_menu(1);}
    return release();
}
fn release() {
    touch_clear();
    let k=0;
    while k<256 {store8(keys+k,0);k=k+1;}
    zoom=0;want_jump=0;trigger=0;tap_fire=0;return 0;
}
fn pause_now(on) {paused=on;last_time=0;release();return active();}
fn key(k,on) {
    if k<0 || k>255 || !keys {return 0;}
    if !on {store8(keys+k,0);return active();}
    if held(k) {return active();}
    store8(keys+k,1);
    if k==114 {diagnostics=!diagnostics;}
    if paused || k==27 || k==80 || k==70 || k==77 {return menu_key(k);}
    if down_ms {return 0;}
    if intro && k!=114 {
        resume_game();
        store8(keys+k,1);
    }
    if k==69 {use_car();}
    if k==71 {respray();}
    if k==32 && !car_id {want_jump=1;}
    if k==67 {view_mode=!view_mode;camera_range=0;}
    if k==86 {muted=!muted;}
    if k==82 {reload();}
    if k==49 || k==50 {swap_weapon(k-49);}
    if k==81 {swap_weapon(1-weapon);}
    if k==74 {tap_fire=1;}
    if k==72 && car_id {
        if get(car_id,MODEL)==3 {put(car_id,SIREN,!get(car_id,SIREN));}
        sfx(7);
    }
    return active();
}
fn look(dx,dy) {
    if !active() || (car_id && view_mode) {return 0;}
    let scale=124;if zoom {scale=66;}
    yaw=angle(yaw+dx*scale);
    pitch=clamp(pitch-dy*scale,-69000,69000);
    if car_id {pitch=clamp(pitch,-42000,11000);look_ms=910;}
    return 1;
}
fn click(button,on,x,y) {
    if !active() {
        if on {return menu_click(x,y,button);}
        return 0;
    }
    if down_ms {return 0;}
    if button==2 {zoom=on;}
    if !button {trigger=on;if on {tap_fire=1;}}
    return active();
}
fn recover() {
    if car_id {put(car_id,SPEED,0);put(car_id,DRIVER,0);}
    car_id=0;px=296350;pz=147350;py=0;
    // A wreck may now occupy the original spawn. Search the promenade in
    // both directions, keeping the player clear of lamp posts and water.
    let i=0;
    while !walkable(px,pz) && i<104 {
        let row=i/8+1;let direction=1;if row%2==0 {direction= -1;}
        px=296350+i%8*1230;pz=147350+direction*((row+1)/2)*2100;i=i+1;
    }
    view_mode=0;yaw=default_yaw;facing=yaw;pitch=default_pitch;
    walk_speed=0;jump_speed=0;down_ms=0;safe_ms=2400;
    mission=0;waypoint=0;note_ms=0;camera_range=0;look_ms=0;
    impact=0;camera_bump=0;draw_ms=0;hurt_ms=0;cooldown=0;shot_flash=0;
    kick=0;fx_ms=0;hit_ms=0;restock_ms=0;finish_ms=0;
    clear_patrol();supply();release();inform("Back at Palm Strand",1950);return 1;
}
fn tick() {
    world_ms=world_ms+10;sim_ticks=sim_ticks+1;
    if down_ms {
        down_ms=down_ms-10;
        if down_ms<=0 {cash=max2(0,cash-150);recover();}
        return 1;
    }
    look_ms=max2(0,look_ms-10);note_ms=max2(0,note_ms-10);
    camera_bump=max2(0,camera_bump-11);impact=max2(0,impact-6);
    if car_id {drive_step();}else {walk_step();}
    want_jump=0;tick_traffic();combat_step();wanted_step();people_step();job_step();footfall();
    return 1;
}
fn update_scene() {
    detail_update(px,pz,0);vehicles_pose();
    camera_pose();player_pose();people_pose();fx_pose();job_pose();sea_pose(world_ms);
    if intro {
        visible(get(hero,A_ROOT),0);
        return engine_camera(world,297700,1345,149500,292600,1000,147140,1750000,195,1670000);
    }
    return 1;
}
fn display_budget() {
    let b=engine_backend(world);
    if b!=device_type {
        device_type=b;slow_frames=0;
        if b==ENGINE_SOFTWARE {
            economy=2;engine_profile(world,ENGINE_FAST,16667);
            engine_resize(world,352,198);engine_effects(world,0,0,1020);
            engine_sun(world,573,744,374,385,730);engine_clear_environment(world);engine_background(world,0x92bed6);
            engine_limits(world,1700,135000,178000000,180);
            if clouds {visible(clouds,0);}
        }else {
            economy=0;engine_resize(world,1440,810);lighting();
            if clouds {flags(clouds,ENGINE_NO_SHADOW|ENGINE_NO_COLLISION);}
        }
        visible(near_shore,economy!=2);visible(far_shore,economy==2);
        let surface=road_surface;if economy==2 {surface=light_road;}
        let j=0;
        while j<surfaces_used {
            engine_set_material(world,get(light_surfaces,j),surface);j=j+1;
        }
        detail_update(px,pz,1);
    }
    if !economy && active() {
        if engine_work_us(world)>62000 {slow_frames=slow_frames+1;}else {slow_frames=0;}
        if slow_frames>=10 {
            economy=1;engine_profile(world,ENGINE_FAST,16667);
            engine_effects(world,0,0,1020);engine_resize(world,768,432);
            engine_limits(world,1350,235000,190000000,120);detail_update(px,pz,1);
        }
    }
    return 1;
}
fn frame(now) {
    display_budget();
    if !last_time {last_time=now;}
    let dt=clamp(now-last_time,0,180000);
    last_time=now;
    if !report_time {report_time=now;}
    frames=frames+1;
    if now-report_time>=1000000 {
        fps=frames*1000000/(now-report_time);frames=0;report_time=now;
    }
    if active() {
        remainder=remainder+dt;
        while remainder>=10000 {tick();remainder=remainder-10000;}
    }
    return update_scene();
}
// Only keep career progress. Starting the game always creates a fresh city,
// so a bad collision or a pursuit cannot trap someone across page loads.
fn restore(money,done,best,silent) {
    if money<0 || money>1000000000 || done<0 || done>15 || best<0 || best>=110000 ||
       silent<0 || silent>1 {return 0;}
    cash=money;completed=done;lap_best=best;muted=silent;
    saved_money=cash;saved_jobs=completed;saved_lap=lap_best;saved_mute=muted;
    return 1;
}
fn overlay() {
    if saved_money!=cash || saved_jobs!=completed || saved_lap!=lap_best || saved_mute!=muted {
        syscall(111,cash,completed,lap_best,muted,0,0);
        saved_money=cash;saved_jobs=completed;saved_lap=lap_best;saved_mute=muted;
    }
    return draw_ui();
}
fn state_text() {
    if intro {return "Setaworld. Enter to play. M for city map. F for jobs.";}
    if menu_mode==2 {return join("City map. ",district(px,pz));}
    if menu_mode==3 {return join("Jobs. ",join(contract(job_select),". Arrows to select. Enter to start."));}
    if paused {
        if muted {return "Paused. Sound off. Enter to resume.";}
        return "Paused. Sound on. Enter to resume.";
    }
    if down_ms {return "Knocked out. Returning to Palm Strand.";}
    let s=join(district(px,pz),". ");
    if car_id {
        s=join(s,join("Driving ",join(car_name(get(car_id,MODEL)),". ")));
        s=join(s,join(num(speed_kmh(car_id))," km/h. "));
    }else {
        s=join(s,join("On foot. ",join(weapon_name()," ")));
        s=join(s,join(join(num(rounds())," / "),join(num(reserve()),". ")));
        if reload_ms {s=join(s,"Reloading. ");}
        else if !cooldown && rounds() {s=join(s,"Ready. ");}
    }
    s=join(s,join("Health ",join(num(hp),". ")));
    s=join(s,join(contract(mission),". "));
    if navigation() {s=join(s,join(next_task(),". "));}
    return s;
}
fn err() {return scene_error;}
fn game_open() {
    keys=engine_buffer(256);txt=engine_buffer(32*144);contacts=engine_buffer(320);audio_init();
    if !keys || !txt || !contacts || !lighting() || !city_init() || !harbor_init() || !city_cars() || !hero_init() ||
        !crowd_init() || !setup_weapons() || !jobs_init() {return 0;}
    return update_scene();
}
