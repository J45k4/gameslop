// The audio mixer has its own random stream. Changing the sound settings
// must never change recoil, hit detection or the order of bot actions.
import "engine";
import "arena.flex";
import "game/spatial-audio.flex";
import "crypto/base64.flex";
import "shots.flex";
import "foley.flex";

global QS_RATE=48000;
global QS_FRAMES=1536;
global QS_MAG_OUT=4;
global QS_MAG_IN=5;
global QS_ACTION=6;
global QS_HANDLE=10;
global QS_LATCH=11;
global QS_STEP=12;
global QS_LAND=14;
global QS_SLEEVE=15;
global QS_POUCH=16;
global QS_HIT=17;
global qs_device=0;
global qs_output_rate=0;
global qs_tail=0;
global qs_mixer=0;
global qs_feet=0;
global qs_yaw=0;
global qs_bank=0;
global qs_chunk=0;
global qs_muted=0;
global qs_takes=0;
global qs_hand_voice=0;

fn qs_clip(i) {return qs_bank+i*32;}
fn qs_decode(i,src,rate) {
    if !src {return 0;}
    let n=h_len(src);let capacity=n/4*3;
    let pcm=h_take(capacity);let size=crypto_unbase64(src,n,pcm,capacity);
    if size<=0 || size%2 {return 0;}
    return sa_clip_init(qs_clip(i),pcm,size/2,rate,-1);
}
fn qs_make_hit() {
    let n=1400;let v=h_take(n*2);let seed=29;let low=0;
    let i=0;
    while i<n {
        seed=(seed*1664525+1013904223)&0xffffffff;
        let noise=(seed>>16)-32768;low=low+(noise-low)/4;
        let sample=(low+noise/3)*(n-i)/1750;
        store8(v+i*2,sample);store8(v+i*2+1,sample>>8);i=i+1;
    }
    return sa_clip_init(qs_clip(QS_HIT),v,n,22050,-1);
}
fn qs_prepare_rate(rate) {
    // All voices and their samples are reused across rounds and maps.
    qs_takes=0;qs_hand_voice=0;qs_tail=0;
    if qs_mixer {
        if rate!=qs_output_rate {return 0;}
        sa_reset(qs_feet);sa_reset(qs_mixer);return 1;
    }
    qs_bank=h_take((QS_HIT+1)*32);qs_chunk=h_take(QS_FRAMES*4);
    let i=0;
    while i<QS_MAG_OUT {if !qs_decode(i,qs_recording(i),QS_RATE) {return 0;}i=i+1;}
    while i<QS_HIT {if !qs_decode(i,qs_foley(i),24000) {return 0;}i=i+1;}
    qs_make_hit();
    // Footfalls stay at their world positions while the listener turns.
    // Keep the gun and equipment mix in its original head-relative frame.
    qs_feet=sa_create(rate,12);if !qs_feet {return 0;}
    sa_range(qs_feet,4000,24000);
    qs_mixer=sa_create(rate,24);if !qs_mixer {return 0;}
    sa_range(qs_mixer,6500,75000);sa_room(qs_mixer,55,180);
    qs_output_rate=rate;return 1;
}
fn qs_prepare() {return qs_prepare_rate(QS_RATE);}
fn qs_shot(weapon,side,back,remote) {
    if !qs_mixer || qs_muted || weapon<0 || weapon>1 {return 0;}
    // Alternate takes separately for each rifle and perspective. Tiny
    // gain and pitch differences break up the repeating burst pattern.
    let bit=1<<(weapon+2*remote);
    let clip=qs_clip(2*weapon+((qs_takes&bit)!=0));qs_takes=qs_takes^bit;
    let gain=1000;let priority=3;
    if remote {gain=440;priority=1;}
    gain=gain*(970+sa_random(qs_mixer,61))/1000;
    return sa_play(qs_mixer,clip,side,0,back,gain,984+sa_random(qs_mixer,33),priority);
}
fn qs_remote(weapon,dx,dz,yaw) {
    // Express the source in the listener's frame at the instant of firing.
    // The SDK handles distance rolloff, ear delay and rear filtering.
    let c=fixed3_cos(yaw);let s=fixed3_sin(yaw);
    return qs_shot(weapon,(dx*c+dz*s)/1000000,(dz*c-dx*s)/1000000,1);
}
fn qs_play(kind) {
    if !qs_mixer || qs_muted {return 0;}
    if kind<2 {return qs_shot(kind,0,0,0);}
    if kind!=QS_HIT {return 0;}
    return sa_play(qs_mixer,qs_clip(kind),0,0,0,476,1000,2);
}
fn qs_hand(kind,gain,speed) {
    if !qs_mixer || qs_muted {return 0;}
    if qs_hand_voice {sa_stop(qs_mixer,qs_hand_voice,8);}
    qs_hand_voice=sa_play(qs_mixer,qs_clip(kind),55,0,0,gain,speed,2);
    return qs_hand_voice;
}
fn qs_draw(weapon) {
    if !qs_hand(QS_HANDLE,125,920+weapon*100) {return 0;}
    return sa_play(qs_mixer,qs_clip(QS_LATCH),55,0,0,240,850+weapon*160,2);
}
// Follow the hand and magazine in quay_weapon_pose. Trigger on crossings
// so pausing or cancelling a reload cannot play future cues. The M4
// insertion clip includes a longer slide before its latch clicks home.
fn qs_reload(weapon,before,after,empty) {
    if !qs_mixer || qs_muted {return 0;}
    let offset=weapon*3;let rate=890+weapon*110;
    if before<205 && after>=205 {qs_hand(QS_MAG_OUT+offset,362,rate);}
    if before<420 && after>=420 {qs_hand(QS_POUCH,165,rate+75);}
    let insert=764-weapon*114;
    if before<insert && after>=insert {qs_hand(QS_MAG_IN+offset,475,rate);}
    if before<860 && after>=860 {qs_hand(QS_ACTION+offset,300+empty*160,rate);}
    return 1;
}
fn qs_step(right,speed,landing) {
    if !qs_mixer || qs_muted {return 0;}
    let pitch=960+sa_random(qs_mixer,81);
    if landing {return sa_play(qs_mixer,qs_clip(QS_LAND),0,0,0,355,pitch-65,2);}
    let gain=100+en_min(speed,5000)/40+sa_random(qs_mixer,24);
    return sa_play(qs_mixer,qs_clip(QS_STEP+right),right*110-55,0,0,gain,pitch,2);
}
fn qs_listen(x,z,yaw) {
    if qs_feet {qs_yaw=yaw;sa_listener(qs_feet,x,0,z,yaw);}
    return 1;
}
fn qs_enemy_step(x,z,right,landing) {
    if !qs_feet || qs_muted {return 0;}
    let clip=QS_STEP+right;let gain=315;let pitch=960+sa_random(qs_feet,81);
    if landing {clip=QS_LAND;gain=415;pitch=pitch-65;}
    let voice=sa_play(qs_feet,qs_clip(clip),x,0,z,gain,pitch,1);
    if !voice {return 0;}
    // Soften the initial scuff behind the head. Sample obstruction once
    // per contact, from ear height to the boot. The SDK keeps tracking
    // the direction of the remaining sound as the listener turns.
    let ox=game_x(qs_feet);let oz=game_z(qs_feet);
    let dx=x-ox;let dz=z-oz;let d=q_dist(dx,dz);
    if d {
        let rear=en_max(0,(dz*fixed3_cos(qs_yaw)-dx*fixed3_sin(qs_yaw))/d);
        let loss=rear/4000;
        if q_cover(ox,1550,oz,dx*1000000/d,-1400000000/d,dz*1000000/d,d)<d {loss=loss+480;}
        sa_occlude(qs_feet,voice,loss);
    }
    return voice;
}
fn qs_toggle() {
    qs_muted=!qs_muted;
    if qs_muted && qs_mixer {
        sa_reset(qs_mixer);sa_reset(qs_feet);qs_tail=0;
    }
    return 1;
}
fn qs_render(n) {
    if !sa_active(qs_feet) {return sa_mix(qs_mixer,qs_chunk,n);}
    sa_mix(qs_feet,qs_chunk,n);
    return sa_mix_over(qs_mixer,qs_chunk,n);
}
// Web Audio pulls at most 1024 stereo frames. Let the room decay before
// suspending the queue so a later shot cannot resume an old echo.
fn qs_samples(n) {
    if !qs_device || !qs_mixer || qs_muted || n<1 || n>1024 {return 0;}
    if sa_active(qs_mixer) {qs_tail=qs_output_rate/4;}
    else if qs_tail>0 {qs_tail=qs_tail-n;}
    else if !sa_active(qs_feet) {return 0;}
    qs_render(n);return qs_chunk;
}
