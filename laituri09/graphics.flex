// The same indices drive the menu, keyboard shortcuts and saved preferences.
import "engine";

global QV_QUALITY=0;
global QV_SIZE=1;
global QV_SHADOW=2;
global QV_LIGHT=3;
global QV_CAP=4;
global QV_FULL=5;
global QV_METERS=6;
global QV_ROWS=7;
global qv_data=0;
global qv_override= -1;
global q_frame_w=1280;
global q_frame_h=720;

fn qv_choices(row) {
    if row==QV_CAP {return 6;}
    if row==QV_SIZE || row==QV_SHADOW || row==QV_LIGHT {return 4;}
    return 2;
}
fn qv_get(row) {
    if row==QV_QUALITY && qv_override>=0 {return qv_override;}
    return load8(qv_data+4+row);
}
fn qv_put(row,value) {
    if row==QV_QUALITY {qv_override= -1;}
    store8(qv_data+4+row,value);return 1;
}
fn qv_defaults() {
    if !qv_data {qv_data=h_take(4+QV_ROWS);}
    h_copy(qv_data,"L09A",4);
    qv_put(QV_QUALITY,0);qv_put(QV_SIZE,1);qv_put(QV_SHADOW,3);
    qv_put(QV_LIGHT,1);qv_put(QV_CAP,3);qv_put(QV_FULL,0);qv_put(QV_METERS,1);
    return 1;
}
fn qv_decode(p,n) {
    if n!=4+QV_ROWS || !h_bytes(p,"L09A",4) {return 0;}
    let i=0;
    while i<QV_ROWS {
        if load8(p+4+i)>=qv_choices(i) {return 0;}
        i=i+1;
    }
    h_copy(qv_data,p,n);return 1;
}
fn qv_height(index) {return 540+180*index;}
fn qv_shadow_size(index) {if !index {return 0;}return 256<<index;}
fn qv_exposure(index) {return 750+250*index;}
fn qv_fps(index) {
    if !index {return 60;}if index==1 {return 120;}if index==2 {return 144;}
    if index==3 {return 165;}if index==4 {return 240;}return 0;
}
// Only scale the camera's backing image. Never spend the pixel budget
// on supersampling a small window or changing the aspect ratio.
fn qv_fit(w,h) {
    let height=qv_height(qv_get(QV_SIZE));let pixels=height*height*16/9;
    let scale=100000;
    if w*h>pixels {scale=fixed3_root(pixels*10000000000/(w*h));}
    scale=en_min(scale,8192*100000/en_max(w,h));
    q_frame_w=en_max(1,(w*scale+50000)/100000);
    q_frame_h=en_max(1,(h*scale+50000)/100000);
    q_frame_w=en_min(q_frame_w,64*q_frame_h);q_frame_h=en_min(q_frame_h,64*q_frame_w);
    return 1;
}
