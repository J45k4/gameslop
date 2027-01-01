// Photographed materials are embedded so standalone builds and map
// changes work offline. Texture handles belong to one retained scene.
import "engine";
import "image/codecs.flex";
import "crypto/base64.flex";
import "surface-data.flex";

global qmat_paint=0;
global qmat_normal=0;
global qmat_orm=0;

fn qmat_image(id) {
    let src=qmat_data(id);let n=h_len(src);let capacity=n/4*3;
    let data=engine_buffer(capacity);if !data {return 0;}
    let bytes=crypto_unbase64(src,n,data,capacity);
    let ctx=image_context_scalar();let im=0;
    if ctx && bytes>0 {im=image_decode(ctx,data,bytes);}
    image_context_free(ctx);engine_buffer_free(data,capacity);
    if !im {return 0;}
    let w=512;let h=512;
    if !id {w=1024;h=1024;}else if id==9 {h=128;}
    if image_width(im)!=w || image_height(im)!=h {image_free(im);return 0;}
    return im;
}
fn qmat_upload(e,im) {
    if !im {return 0;}
    let t=engine_texture(e,image_pixels(im),image_width(im),image_height(im));
    image_free(im);return t;
}
fn qmat_tex(e,id) {return qmat_upload(e,qmat_image(id));}
fn qmat_init(e) {
    qmat_paint=qmat_tex(e,3);qmat_normal=qmat_tex(e,4);qmat_orm=qmat_tex(e,5);
    return qmat_paint && qmat_normal && qmat_orm;
}
fn qmat_steel(e,colour,metal,rough,coat,emission) {
    let m=engine_pbr(e,colour,metal,rough,coat,emission,qmat_paint);
    return engine_maps(e,m,qmat_normal,qmat_orm);
}
fn qmat_wood(e) {
    let m=engine_pbr(e,0xfff7f0,0,925,0,0,qmat_tex(e,6));
    return engine_maps(e,m,qmat_tex(e,7),qmat_tex(e,8));
}
// Recessed expansion joints cut through the aggregate. Darken their
// edges and pick out the chamfer in the normal map at half resolution.
fn qmat_floor(e,colour,rough,cols,rows) {
    let base=qmat_image(0);let norm=qmat_image(1);
    if !base || !norm {image_free(base);image_free(norm);return 0;}
    let pitch=1024/cols;let depth=1024/rows;
    let i=0;
    while i<1024*1024 {
        let u=i%1024%pitch;let v=i/1024%depth;
        let edge=en_min(en_min(u,pitch-1-u),en_min(v,depth-1-v));
        if edge<12 {
            let p=image_pixels(base)+i*4;
            let loss=(12-edge)*2;
            if edge<2 {loss=104;}else if edge==2 {loss= -14;}
            let k=0;
            while k<3 {
                store8(p+k,render__limit(load8(p+k)*(160-loss)/160,0,255));k=k+1;
            }
            if edge<4 && !(i%2) && !(i/1024%2) {
                let n=image_pixels(norm)+(i/2048*512+i%1024/2)*4;
                if u<4 || u>=pitch-4 {store8(n,63+130*(u>=pitch-4));}
                if v<4 || v>=depth-4 {store8(n+1,63+130*(v>=depth-4));}
            }
        }
        i=i+1;
    }
    let m=engine_pbr(e,colour,20,rough,20,0,qmat_upload(e,base));
    return engine_maps(e,m,qmat_upload(e,norm),qmat_tex(e,2));
}
fn qmat_day(e) {
    let sky=qmat_image(9);if !sky {return 0;}
    let bytes=512*256*24;let data=engine_buffer(bytes);
    if !data {image_free(sky);return 0;}
    let i=0;
    while i<512*256 {
        let p=data+i*24;
        if i<512*128 {
            let t=image_pixels(sky)+i*4;
            let r=load8(t);let g=load8(t+1);let b=load8(t+2);
            // The directional light supplies the sun disk. Limit its
            // residual in the probe, keeping the soft sky reflection.
            en_vec(p,en_min(900000,r*r*12),en_min(900000,g*g*13),en_min(900000,b*b*15));
        }else {
            let t=render__limit(i/512-128,0,18);
            en_vec(p,22000-730*t,24500-830*t,28400-1050*t);
        }
        i=i+1;
    }
    image_free(sky);
    let ok=engine_environment(e,data,512,256);engine_buffer_free(data,bytes);
    return ok && engine_sky(e,132000,0,2070);
}
