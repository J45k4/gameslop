// Profiles for the patrol's soft equipment, with the same local centres
// and outer dimensions as the articulated parts used by the shot tests.
import "engine";

global QC_SLEEVE=1;
global QC_JACKET=2;
global QC_SHELL=3;
global QC_ROUND=4;
global QC_PAD=5;
global QC_BARREL=6;

fn qc_height(k) {
    if !k {return -500;}if k==8 {return 500;}
    if k==1 {return -437;}if k==7 {return 437;}
    return (k-4)*155;
}
fn qc_width(style,k) {
    if !k || k==8 {return 0;}
    if style==QC_SHELL {
        if k<=2 {return 990;}
        if k==3 {return 1000;}if k==4 {return 961;}
        if k==5 {return 842;}if k==6 {return 644;}return 394;
    }
    if style==QC_JACKET {
        if k==1 {return 681;}if k==2 {return 803;}if k==3 {return 781;}
        if k==4 {return 912;}if k==7 {return 817;}return 1000;
    }
    if style==QC_SLEEVE {
        if k==1 {return 705;}if k==2 {return 854;}if k==3 {return 813;}
        if k==4 {return 934;}if k==5 {return 1000;}
        if k==6 {return 962;}return 738;
    }
    let m=render__abs(k-4);
    if !m {return 1000;}
    if style==QC_PAD {if m==3 {return 845;}return 987;}
    if m==3 {return 485;}if m==2 {return 784;}return 951;
}
// Join elliptical sections. The tangent in height gives a smooth normal
// across the shoulder, crown or cuff. Keep the UV seam at the back.
fn qc_shell(e,style,w,h,d,segments) {
    let step=1;if segments==8 {step=2;}
    let bytes=8*segments*192/step;let v=engine_buffer(bytes);if !v {return 0;}
    let n=0;let k=0;
    while k<8 {
        let j=0;
        while j<segments*6 {
            let t=j%6;let i=j/6+(t==1 || t==2 || t==5);
            let row=k+step*(t==1 || t==4 || t==5);
            if (k || t>=3) && (k+step<8 || t<3) {
                let angle=90000+i*360000/segments;
                let c=fixed3_cos(angle);let s=fixed3_sin(angle);
                let radius=qc_width(style,row);let y=qc_height(row)*h/1000;
                let nx=0;let nz=0;let ny=2000*(row==8)-1000;
                if radius {
                    let dy=qc_height(row+1)-qc_height(row-1);
                    let dr=qc_width(style,row+1)-qc_width(style,row-1);
                    nx=c/w;nz=s/d;ny= -500000*dr/(dy*h);
                    let len=en_max(1,fixed3_root(nx*nx+ny*ny+nz*nz));
                    nx=1000*nx/len;ny=1000*ny/len;nz=1000*nz/len;
                    if style==QC_SLEEVE {
                        let fold=fixed3_sin(3*angle+row*85000);
                        y=y+fold*h/42000000;radius=radius+fold/24000;
                    }
                }
                n=engine_vertex(v,n,w*radius*c/2000000000,y,d*radius*s/2000000000,
                                nx,ny,nz,i*1000/segments,row*125);
            }
            j=j+1;
        }
        k=k+step;
    }
    let id=engine_mesh(e,v,n);engine_buffer_free(v,bytes);return id;
}
fn qc_profile(e,style,w,h,d) {
    if style==QC_BARREL {return engine_drum(e,w/2,d,h,2,12);}
    let sides=12;if w>240 || h>300 {sides=16;}
    if style==QC_SHELL {sides=24;}
    let mesh=qc_shell(e,style,w,h,d,sides);
    let coarse=qc_shell(e,style,w,h,d,8);
    if mesh && coarse {engine_lod(e,mesh,coarse,38);}
    return mesh;
}

// Smoked wraparound goggles. The lower edge is dark, leaving a narrow
// reflective band over the eyes that takes the local team's colour.
fn qc_goggles(e) {
    let data=engine_buffer(128*32*4);if !data {return 0;}
    let i=0;
    while i<128*32 {
        let x=i%128;let y=i/128;let edge=render__abs(x-64);
        let line=y+edge*edge/150;let tone=46+3*y;
        if line>15 && line<25 {tone=234-(line-16)*12;}
        if edge<3 && y<12-edge*2 || y<4 || y>27 {tone=19;}
        let p=data+i*4;store8(p,tone);store8(p+1,tone);store8(p+2,tone);store8(p+3,255);
        i=i+1;
    }
    let t=engine_texture(e,data,128,32);engine_buffer_free(data,128*32*4);
    return t;
}

// Painted helmet shells and pads. Sections at the rear carry narrow
// reflective strips, the lower rim collects scratches and dust.
fn qc_finish(e) {
    let data=engine_buffer(256*128*4);if !data {return 0;}
    let i=0;
    while i<256*128 {
        let x=i%256;let y=i/256;
        let grit=((i*8243)^(i*2377>>11))&127;
        let tone=189+grit/3+en_min(24,y/3);
        if y<24 || (y>=43 && y<47) {tone=74+grit/4;}
        if (x%128<4 || x%128>123) && y>45 && y<92 {tone=tone-48;}
        if y>=52 && y<=69 && ((x+32)%256)<64 && x%16>3 {tone=255;}
        if grit<6 && (y<36 || y%43<2) {tone=70+grit*14;}
        let p=data+i*4;store8(p,tone);store8(p+1,tone);store8(p+2,tone);store8(p+3,255);
        i=i+1;
    }
    let t=engine_texture(e,data,256,128);engine_buffer_free(data,256*128*4);return t;
}

// Twill fibres over broad, mottled panels and paired rows of stitching.
// The same fabric map is dyed for trousers, body armour and webbing.
fn qc_weave(e) {
    let data=engine_buffer(256*128*4);if !data {return 0;}
    let i=0;
    while i<256*128 {
        let x=i%256;let y=i/256;
        let a=fixed3_cos(x*7031+y*2860)+fixed3_sin(y*12800-x*4219);
        let b=fixed3_sin(x*15469+y*5625)+fixed3_cos(y*22500-x*7031);
        let fibre=((x+2*y)%5)*5+(((i*3433)^(i>>3))&15);
        let tone=180+fibre+25*(a+b/2>580000)-41*(a-b/2< -640000);
        if x%64<3 {tone=112+fibre;}
        if (x%64==4 || x%64==62) && y%5<3 {tone=240;}
        let p=data+i*4;store8(p,tone);store8(p+1,tone);store8(p+2,tone);store8(p+3,255);
        i=i+1;
    }
    let texture=engine_texture(e,data,256,128);engine_buffer_free(data,256*128*4);
    return texture;
}
