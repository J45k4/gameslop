// Original non-musical effects. The fixed-size voice pool and oscillator
// phases persist across Web Audio blocks. No network or sampled tracks.
import "combat.flex";

global wave_table=0;
global pcm=0;
global voices=0;
global head_voice=0;
global mix_seed_audio=78521;
global rpm_phase=0;
global rpm=0;
global exhaust=0;
global elapsed_samples=0;
global air=0;
global rumble=0;
global foot_timer=0;
global siren_phase=0;
global audio_enabled=0;

fn audio_init() {
    wave_table=engine_buffer(2048*8);pcm=engine_buffer(4096);
    voices=engine_buffer(12*32);
    let i=0;
    while i<2048 {put(wave_table,i,sin1(i*360000/2048));i=i+1;}
    return 1;
}
fn wave(phase) {return get(wave_table,(phase>>10)&2047);}
fn hiss() {
    mix_seed_audio=(mix_seed_audio*1103515245+12345)&2147483647;
    return (mix_seed_audio>>20)-1024;
}
fn sfx(id) {
    if !voices || !audio_enabled {return 0;}
    let v=voices+head_voice*32;head_voice=(head_voice+1)%12;
    let length=6700;
    if id==2 {length=16500;}
    if id==7 {length=7240;}
    if id==10 {length=2870;}
    if id==8 || id==9 {length=5350;}
    put(v,0,id);put(v,1,0);put(v,2,length);put(v,3,0);return 1;
}
fn one_shot(v,noise) {
    let kind=get(v,0);let t=get(v,1);let n=get(v,2);
    let value=0;
    let filter=put(v,3,(get(v,3)*5+noise*3)/8);
    if kind==1 || kind==5 {
        let decay=9000/(t/18+9);
        let snap=filter*11+noise*6+wave(t*(10600+188000/(t/12+7)))*9;
        if t<202 {snap=snap+noise*12;}
        value=snap*decay/1000+filter*14000/(t+1450);
        if kind==5 {value=value/3;}
    }else if kind==2 {
        let p=t%6615;
        if p<2090 {value=(noise+wave(p*185000))*300/(p/2+57);}
        if t>11000 && t<12130 {value=filter*5;}
    }else if kind==3 || kind==10 {
        value=(wave(t*7820)+filter)*1800/(235+t/2);
        if kind==10 {value=value/4;}
    }else if kind==4 || kind==6 {
        value=(wave(t*4230)+filter*2+noise)*1970/(190+t/2);
        if kind==6 {value=value/2;}
    }else if kind==7 {
        value=(wave(t*32900)+wave(t*41100))*4;
    }else if kind==8 || kind==9 {
        let f=82400;if kind==9 {f=109600;}
        value=(wave(t*f)+wave(t*f*2)/3)*4;
    }
    t=t+1;put(v,1,t);
    if t>=n {put(v,0,0);}
    return value*(n-t)/n;
}
fn audio_block(count) {
    if count<1 || count>2048 || !audio_enabled || !pcm {return 0;}
    let speed=0;let motor=0;let drift=0;let gear=0;let siren=0;
    if car_id {
        speed=abs1(get(car_id,SPEED));drift=abs1(get(car_id,DRIFT));
        gear=min2(4,speed/8600);
        motor=2900+speed*8/(gear+3)+gear*280;
        if held(87) || held(83) {motor=motor+1020;}
        siren=get(car_id,SIREN)*3;
    }
    if heat && get(patrol,DRIVER)==3 {
        let distance=length2(get(patrol,VX)-px,get(patrol,VZ)-pz);
        siren=clamp(4-distance/19500,0,4);
    }
    let i=0;
    while i<count {
        let n=hiss();
        air=(air*29+n*3)/32;rumble=(rumble*11+air*5)/16;
        let sample=air/2+rumble;
        if motor {
            rpm=toward(rpm,motor,2);rpm_phase=(rpm_phase+rpm)&2097151;
            let source=wave(rpm_phase)+wave(rpm_phase*2)/2+wave(rpm_phase*3)/4+wave(rpm_phase*5)/9;
            exhaust=(exhaust*12+4*(source+rumble))/16;
            sample=sample+exhaust*(2360+speed/13)/1000+air*speed/8400;
            if drift>1000 {sample=sample+wave(elapsed_samples*84500+air*238)*min2(3200,drift)/1100;}
        }
        if siren {
            siren_phase=(siren_phase+69200+wave(elapsed_samples*92)*19)&2097151;
            sample=sample+wave(siren_phase)*siren/2;
        }
        let v=voices;
        while v<voices+384 {
            if get(v,0) {sample=sample+one_shot(v,n);}
            v=v+32;
        }
        elapsed_samples=elapsed_samples+1;
        sample=clamp(sample,-30200,30200);
        store8(pcm+2*i,sample);store8(pcm+2*i+1,sample>>8);i=i+1;
    }
    return pcm;
}
fn footfall() {
    if !car_id && walk_speed>1800 && !jump_speed {
        foot_timer=foot_timer-10;
        if foot_timer<=0 {sfx(10);foot_timer=364;if walk_speed>5000 {foot_timer=235;}}
    }else {foot_timer=0;}
    return 1;
}
