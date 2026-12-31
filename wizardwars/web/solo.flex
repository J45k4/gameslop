// The same fixed-step clock and step_world path as WizardWars' desktop solo
// game. The browser only supplies the frame time in microseconds and input.
global solo_clock=0;
global solo_slam=0;

fn solo_start(id,map_seed,class,arena) {
    holster_reset();
    web_start(id,1,0,map_seed,class,arena);
    room_stage=0;mode=PLAY;solo_slam=0;
    if !solo_clock {solo_clock=game_clock(60,8);}
    game_clock_reset(solo_clock);
    pose_phase=1000;
    return 1;
}

fn solo_practice(drill,slam) {
    if drill {practice_pick(drill);}
    solo_slam=slam;
}

fn solo_advance(now,paused) {
    if paused {game_clock_reset(solo_clock);return 0;}
    let count=game_advance(solo_clock,now);
    if guide_active || guide_focus || hand_ready {guide_frame(count,game_clock_alpha(solo_clock));}
    while count>0 && !result {
        step_world();
        // A drill change resets the loadout. Select the sword on the
        // following tick so both commands reach the match in order.
        if solo_slam {play_key(38,1);play_key(38,0);solo_slam=0;}
        count=count-1;
    }
    pose_phase=game_clock_alpha(solo_clock)/1000;
    return result;
}
