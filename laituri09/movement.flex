import "arena.flex";
import "sound.flex";

// World velocity in mm/s. Keep fractional millimetres between frames,
// including when a player changes direction or takes off.
global q_vx=0;
global q_vz=0;
global q_rem_x=0;
global q_rem_z=0;
global q_jump_buffer=0;
global q_crouch=0;
global q_jump=0;
global q_bob=0;
global q_move=0;
global q_footfall=0;
global Q_RUN_SPEED=5000;
global Q_AIR_LIMIT=7500;
global Q_JUMP_MS=670;
global Q_HOP=256;
global Q_WALK=512;
global q_move_keys=0;

fn q_reset_motion() {
    q_vx=0;q_vz=0;q_rem_x=0;q_rem_z=0;q_jump_buffer=0;
    q_crouch=0;q_jump=0;q_bob=0;q_move=0;q_footfall=0;return 1;
}
fn q_jump_height(t) {return t*(Q_JUMP_MS-t)/205;}
fn q_press_jump(low) {
    // A quick tap in the final 100 ms queues just one more takeoff.
    if !low && (!q_jump || q_jump>=Q_JUMP_MS-100) {q_jump_buffer=1;}
    return 1;
}
fn q_limit_speed(speed,limit) {
    if speed>limit {q_vx=q_vx*limit/speed;q_vz=q_vz*limit/speed;}
    return 1;
}
fn q_accelerate(dt,x,z,limit) {
    let speed=q_dist(q_vx,q_vz);let cap=limit;
    if !q_jump && speed {
        // A minimum friction term stops the final slow slide. An opposing
        // movement key adds braking acceleration during a counter-strafe.
        let drop=en_max(speed,1800)*8*dt/1000;
        let remaining=en_max(0,speed-drop);
        q_limit_speed(speed,remaining);cap=en_max(remaining,limit);
    }
    if !x && !z {return 1;}
    let along=(q_vx*x+q_vz*z)/1000000;
    let gain=limit*12*dt/1000;let target=limit;
    if q_jump {
        // Limit the component along the requested direction. A smooth
        // sideways turn can add speed while the old momentum carries on.
        // A standing jump can still accelerate up to normal running speed.
        target=en_max(1000,along+limit-speed);
        gain=limit*5*dt/1000;cap=Q_AIR_LIMIT;
    }
    let add=en_min(gain,target-along);
    if add>0 {
        q_vx=q_vx+x*add/1000000;q_vz=q_vz+z*add/1000000;
        q_limit_speed(q_dist(q_vx,q_vz),cap);
    }
    return 1;
}
fn q_slide(dt) {
    q_rem_x=q_rem_x+q_vx*dt;q_rem_z=q_rem_z+q_vz*dt;
    let dx=q_rem_x/1000;let dz=q_rem_z/1000;
    // Cancel only the blocked component so the other axis slides freely.
    if dx {
        if q_free(q_px+dx,q_pz,0) {q_px=q_px+dx;q_rem_x=q_rem_x-dx*1000;}
        else {q_vx=0;q_rem_x=0;}
    }
    if dz {
        if q_free(q_px,q_pz+dz,0) {q_pz=q_pz+dz;q_rem_z=q_rem_z-dz*1000;}
        else {q_vz=0;q_rem_z=0;}
    }
    return 1;
}
fn q_walk(dt,side,forward,low,buttons) {
    // The host simulates other seats silently but must still report
    // their real ground contacts, including a landing between hops.
    q_footfall=0;
    let c=fixed3_cos(q_yaw);let s=fixed3_sin(q_yaw);
    let x=c*side+s*forward;let z=s*side-c*forward;
    if side && forward {x=x*707107/1000000;z=z*707107/1000000;}
    let slow=buttons&Q_WALK;let hop=buttons&Q_HOP;
    if low {q_jump_buffer=0;}
    while dt>0 {
        // Resolve takeoff before ground friction, including a landing
        // partway through a frame. Split long frames into small steps.
        if !q_jump && !low && (hop || q_jump_buffer) {q_jump=1;q_jump_buffer=0;}
        let step=en_min(dt,4);
        // Jump time is one-based. Zero is reserved for standing.
        if q_jump {step=en_min(step,Q_JUMP_MS+1-q_jump);}
        q_crouch=render__limit(q_crouch+(2*low-1)*step*6,0,1000);
        let limit=Q_RUN_SPEED-q_crouch*2-q_aim*3/2;
        if slow {limit=en_min(limit,2200);}
        q_accelerate(step,x,z,limit);
        q_slide(step);
        let speed=q_dist(q_vx,q_vz);
        q_move=speed>1000;
        if q_jump {
            q_bob=0;q_jump=q_jump+step;
            if q_jump>Q_JUMP_MS {
                q_jump=0;
                if !low && !slow {q_footfall=1;qs_step(0,speed,1);}
                if !low && (hop || q_jump_buffer) {q_jump=1;q_jump_buffer=0;}
            }
        }else if q_move {
            let phase=q_bob;q_bob=(q_bob+speed*step*124/1000)%360000;
            if !low && !slow && phase/180000!=q_bob/180000 {
                q_footfall=1;qs_step(q_bob/180000,speed,0);
            }
        }else {q_bob=0;}
        dt=dt-step;
    }
    q_py=1620-q_crouch*55/100+fixed3_sin(2*q_bob)*16/1000000+q_jump_height(q_jump);
    return 1;
}
