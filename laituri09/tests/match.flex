// Deterministic gameplay checks, no window, mouse or audio device needed.
import "../match.flex";
import "../yard.flex";
import "../aim.flex";

fn test_rounds() {
    let round=0;
    while round<3 {
        q_round();
        let frame=0;
        while frame<3000 && q_mode==1 {
            let i=0;
            while i<5 && !q_delay && !q_load {
                let b=q_foes+i*96;
                let x=load64(b)-q_px;let z=load64(b+8)-q_pz;let d=q_dist(x,z);
                if load64(b+16)>0 && d>0 && q_cover(q_px,q_py,q_pz,x*1000000/d,0,z*1000000/d,d)==d {
                    q_yaw=fixed3_atan2_mdeg(x,-z);q_pitch=0;
                    q_shoot();i=5;
                }
                i=i+1;
            }
            q_tick(16,0,0,0);frame=frame+1;
        }
        h_assert(q_mode==3 && q_won && !q_alive && q_hits>=5,"win against the five moving guards");
        round=round+1;
    }
    h_assert(q_wins==3 && !q_losses,"win match");
    q_round();h_assert(!q_wins && !q_losses && q_hp==100 && q_alive==5,"new match");
    q_time=99999;q_tick(16,0,0,0);
    h_assert(q_mode==3 && !q_won && q_losses==1,"round timeout");
    h_assert(!q_feed_entry(0),"a timeout is not a guard kill");
    q_round();let i=0;
    while i<2200 && q_mode==1 {q_tick(16,0,0,0);i=i+1;}
    h_assert(q_mode==3 && !q_hp && q_losses==2,"guards win by damage");
    let row=q_feed_entry(0);
    h_assert(row && load8(row+8)>=1 && load8(row+8)<=5 && !load8(row+9) &&
             load8(row+10)==2 && !load8(row+11) && !q_feed_entry(1),"only the lethal guard shot is listed");
    return 1;
}
fn test_difficulty() {
    // Compare the same guard over the same unobstructed opening. Use actual
    // displacement and the first shot instead of inspecting tuning constants.
    h_assert(q_difficulty==1,"normal difficulty by default");
    let previous_distance=0;let previous_shot=3000;
    let level=0;
    while level<3 {
        q_difficulty=level;q_round();
        let x=load64(q_foes);let z=load64(q_foes+8);
        let frame=0;
        while frame<25 {q_tick(16,0,0,0);frame=frame+1;}
        let distance=q_dist(load64(q_foes)-x,load64(q_foes+8)-z);
        h_assert(distance>previous_distance,"guards move faster at higher difficulty");
        while frame<188 && !load64(q_foes+48) {q_tick(16,0,0,0);frame=frame+1;}
        h_assert(load64(q_foes+48) && q_time<previous_shot,"guards fire sooner at higher difficulty");
        if level==2 {h_assert(q_time>=300 && q_time<500,"hard opener leaves a brief response window");}
        previous_distance=distance;previous_shot=q_time;level=level+1;
    }
    q_difficulty=1;return 1;
}
fn test_pressure() {
    // Sample identical seeds on both maps. Compare damage to a stationary
    // target over a short opening instead of depending on any one lucky hit.
    let saved=q_seed;let normal=0;let hard=0;let i=0;
    while i<8 {
        let level=1;
        while level<=2 {
            q_difficulty=level;q_seed=12977+i*7391;q_round();
            h_assert(load64(q_foes+16)==100,"difficulty leaves guard health unchanged");
            while q_mode==1 && q_time<1792 {q_tick(16,0,0,0);}
            if level==1 {normal=normal+100-q_hp;}else {hard=hard+100-q_hp;}
            level=level+1;
        }
        i=i+1;
    }
    h_assert(hard>normal+8*30,"hard guards punish prolonged exposure");
    q_seed=saved;q_difficulty=1;return 1;
}
fn test_hard_cover() {
    // Interrupt a burst with a solid wall, then expose the player again.
    q_difficulty=2;q_round();
    let i=0;while i<32 && !load64(q_foes+48) {q_tick(16,0,0,0);i=i+1;}
    h_assert(load64(q_foes+48),"hard guard opened fire");
    let hp=q_hp;let count=q_wall_count;
    quay_wall(0,0,9000,200,2600);q_grid_init();
    i=0;
    while i<60 {
        q_tick(16,0,0,0);
        h_assert(q_hp==hp && (i<6 || !load64(q_foes+48)),"no shots or damage through cover");
        i=i+1;
    }
    q_wall_count=count;q_grid_init();
    i=0;while i<10 {q_tick(16,0,0,0);i=i+1;}
    h_assert(!load64(q_foes+48),"no instant shot after breaking line of sight");
    while i<20 && !load64(q_foes+48) {q_tick(16,0,0,0);i=i+1;}
    h_assert(load64(q_foes+48),"hard guard promptly reacquires the exposed player");
    q_difficulty=1;return 1;
}
fn test_solo_aim() {
    // Switch from the populated yard without reallocating the five guard slots.
    let e=engine_create(160,90,4096,ENGINE_SOFTWARE);
    q_small_map=1;q_wall_count=0;
    h_assert(e && quay_aim_map(e),"Aim hall");
    q_grid_init();q_round();
    h_assert(q_alive==1 && load64(q_foes+16)==100 && q_pz>0 && load64(q_foes+8)<0,"Aim duel spawns");
    h_assert(q_clear(q_px,q_pz,350) && !q_clear(8900,0,350),"Aim player and side boundary");
    let i=1;
    while i<5 {
        h_assert(!load64(q_foes+i*96+16),"no leftover yard guards in Aim");i=i+1;
    }
    q_pitch=0;q_tap=1;q_tick(16,0,0,0);
    h_assert(!q_hits && q_alive==1 && q_mode==1,"starting cover stops a direct shot");
    let shot=qt_record(0);
    h_assert(load64(shot+8)==QT_LIFE && load64(shot+32)==9000 &&
             load64(shot+56)==9000-q_cover(0,1620,9000,0,0,-1000000,18000),
             "duel tracer stops at the near face of the starting crate");
    qt_tick(QT_LIFE-1);h_assert(load64(shot+8)==1,"last millisecond of the tracer");
    qt_tick(16);h_assert(!load64(shot+8),"tracer expires before the next shot");
    // Both players have moved into the open centre of the hall.
    q_pz=3000;q_spawn(0,0,-3000);q_delay=0;q_bloom=0;q_recovery=0;
    q_pitch=0;q_yaw=0;q_tap=1;q_tick(16,0,0,0);
    h_assert(q_mode==3 && q_won && !q_alive && q_hits==1,"one elimination wins an Aim round");
    let row=q_feed_entry(0);
    h_assert(row && !load8(row+8) && load8(row+9)==1 && !load8(row+10) &&
             load8(row+11)==1 && !q_feed_entry(1),"player headshot on the lone guard");
    h_assert(load64(shot+8)==QT_LIFE && load64(shot+56)==-2750,"tracer stops on the visor");
    q_round();i=0;
    h_assert(!q_feed_entry(0),"new guard round clears the kill feed");
    h_assert(!load64(shot+8),"no tracer on the next round");
    while i<700 && !load64(q_foes+48) {q_tick(16,0,0,0);i=i+1;}
    h_assert(q_alive==1 && load64(q_foes+48),"the lone Aim opponent respawns and fires");
    h_assert(load64(qt_record(1)+8)==QT_LIFE && !load64(shot+8),"guard has an independent tracer");
    // These reaction benchmarks require an unobstructed line before the
    // test wall is introduced. Covered starts are tested above.
    q_wall_count=0;q_grid_init();test_pressure();test_hard_cover();
    engine_close(e);return 1;
}
fn test_guard_ray(x,y) {
    return qh_target(q_foes,0,x,y,3000,0,0,-1000000,6500);
}
fn test_hitboxes() {
    q_small_map=0;q_wall_count=0;q_grid_init();q_round();q_spawn(0,0,-3000);
    let miss=2*6500;
    h_assert(test_guard_ray(0,200)==miss,"shot passes between the shins");
    let boot=test_guard_ray(122,30);
    h_assert(boot<miss && !(boot&1),"boot reaches the ground");
    let shoulder=test_guard_ray(340,1330);
    h_assert(shoulder<miss && !(shoulder&1) && test_guard_ray(340,900)==miss,
             "shoulder armour is wider than the waist");
    h_assert(test_guard_ray(0,1830)==miss,"shot clears the helmet");
    store64(q_foes+24,90000);
    h_assert((test_guard_ray(-220,1620)&1) && test_guard_ray(140,1620)==miss,
             "side view follows the visor and leaves air behind the helmet");
    store64(q_foes+24,180000);
    quay_wall(0,-2600,500,50,1900);
    let wall=q_cover(0,1620,3000,0,0,-1000000,6500);
    h_assert(wall==5550 && qh_target(q_foes,0,0,1620,3000,0,0,-1000000,wall)==2*wall,
             "solid cover clips the ray before the visor");
    // The nearer guard comes second in the target array.
    q_wall_count=0;q_spawn(1,0,0);q_pz=3000;q_pitch=0;
    h_assert(q_shoot() && q_victim==q_foes+96 && load64(q_foes+16)==100 &&
             !load64(q_foes+96+16) && load64(qt_record(0)+56)==250,"nearest guard stops the shot");
    return 1;
}
fn test_incoming_trace(e) {
    h_assert(qt_build(e) && qt_shot(1,0,1620,-5000,0,0,1000000,5000),"incoming shot");
    let muzzle=alloc(24);en_vec(muzzle,0,1620,-4000);
    qt_tick(40);
    h_assert(qt_pose(e,1,0,muzzle,0,1620,0) && en_world(e),"pose incoming tracer");
    let tip=engine_world_position(e,load64(qt_record(1)+72));
    h_assert(load64(tip+16)< -600 && load64(tip+16)> -4000,"luminous tip stays away from camera");
    return 1;
}
fn test_strafe_jump(frame,side) {
    q_reset_motion();q_px=0;q_pz=0;q_yaw=0;
    q_walk(240,0,1,0,0);
    let ms=0;let first=0;
    while ms<2*Q_JUMP_MS {
        let step=en_min(frame,Q_JUMP_MS-ms%Q_JUMP_MS);
        q_yaw=side*ms*120;
        q_walk(step,side,0,0,Q_HOP);ms=ms+step;
        h_assert(q_jump && !q_bob && q_dist(q_vx,q_vz)<=Q_AIR_LIMIT,"unbroken bounded hops without foot bob");
        if ms==Q_JUMP_MS {first=q_dist(q_vx,q_vz);}
    }
    h_assert(q_px*side>5000 && first>6000 && q_dist(q_vx,q_vz)>first,"steering builds speed across hops");
    return first;
}
fn test_movement() {
    q_wall_count=0;q_grid_init();q_round();gui__zero(q_foes,480);
    q_walk(16,0,1,0,0);
    h_assert(q_vz<0 && q_vz> -Q_RUN_SPEED,"accelerate from rest");
    q_walk(200,0,1,0,0);h_assert(q_vz== -Q_RUN_SPEED,"run speed");
    q_walk(60,0,0,0,0);h_assert(q_vz< -2500 && q_move,"release coasts");
    q_walk(240,0,0,0,0);h_assert(!q_vz && !q_move,"friction stops drift");
    q_walk(200,0,1,0,0);q_walk(60,0,-1,0,0);
    h_assert(render__abs(q_vz)<300 && !q_move,"counter-strafe stops earlier");
    q_walk(300,1,1,0,0);
    h_assert(render__abs(q_dist(q_vx,q_vz)-Q_RUN_SPEED)<5,"diagonal run speed");
    q_walk(320,0,1,0,Q_WALK);h_assert(q_dist(q_vx,q_vz)==2200,"walk caps total speed");
    q_reset_motion();
    q_walk(200,0,1,0,0);q_press_jump(0);q_walk(200,0,0,0,0);
    q_yaw=90000;q_press_jump(0);q_walk(470,0,0,0,0);
    h_assert(!q_jump && !q_vx && q_vz== -Q_RUN_SPEED,"free look preserves momentum and early tap expires");
    q_press_jump(0);q_walk(600,0,0,0,0);q_press_jump(0);q_walk(100,0,0,0,0);
    h_assert(q_jump==31 && !q_jump_buffer && q_vz== -Q_RUN_SPEED,"late tap queues one jump before friction");
    q_walk(640,0,0,0,0);h_assert(!q_jump,"no automatic third jump after releasing space");
    q_walk(120,0,0,1,Q_HOP);h_assert(!q_jump,"crouch suppresses takeoff");
    let slow=test_strafe_jump(16,1);let fast=test_strafe_jump(5,-1);
    h_assert(render__abs(slow-fast)<200,"similar air control at different frame rates");
    q_reset_motion();q_px=0;q_pz=0;q_yaw=0;
    quay_wall(1200,0,100,5000,2000);
    q_walk(240,1,1,0,Q_HOP);q_walk(210,0,0,0,0);
    h_assert(q_px<=750 && q_px>700 && q_pz< -900 && !q_vx && q_vz<0,"wall clips only the blocked axis");
    q_wall_count=0;q_round();
    h_assert(!q_vx && !q_vz && !q_jump && !q_jump_buffer,"new round clears movement");
    return 1;
}
// Exercise the live mixer without opening an SDL device.
fn shot_level(dx,yaw) {
    qs_prepare();
    h_assert(qs_remote(1,dx,0,yaw),"remote shot");
    sa_mix(qs_mixer,qs_chunk,QS_FRAMES);
    let l=0;let r=0;let i=0;
    while i<QS_FRAMES {
        l=l+render__abs(sa_s16(qs_chunk+i*4));
        r=r+render__abs(sa_s16(qs_chunk+i*4+2));i=i+1;
    }
    if yaw {h_assert(l>r*2,"turning around mirrors the shot");}
    else {h_assert(r>l*2,"shot from the right");}
    return l+r;
}
fn test_reload_audio(weapon) {
    q_weapon=weapon;q_round();store64(q_mag(),3);qs_prepare();
    h_assert(q_reload(),"reload starts");
    let ms=0;let previous=0;let cues=0;
    while q_load {
        if qs_hand_voice!=previous {
            let v=sa_voice(qs_mixer,qs_hand_voice);let kind=QS_SLEEVE;
            if cues==1 {kind=QS_MAG_OUT+3*weapon;}
            if cues==2 {kind=QS_POUCH;}
            if cues==3 {kind=QS_MAG_IN+3*weapon;}
            if cues==4 {kind=QS_ACTION+3*weapon;}
            h_assert(v && load64(v+SA_CLIP)==qs_clip(kind),"reload cue order and weapon");
            previous=qs_hand_voice;cues=cues+1;
        }
        let dt=7+ms%10;
        q_player_tick(dt,0,0,0,0);sa_mix(qs_mixer,qs_chunk,dt*48);ms=ms+dt;
        h_assert(ms<2100,"reload terminates");
    }
    h_assert(cues==5 && load64(q_mag())==30,"each reload cue once at variable frame times");
    store64(q_mag(),0);q_reload();q_player_tick(530,0,0,0,0);
    q_select(1-weapon);let swap=qs_hand_voice;
    q_player_tick(1800,0,0,0,0);
    h_assert(!q_load && qs_hand_voice==swap && !load64(q_ammo+16*weapon),"swap cancels future reload cues");
    return 1;
}
fn test_step_audio() {
    q_round();gui__zero(q_foes,480);qs_prepare();q_px=0;q_pz=0;q_yaw=0;
    q_walk(800,0,1,0,Q_WALK);q_walk(750,0,1,1,0);
    h_assert(!sa_active(qs_mixer),"silent walk and crouch");
    q_reset_motion();q_walk(380,0,1,0,0);q_walk(290,0,1,0,0);
    h_assert(sa_active(qs_mixer)==2 && load64(sa_slot(qs_mixer,0)+SA_CLIP)==qs_clip(QS_STEP+1) &&
             load64(sa_slot(qs_mixer,1)+SA_CLIP)==qs_clip(QS_STEP),"alternate footfalls");
    qs_prepare();q_walk(Q_JUMP_MS-1,0,0,0,Q_HOP);
    h_assert(!sa_active(qs_mixer),"no footsteps in midair");
    q_walk(1,0,0,0,Q_HOP);
    h_assert(sa_active(qs_mixer)==1 && load64(sa_slot(qs_mixer,0)+SA_CLIP)==qs_clip(QS_LAND),
             "one landing cue even when chaining jumps");
    return 1;
}
fn step_energy(channel) {
    let power=0;let j=0;
    while j<QS_FRAMES {
        let s=sa_s16(qs_chunk+4*j+2*channel);
        power=power+s*s;j=j+1;
    }
    return power;
}
fn enemy_energy(x,z) {
    qs_prepare();qs_listen(0,0,0);qs_enemy_step(x,z,0,0);
    qs_render(QS_FRAMES);return step_energy(0)+step_energy(1);
}
fn test_enemy_steps() {
    q_wall_count=0;let seed=q_seed;
    let near=enemy_energy(3800,0);
    h_assert(near && step_energy(1)>9*step_energy(0),"right boot source favours right ear");
    qs_listen(0,0,180000);qs_render(QS_FRAMES);
    h_assert(step_energy(0)>4*step_energy(1),"turn during an active step");
    h_assert(enemy_energy(0,-3800)>enemy_energy(0,3800),"rear scuff is softer");
    h_assert(enemy_energy(14000,0)<near/3 && !enemy_energy(25000,0),"footstep range");
    quay_wall(2000,0,100,800,2300);
    let muffled=enemy_energy(3800,0);
    h_assert(muffled>0 && muffled<near*2/3 && q_seed==seed,"cover muffles without changing gameplay RNG");
    q_wall_count=0;q_grid_init();q_round();gui__zero(q_foes,480);
    q_px=0;q_pz=0;q_yaw=0;q_spawn(0,-4000,0);store64(q_foes+32,179999);
    qs_prepare();q_tick(8,0,0,0);
    h_assert(sa_active(qs_feet)==1,"moving guard makes one footfall");
    qs_render(QS_FRAMES);h_assert(step_energy(0)>9*step_energy(1),"guard is to the left");
    qs_toggle();h_assert(!sa_active(qs_feet) && !qs_enemy_step(5000,0,1,1),"mute enemy steps");
    qs_toggle();return 1;
}
fn test_sound() {
    let seed=q_seed;
    h_assert(qs_prepare(),"decode both rifles");
    let i=0;
    while i<4 {
        let c=qs_clip(i);let frames=load64(c+8);
        h_assert(frames>QS_RATE/4 && !sa_s16(load64(c)+2*(frames-1)),"natural ending");
        let v=sa_voice(qs_mixer,qs_play(i/2));
        h_assert(v && load64(v+SA_CLIP)==c,"rotate takes per rifle");
        sa_mix(qs_mixer,qs_chunk,QS_FRAMES);
        let j=0;let peak=0;
        while j<QS_FRAMES {
            peak=en_max(peak,render__abs(sa_s16(qs_chunk+4*j)));j=j+1;
        }
        h_assert(peak>14000 && peak<30000,"audible attack with headroom");
        sa_reset(qs_mixer);i=i+1;
    }
    let near=shot_level(4000,0);
    h_assert(shot_level(32000,0)<near/2 && shot_level(4000,180000)>0,"distance and orientation");
    qs_toggle();
    h_assert(!sa_active(qs_mixer) && !qs_play(0) && !qs_remote(1,5000,0,0),"mute clears current and new shots");
    qs_toggle();h_assert(qs_play(1) && q_seed==seed,"audio never advances gameplay RNG");
    test_reload_audio(0);test_reload_audio(1);test_step_audio();test_enemy_steps();
    return 1;
}
fn main() {
    let e=engine_create(160,90,4096,ENGINE_SOFTWARE);
    h_assert(e && q_alloc() && quay_yard(e),"yard");
    q_ammo=alloc(32);q_grid_init();q_round();
    h_assert(q_clear(q_px,q_pz,350) && !q_clear(15800,0,350),"map edges");
    let wall=q_walls;let wx=(load64(wall)+load64(wall+8))/2;
    let wz=(load64(wall+16)+load64(wall+24))/2;
    h_assert(!q_clear(wx,wz,350) && q_cover(wx,800,load64(wall+24)+500,0,0,-1000000,2000)==500,
             "cover blocks players and shots");
    h_assert(q_cover(wx,10000,load64(wall+24)+500,0,0,-1000000,2000)==2000,"shot clears cover");
    q_pitch=65000;
    h_assert(q_shoot() && !q_shoot() && load64(q_mag())==29,"rate limit and shot cost");
    h_assert(q_reload() && !q_shoot() && !q_reload(),"reload lock");
    q_select(1);h_assert(!q_load && load64(q_mag())==30 && load64(q_ammo)==29,"independent magazines");
    q_select(0);h_assert(q_reload(),"reload again");
    let i=0;while i<130 {q_tick(16,0,0,0);i=i+1;}
    h_assert(!q_load && load64(q_mag())==30 && load64(q_mag()+8)==89,"reserve transfer");
    q_round();q_walk(16,0,1,1,0);
    h_assert(q_pz<17500 && q_py<1620,"forward and crouch");
    q_round();q_aiming=1;q_jump=1;i=0;
    while i<12 {q_tick(16,0,0,0);i=i+1;}
    h_assert(q_aim==1000 && q_py>1620,"aim and jump");
    test_rounds();test_difficulty();test_pressure();
    test_incoming_trace(e);engine_close(e);test_solo_aim();test_hitboxes();test_movement();
    test_sound();
    h_print(1,"Laituri 09 match checks passed\n");return 0;
}
