// A shot uses the same joint pose on the host, in prediction and in the
// visible rig. All distances are in mm. No scene or GPU readback is needed.
import "arena.flex";
import "pose.flex";

global qh_scratch=0;

// Transform the ray into a child's coordinates with the transpose of its
// rotation. Translation applies only to the origin. In-place use is safe.
fn qh_local(out,ray,x,y,z,rx,ry,rz) {
    x=load64(ray)-x;y=load64(ray+8)-y;z=load64(ray+16)-z;
    let dx=load64(ray+24);let dy=load64(ray+32);let dz=load64(ray+40);
    if !rx && !ry && !rz {
        en_vec(out,x,y,z);en_vec(out+24,dx,dy,dz);return out;
    }
    let m=en_rotation(qh_scratch,rx,ry,rz);
    en_vec(out,en_dot(m,x,y,z),en_dot(m+24,x,y,z),en_dot(m+48,x,y,z));
    en_vec(out+24,en_dot(m,dx,dy,dz),en_dot(m+24,dx,dy,dz),en_dot(m+48,dx,dy,dz));
    return out;
}
fn qh_joint(out,ray,p) {
    return qh_local(out,ray,load64(p),load64(p+8),load64(p+16),load64(p+24),load64(p+32),load64(p+40));
}

// Clip against the outer box first. On a bevel, advance to the tangent
// plane of the rounded surface until the ray hits or points away from it.
fn qh_part(ray,limit,x,y,z,w,h,d,r) {
    x=load64(ray)-x;y=load64(ray+8)-y;z=load64(ray+16)-z;
    let dx=load64(ray+24);let dy=load64(ray+32);let dz=load64(ray+40);
    w=(w+1)/2;h=(h+1)/2;d=(d+1)/2;
    let t=q_box(x,y,z,dx,dy,dz,-w,w,-h,h,-d,d,limit);
    while t<limit {
        let u=x+dx*t/1000000;let v=y+dy*t/1000000;let a=z+dz*t/1000000;
        u=u-render__limit(u,r-w,w-r);v=v-render__limit(v,r-h,h-r);a=a-render__limit(a,r-d,d-r);
        let length=fixed3_root(u*u+v*v+a*a);
        if length<=r+1 {return t;}
        let approach= -(u*dx+v*dy+a*dz);
        if approach<=0 {return limit;}
        t=t+en_max(1,(length-r)*length*1000000/approach);
    }
    return limit;
}

// Group adjacent layers of armour into one volume. Keep the two legs
// independent down to the toes, including folded knees and tucked boots.
fn qh_leg(ray,hip,p,side,best) {
    qh_joint(ray,hip,p);
    best=qh_part(ray,best,0,-203,-8,202,406,235,48);
    best=qh_part(ray,best,side*99,-212,3,68,176,154,25);
    qh_joint(ray,ray,p+48);
    best=qh_part(ray,best,0,-144,-9,170,365,202,42);
    best=qh_part(ray,best,0,-20,-83,188,153,151,35);
    qh_joint(ray,ray,p+96);
    best=qh_part(ray,best,0,15,2,190,157,211,38);
    return qh_part(ray,best,0,-50,-56,205,130,325,24);
}
fn qh_arms(ray,body,pose,best) {
    let arms=qh_joint(ray,body,pose+QP_ARMS);let arm=ray+48;
    qh_local(arm,arms,-267,362,-164,44000,0,-6000);
    best=qh_part(arm,best,0,0,0,161,398,187,45);
    qh_local(arm,arms,293,359,-83,24000,0,6000);
    best=qh_part(arm,best,0,0,0,162,352,178,44);
    // Both forearms move with recoil. The rifle itself is not a target.
    qh_joint(arms,arms,pose+QP_GUN);
    qh_local(arm,arms,-231,-169,-210,21000,-44000,0);
    best=qh_part(arm,best,0,0,0,146,151,482,37);
    qh_local(arm,arms,89,-201,13,37000,35000,0);
    return qh_part(arm,best,0,0,0,145,163,321,38);
}
fn qh_helmet(ray,best) {
    best=qh_part(ray,best,0,-33,0,282,260,286,72);
    best=qh_part(ray,best,0,81,4,345,183,352,76);
    best=qh_part(ray,best,0,43,-92,355,56,238,22);
    best=qh_part(ray,best,0,-9,-124,306,96,113,36);
    best=qh_part(ray,best,0,-8,-169,261,40,52,16);
    best=qh_part(ray,best,0,-102,-113,157,133,126,37);
    return qh_part(ray,best,0,-11,11,390,173,136,30);
}

// Return twice the nearest distance, with the low bit set for a headshot.
// The incoming limit already includes solid cover and any closer actors.
fn qh_target(b,duel,x,y,z,dx,dy,dz,limit) {
    let pitch=0;let jump=0;let crouch=0;let hit=load64(b+40);
    if duel {
        pitch=load64(b+64);jump=load64(b+72);crouch=load64(b+88);
        hit=en_min(1000,hit*4);
    }
    x=x-load64(b);y=y-jump;z=z-load64(b+8);
    if q_box(x,y,z,dx,dy,dz,-1200,1200,-200,2100,-1200,1200,limit)>=limit {return 2*limit;}
    // One rotation basis, eleven joint transforms and four temporary rays.
    if !qh_scratch {qh_scratch=alloc(72+QP_BYTES+4*48);h_assert(qh_scratch>0,"hitbox storage");}
    let pose=qh_scratch+72;let hip=pose+QP_BYTES;let body=hip+48;let ray=body+48;
    qp_pose(pose,pitch,load64(b+32),hit,load64(b+48)>0,0,crouch,jump);
    en_vec(hip,x,y,z);en_vec(hip+24,dx,dy,dz);
    qh_local(hip,hip,0,0,0,0,load64(b+24),0);
    qh_joint(hip,hip,pose+QP_HIP);qh_joint(body,hip,pose+QP_BODY);
    let best=qh_part(hip,limit,0,9,0,408,226,250,59);
    best=qh_part(hip,best,0,87,0,465,99,321,25);
    best=qh_part(body,best,0,331,0,437,531,287,82);
    best=qh_part(body,best,0,579,0,278,178,236,48);
    best=qh_part(body,best,0,424,-115,417,295,165,48);
    best=qh_part(body,best,0,385,156,364,378,185,48);
    let side= -1;
    while side<=1 {
        best=qh_part(hip,best,side*223,56,11,104,172,211,19);
        best=qh_part(body,best,side*277,484,-36,189,195,264,60);
        best=qh_part(body,best,side*84,260,-154,147,178,111,22);
        side=side+2;
    }
    best=qh_leg(ray,hip,pose+QP_LEFT,-1,best);
    best=qh_leg(ray,hip,pose+QP_RIGHT,1,best);
    best=qh_arms(ray,body,pose,best);
    let head=qh_helmet(qh_joint(ray,body,pose+QP_HEAD),best);
    if head<best {return 2*head+1;}
    return 2*best;
}
