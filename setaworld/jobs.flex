// Four optional contracts. Freeroam never holds the player at a menu.
import "citizens.flex";

global goal_x=0;
global goal_z=0;
global waypoint=0;
global mark_x=0;
global mark_z=0;
global job_select=1;
global job_reward=0;
global finish_ms=0;
global last_job=0;
global restock_ms=0;
global hoop=0;
global target_boards=0;
global target_mask=0;
global range_ready=0;
global menu_mode=0;
global cursor_x=0;
global cursor_y=0;
global range_x=304000;
global range_z=121000;
global checkpoint_ms=0;

fn contract(id) {
    if id==1 {return "Coast Run";}
    if id==2 {return "Special Delivery";}
    if id==3 {return "Customs Raid";}
    if id==4 {return "Straight Shot";}
    return "Free roam";
}
fn fee(id) {
    if id==1 {return 600;}if id==2 {return 850;}if id==3 {return 1200;}
    return 350;
}
fn next_task() {
    if mission==1 {
        if !car_id {return "Find a car";}
        if !stage {return "Drive through the start gate";}
        return "Beat the clock";
    }
    if mission==2 {
        if !car_id {return "Find a car";}
        if !stage {return "Collect the parcel at South Marina";}
        if stage==1 {return "Take the south bridge";}
        if stage==2 {return "Deliver to Breakwater";}
        if stage==3 {return "Take the north bridge";}
        return "Return to West End";
    }
    if mission==3 {
        if !stage {return "Reach the customs sheds";}
        if stage==1 {return "Clear the dock guards";}
        if car_id {return "Get out of the car";}
        return "Recover the case";
    }
    if mission==4 {
        if !stage {return "Walk to the seafront range";}
        if car_id {return "Get out of the car";}
        return "Shoot all six orange targets";
    }
    if waypoint {return "Custom waypoint";}
    return "Explore Port Seta";
}
fn navigation() {return mission || waypoint;}
fn dest(x,z) {goal_x=x;goal_z=z;return 1;}
fn set_goal() {
    if mission==1 {
        if !stage || stage==8 {return dest(288000,96000);}
        if stage==1 {return dest(288000,-96000);}
        if stage==2 {return dest(96000,-96000);}
        if stage==3 {return dest(96000,-192000);}
        if stage==4 {return dest(-96000,-192000);}
        if stage==5 {return dest(-96000,96000);}
        if stage==6 {return dest(0,96000);}
        if stage==7 {return dest(192000,96000);}
    }
    if mission==2 {
        if !stage {return dest(96000,288000);}
        if stage==1 {return dest(-358000,96000);}
        if stage==2 {return dest(-576000,-96000);}
        if stage==3 {return dest(-358000,-96000);}
        return dest(-192000,-55000);
    }
    if mission==3 {
        if !stage {
            if px> -326000 {return dest(-356000,96000);}
            return dest(-462000,88400);
        }
        if stage==1 {
            let closest=2000000;let i=sentries;
            while i<officers {
                let a=actor(i);
                if get(a,A_ZONE)==1 && get(a,A_HP)>0 {
                    let dist=length2(get(a,AX)-px,get(a,AZ)-pz);
                    if dist<closest {closest=dist;dest(get(a,AX),get(a,AZ));}
                }
                i=i+1;
            }
            if closest<2000000 {return 1;}
        }
        return dest(-502000,43500);
    }
    if mission==4 {return dest(range_x,range_z);}
    if waypoint {return dest(mark_x,mark_z);}
    return 0;
}
fn start_job(id) {
    mission=id;stage=0;mission_ms=0;waypoint=0;finish_ms=0;note_ms=0;
    target_mask=0;range_ready=0;guard_count=0;checkpoint_ms=0;
    if mission==3 {
        let i=sentries;
        while i<officers {
            let a=actor(i);
            if get(a,A_ZONE)==1 {
                put(a,A_HP,100);put(a,A_DOWN,0);put(a,AX,get(a,A_HOME_X));
                put(a,AZ,get(a,A_HOME_Z));put(a,A_SCARED,0);put(a,A_WAIT,1100);
            }
            i=i+1;
        }
    }
    set_goal();
    if id {sfx(8);}else {inform("Free roam",1450);}
    return 1;
}
fn complete() {
    job_reward=fee(mission);cash=cash+job_reward;
    completed=completed | (1<<(mission-1));
    if mission==1 && (!lap_best || mission_ms<lap_best) {lap_best=mission_ms;}
    last_job=mission;mission=0;finish_ms=4250;note_ms=0;
    sfx(9);return 1;
}
fn in_service(x,z) {return abs1(x-px)<11900 && abs1(z-pz)<10900;}
fn service_here() {
    return in_service(144000,144000) || in_service(-240000,-48000) || in_service(48000,240000);
}
fn respray() {
    if !car_id || !service_here() {inform("Drive into a fuel station to respray",1850);return 0;}
    if speed_kmh(car_id)>2 {inform("Stop to respray",1300);return 0;}
    if cash<100 {inform("Respray costs $100   /   Earn cash on jobs",1850);return 0;}
    let c=put(car_id,COLOUR,(get(car_id,COLOUR)+1)%9);
    let parts=get(car_id,AUX);let i=2;
    while i<7 {
        if get(parts,i) {engine_set_material(world,get(parts,i),get(finishes,c));}
        i=i+1;
    }
    cash=cash-100;clear_patrol();sfx(8);inform("New paint   /   Patrol lost   /   -$100",2200);
    return 1;
}
fn board_z(i) {return range_z+(i*2-5)*2400;}
fn board_x(i) {return 314000+i%3*2600;}
fn board_y(i) {return 1680+(i%2)*770;}
fn range_hit(x,y,z,dx,dy,dz) {
    if mission!=4 || !stage || car_id || dx<=0 || length2(px-range_x,pz-range_z)>11000 {return 0;}
    let i=0;
    while i<6 {
        let d=(board_x(i)-x)*1000/dx;
        if !(target_mask&(1<<i)) && d>0 && d<shot_range &&
           sq(y+dy*d/1000-board_y(i))+sq(z+dz*d/1000-board_z(i))<sq(753) {
            shot_target=0;shot_vehicle=0;shot_range=d;return 1<<i;
        }
        i=i+1;
    }
    return 0;
}
fn stage_step() {
    stage=stage+1;checkpoint_ms=725;sfx(8);set_goal();return 1;
}
fn job_step() {
    finish_ms=max2(0,finish_ms-10);checkpoint_ms=max2(0,checkpoint_ms-10);
    if !service_here() {restock_ms=0;}
    else if !restock_ms {
        restock_ms=1;supply();inform("Restocked   /   Health, ammo and repairs",2300);sfx(8);
    }
    if !navigation() {return 0;}
    set_goal();let distance=length2(px-goal_x,pz-goal_z);
    if !mission {
        if distance<5400 {waypoint=0;inform("Waypoint reached",1260);sfx(8);}
        return 0;
    }
    if mission==1 {
        if stage {
            mission_ms=mission_ms+10;
            if mission_ms>=110000 {mission=0;inform("Time up   /   Open jobs to retry",3200);return 0;}
        }
        if car_id && distance<12400 {
            if stage==8 {return complete();}
            return stage_step();
        }
    }
    if mission==2 && car_id && distance<12300 {
        if stage==4 {return complete();}
        return stage_step();
    }
    if mission==3 {
        if !stage && px< -420000 && pz>22000 && pz<116000 {stage_step();}
        if stage==1 && guard_count>=5 {stage_step();}
        if stage==2 && !car_id && length2(px+502000,pz-43500)<3200 {return complete();}
    }
    if mission==4 {
        if !stage && distance<8500 && px>=range_x-4100 && !car_id {
            stage_step();supply();
            // Frame the middle of the boards from either end of the line.
            let dx=board_x(1)-px;let dz=range_z-pz;
            yaw=bearing(dx,dz);pitch=fixed3_atan2_mdeg(435,length2(dx,dz));facing=yaw;
            inform("Aim across the water",2000);
        }
        if stage && (distance>11000 || px<range_x-4650) {stage=0;}
        if target_mask==63 {return complete();}
    }
    return 1;
}
fn jobs_init() {
    hoop=group(0,0,0,0);let amber=light_mat(0xffad39,1120);
    let rim=engine_drum(world,5300,4880,77,0,48);
    flags(shape(hoop,rim,amber,0,0,0),ENGINE_NO_SHADOW);
    target_boards=engine_buffer(6*8);
    let i=0;
    while i<6 {
        let x=board_x(i);let z=board_z(i);let y=board_y(i);
        let p=put(target_boards,i,group(0,x,y,z));
        rot(cylinder(p,terracotta,0,0,0,756,139,32),0,0,90000);
        rot(cylinder(p,ivory,-78,0,0,531,29,32),0,0,90000);
        rot(cylinder(p,amber,-102,0,0,335,33,24),0,0,90000);
        rot(cylinder(p,steel,-125,0,0,164,22,18),0,0,90000);
        cylinder(p,steel,130,-(y+3200)/2,0,75,y+3200,10);
        i=i+1;
    }
    return 1;
}
fn job_pose() {
    let i=0;
    while i<6 {
        visible(get(target_boards,i),mission==4 && !(target_mask&(1<<i)));i=i+1;
    }
    if !navigation() || (mission==3 && stage==1) || (mission==4 && stage) ||
       sq(px-goal_x)+sq(pz-goal_z)>sq(147000) {visible(hoop,0);return 0;}
    visible(hoop,1);pos(hoop,goal_x,street_y(goal_x,goal_z)+112,goal_z);
    let scale=1000;
    if mission==1 || mission==2 {scale=1920;}
    if mission==3 && stage==2 {scale=450;}
    engine_scale(world,hoop,scale);return 1;
}
