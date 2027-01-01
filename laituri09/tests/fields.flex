// Build each arena in a fresh scene, keeping the simulation alive across
// switches so stale cover, guard records and cached routes are observable.
import "../fields.flex";
import "../transport.flex";
import "../network.flex";
import "../crew.flex";
import "../weapons.flex";

fn field_equipment(e) {
    // Include all five articulated kits and both first-person weapons in
    // the same scene budget as the field, including the densest foliage.
    h_assert(quay_crew(e) && quay_guns(e,engine_group(e,0)),"equipment fits scene");
    let count=engine_count(e);let i=0;
    while i<5 {
        h_assert(quay_remote(e,i,1,i*1200,0,i*36000,0,i*32000,0,0,0,i%2*1000,0,i%2,-1),
                 "articulated patrol pose");
        i=i+1;
    }
    h_assert(engine_count(e)==count,"poses reuse scene nodes");
    return 1;
}

fn field_starts() {
    q_grid_init();q_round();
    h_assert(q_clear(q_px,q_pz,350) && q_alive==5-4*q_small_map,"solo start");
    let i=0;
    while i<5 {
        let b=q_foes+i*96;
        if i<q_alive {
            let x=load64(b);let z=load64(b+8);
            h_assert(load64(b+16)==100 && q_clear(x,z,350),"guard start");
            h_assert(load64(q_grid+q_next(x,z)*8)>0,"guard route to player");
        }else {h_assert(!load64(b+16),"no guards left from previous field");}
        i=i+1;
    }
    let north= -19000;let south=17500;
    if q_small_map {north= -9000;south=9000;}
    i= -1;
    while i<=1 {
        h_assert(q_clear(i*4200,north,350) && q_clear(i*4200,south,350),"team starts");
        i=i+1;
    }
    return 1;
}

fn field_roster(game,team) {
    h_assert(qn_practice(game,team) && qn_field==q_live_field,"practice field");
    h_assert(qn_humans()==1 && qn_team(0)==team && !qn_bot(0),"human side");
    if game==1 || game==2 {
        h_assert(qn_bot_count(team)==q_ally_bots && qn_bot_count(1-team)==q_enemy_bots &&
                 qn_count()==1+q_ally_bots+q_enemy_bots,"independent team sizes");
    }else {h_assert(qn_count()==qn_capacity(),"deathmatch or duel roster");}
    // A reduced roster can leave holes in the seat array.
    let i=0;
    while i<6 {
        if qn_present(i) {
            qn_load(qn_slot(i));qn_others(i);
            h_assert(q_hp==100 && q_free(q_px,q_pz,0),"no overlap with cover or teammates");
        }
        i=i+1;
    }
    return 1;
}

fn field_objectives() {
    h_assert(q_clear(-5800,17500,350) && q_clear(-2950,-19000,350) &&
             q_clear(6900,17500,350) && q_clear(6900,-19000,350),"alternate starts");
    let i=0;
    while i<3 {
        h_assert(q_clear(qn_site_x(i),qn_site_z(i),350),"reachable objective centre");
        if i<2 {h_assert(q_clear(qn_home_x(i),qn_home_z(i),350),"courier start");}
        i=i+1;
    }
    field_roster(0,0);
    let allies=0;
    while allies<=2 {
        let enemies=1;
        while enemies<=3 {
            q_ally_bots=allies;q_enemy_bots=enemies;
            field_roster(1,0);field_roster(2,1);
            enemies=enemies+1;
        }
        allies=allies+1;
    }
    return 1;
}

fn field_duel() {
    let south=q_cover(0,1620,9000,0,0,-1000000,18000);
    let north=q_cover(0,1620,-9000,0,0,1000000,18000);
    h_assert(south==north && south>350 && south<9000,"equal cover at both duel starts");
    q_difficulty=2;q_seed=12977;field_roster(3,0);
    let bot=qn_slot(1);let round=0;
    while round<2 {
        // The second round asks the bot to flank on the opposite side.
        if round {qn_new_round();}
        qn_countdown=0;qn_local_step(0,0);
        h_assert(!q_px && q_pz==9000 && !load64(bot+40) && load64(bot+56)==-9000 &&
                 qb_enemy(1,bot)<0,"duelists cannot see one another at spawn");
        q_yaw=0;q_pitch=0;qn_actions=4;qn_local_step(16,16);
        h_assert(q_shots==1 && !q_hits && q_spark && load64(bot+80)==100,"opening shot hits cover");
        let flank=0;
        while !qn_between && q_time<12000 && q_hp==100 {
            qn_local_step(q_time+16,16);
            let x=load64(bot+40);let z=load64(bot+56);
            h_assert(q_clear(x,z,350),"duelist stays outside cover");
            flank=en_max(flank,render__abs(x));
        }
        h_assert(flank>1000 && load64(bot+224)>0 && q_hp<100,"bot flanks and hits idle player");
        round=round+1;
    }
    return 1;
}

fn range_fire(yaw,pitch) {
    let i=0;while i<20 {q_tick(16,0,0,0);i=i+1;}
    q_yaw=yaw;q_pitch=pitch;return q_shoot();
}
fn field_range() {
    let e=engine_create(320,180,4096,ENGINE_SOFTWARE);
    h_assert(e && qn_clear() && quay_field(e,q_chosen_field(Q_TRAINING)) && q_training(),"shooting range");
    q_grid_init();q_round();
    h_assert(!q_alive && !qn_phase && q_clear(q_px,q_pz,350),"solo firing line");
    let i=0;
    while i<5 {h_assert(!load64(q_foes+96*i+16),"no guards on the range");i=i+1;}
    h_assert(q_shoot() && q_hits==1 && q_bulls==1 && q_shots==1 &&
             load64(qt_record(0)+56)==q_range_z(1),"first shot reaches the centre bull");
    h_assert(q_range_pose(e) && engine_camera(e,0,1620,9000,0,1620,-1000,1750000,20,110000) &&
             engine_render(e) && engine_visible(e,load64(q_range_nodes)),"persistent hole on paper");
    h_assert(q_reload(),"reload range rifle");
    q_time=99999;i=0;
    while i<150 {q_tick(16,0,0,0);i=i+1;}
    h_assert(q_mode==1 && !q_load && load64(q_mag())==30 && load64(q_mag()+8)==90 &&
             !q_marker && q_range_count==1,"unlimited time and reserve, marks survive reloading");
    i=0;
    while i<3 {
        let x=q_range_x(i);let z=q_pz-q_range_z(i);
        h_assert(render__abs(q_dist(x,z)-5000*(i+1))<=1,"target distance from spawn");
        h_assert(range_fire(fixed3_atan2_mdeg(x,z),0) && q_bulls==i+2,"all targets reachable");
        i=i+1;
    }
    h_assert(range_fire(0,2000) && q_hits==5 && q_bulls==4,"outer ring hit");
    h_assert(range_fire(0,6500) && range_fire(0,-30000) && q_spark && q_shots==7 && q_hits==5 &&
             q_range_count==5 && q_range_pose(e),"blocked and off-paper shots leave no holes");
    h_assert(q_range_clear() && !q_shots && !q_hits && !q_bulls && !q_range_count &&
             q_range_pose(e) && engine_render(e) && !engine_visible(e,load64(q_range_nodes)),"clean targets");
    // Holding fire must use the live recoil curve, including misses above
    // the paper. Do not silently clamp the spray pattern to the target.
    q_round();q_trigger=1;i=0;
    while i<250 {q_tick(16,0,0,0);i=i+1;}
    q_trigger=0;
    h_assert(q_shots==30 && q_hits>0 && q_hits<q_shots && q_hits==q_range_count &&
             q_range_pose(e),"uncompensated full magazine");
    q_range_clear();i=0;
    while i<Q_RANGE_MARKS {
        q_range_shot(0,0,-1000000,65000);i=i+1;
    }
    h_assert(q_range_pose(e) && q_range_count==Q_RANGE_MARKS,"fill the impact pool");
    let nodes=engine_count(e);
    q_range_shot(30000,0,-1000000,65000);
    h_assert(q_range_pose(e) && engine_render(e) && q_range_count==Q_RANGE_MARKS+1 && engine_count(e)==nodes &&
             load64(engine_world_position(e,load64(q_range_nodes)))==300,"reuse the oldest hole");
    engine_close(e);return 1;
}

fn main() {
    h_assert(q_alloc() && qn_init(),"simulation storage");
    let asset=0;
    while asset<10 {
        let image=qmat_image(asset);
        h_assert(image,"decode embedded surface and verify its dimensions");
        image_free(image);asset=asset+1;
    }
    q_ammo=alloc(32);qs_muted=1;
    let id=0;
    while id<5 {
        let e=engine_create(160,90,4096,ENGINE_SOFTWARE);
        h_assert(e && qn_clear() && quay_field(e,id),q_field_name(id));
        h_assert(q_live_field==id && q_small_map==(id>=3) && q_wall_count,"field dimensions and cover");
        field_equipment(e);field_starts();
        if id<3 {q_field_choice=id;field_objectives();}
        else {q_aim_choice=id;field_duel();}
        engine_close(e);id=id+1;
    }
    field_range();
    h_print(1,"Laituri 09 field checks passed\n");return 0;
}
