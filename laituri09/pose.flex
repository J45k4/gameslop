// Shared by the character rig and shot tests. Each joint has a parent-local
// position in millimetres and an XYZ rotation in millidegrees.
import "engine";

global QP_HIP=0;
global QP_BODY=48;
global QP_LEFT=96;
global QP_RIGHT=240;
global QP_HEAD=384;
global QP_ARMS=432;
global QP_GUN=480;
global QP_BYTES=528;

fn qp_joint(p,x,y,z,rx,ry,rz) {
    en_vec(p,x,y,z);en_vec(p+24,rx,ry,rz);return p;
}
// Bend the knee as the boot swings forward, cancelling pitch at the ankle.
fn qp_step(p,side,stride,bend,lift,tilt) {
    if lift>0 {bend=bend+17*lift;}
    qp_joint(p,side*122,0,0,24*stride+bend,0,tilt);
    qp_joint(p+48,0,-388,0,-2*bend,0,0);
    return qp_joint(p+96,0,-337,0,-24*stride+bend,0,0);
}
fn qp_pose(p,pitch,walk,hit,fire,death,crouch,jump) {
    let alive=1000-death;
    crouch=crouch*alive/1000;pitch=pitch*alive/1000;
    let stride=fixed3_sin(walk)*alive/1000000;
    let lift=0;if walk {lift=fixed3_cos(walk)*alive/1000000;}
    stride=stride*(1000-crouch/2)/1000;lift=lift*(1000-crouch)/1000;
    let reach=stride;if reach<0 {reach= -reach;}
    // Let the knees give first. Ease the back onto the floor and lower
    // the carbine across the chest instead of leaving it aimed vertically.
    let settle=death*death*(3000-2*death)/1000000;
    let fall=90*settle;
    let buckle=fixed3_sin(death*180)/1000;
    // Solve the knee angle from the live eye-height drop and 725 mm leg span.
    let drop=535*crouch/1000;let bend=6*reach*(1000-crouch)/1000;
    if drop {bend=bend+fixed3_atan2_mdeg(fixed3_root(drop*(1450-drop)),725-drop);}
    let height=231+(609-drop)*fixed3_cos(fall)/1000000-reach*reach/15000-buckle*60/1000;
    let fold=(12*buckle+4*settle)*alive/1000+6*settle;
    bend=bend+fold;
    let torso=pitch/6-8*crouch;let aim=pitch-torso;
    qp_joint(p+QP_HIP,0,height,death/4,fall,0,0);
    qp_joint(p+QP_BODY,0,0,0,hit*12+torso,3*stride,hit*7);
    let tuck=jump*alive/1000;
    qp_step(p+QP_LEFT,-1,stride+tuck-settle/3,bend+34*tuck,lift,-10*settle);
    qp_step(p+QP_RIGHT,1,-stride-tuck-settle/3,bend+21*tuck+4*settle,-lift,6*settle);
    qp_joint(p+QP_HEAD,0,781,-55,hit*9+aim/2,-3*stride+19*settle,settle*15);
    aim=aim-53*settle;
    // Pivot both arms about the shoulders and clear the helmet at steep angles.
    let s=fixed3_sin(aim);let c=1000000-fixed3_cos(aim);
    qp_joint(p+QP_ARMS,aim*aim/79000000,(514*c-36*s)/1000000,(-36*c-514*s)/1000000,aim,0,0);
    qp_joint(p+QP_GUN,153+aim*aim/133000000,514,-245,fire*4900-settle*15,settle*4,settle*8);
    return p;
}
