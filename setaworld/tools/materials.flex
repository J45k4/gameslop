// Prepare the small, offline material library. See assets/README.md for sources.
import "scripts/lib/host.flex";
import "libs/image/io.flex";
import "libs/image/resize.flex";
import "libs/assets/hdri.flex";
import "libs/math/fixed3.flex";

global ctx=0;
fn save_map(i,name,quality) {
    let path=h_cat3("assets/",name,".webp");
    h_assert(image_save(ctx,i,path,quality),image_error(ctx));
    h_print(1,h_cat(path,"\n"));image_free(i);return 1;
}
fn pack_map(src,name,size,q) {
    let i=image_load_raw(ctx,h_cat("build/source/",src));h_assert(i,image_error(ctx));
    if size && image_width(i)>size {
        let r=image_resize(ctx,i,size,size);h_assert(r,image_error(ctx));image_free(i);i=r;
    }
    return save_map(i,name,q);
}
// The engine stores its reflection probe as square-root linear RGB.
// Keep highlights up to 32.0 while packing the environment in 8 bits.
fn pack_sky(file) {
    let hdr=asset_hdr_read(file);
    h_assert(asset_hdr_width(hdr)==1024 && asset_hdr_height(hdr)==512,"expected a 1K equirectangular sky");
    let i=image_create(ctx,512,256,255);h_assert(i,image_error(ctx));
    let brightest=0;let sx=0;let sy=0;let y=0;
    while y<256 {
        let x=0;
        while x<512 {
            let p=asset_hdr_pixel(hdr,x*2,y*2);
            let d=image_pixels(i)+image_stride(i)*y+x*4;
            let c=0;
            while c<3 {
                let v=(load64(p)+load64(p+24)+load64(p+24576)+load64(p+24600))/4;
                if c==1 && v>brightest {brightest=v;sx=x;sy=y;}
                let n=fixed3_root(v*65025/2097152);
                if n>255 {n=255;}
                store8(d+c,n);p=p+8;c=c+1;
            }
            store8(d+3,255);x=x+1;
        }
        y=y+1;
    }
    h_print(1,h_cat3("Key at ",h_int(sx),h_cat3(", ",h_int(sy),"\n")));
    asset_hdr_free(hdr);return save_map(i,"sky",0);
}
// Keep cloud edges sharper than the small, prefiltered reflection probe.
fn pack_clouds() {
    let hdr=asset_hdr_read("build/source/kloofendal_2k.hdr");
    h_assert(asset_hdr_width(hdr)==2048 && asset_hdr_height(hdr)==1024,"expected 2K clouds");
    let i=image_create(ctx,2048,532,255);h_assert(i,image_error(ctx));
    let y=0;
    while y<532 {
        let x=0;
        while x<2048 {
            let p=asset_hdr_pixel(hdr,x,y);let dst=image_pixels(i)+image_stride(i)*y+x*4;
            let c=0;
            while c<3 {
                let v=load64(p+c*8);
                let n=fixed3_root(v*65025/(58300+v/2));
                if n>255 {n=255;}
                store8(dst+c,n);c=c+1;
            }
            store8(dst+3,255);x=x+1;
        }
        y=y+1;
    }
    asset_hdr_free(hdr);return save_map(i,"clouds",91);
}
fn pack_design() {
    pack_map("landmarks.png","landmarks",0,89);
    pack_map("outfits.png","outfits",768,89);
    pack_map("heads.png","heads",768,88);
    return 0;
}
fn main(argc,argv) {
    h_environment(argc,argv);ctx=image_context_scalar();
    if argc==3 && h_equal(load64(argv+8),"--sky") {return 1-pack_sky(load64(argv+16));}
    if argc==2 && h_equal(load64(argv+8),"--design") {return pack_design();}
    if argc==4 && h_equal(load64(argv+8),"--still") {
        let frame=image_load(ctx,load64(argv+16));h_assert(frame,image_error(ctx));
        h_assert(image_save(ctx,frame,load64(argv+24),90),image_error(ctx));
        image_free(frame);image_context_free(ctx);return 0;
    }
    if argc==2 {
        let i=image_load(ctx,load64(argv+8));h_assert(i,image_error(ctx));
        return 1-save_map(i,"cover",91);
    }
    h_assert(argc==1,"usage: materials [cover.png|--sky input.hdr|--design|--still frame.png output.webp]");
    pack_sky("build/source/kloofendal_48d_partly_cloudy_puresky.hdr");
    pack_clouds();
    pack_map("seaside_rock.jpg","rock",512,83);
    pack_map("blocks.png","blocks",0,91);
    pack_map("shops.png","shops",0,91);
    pack_map("asphalt_02-diff.jpg","road",768,84);
    pack_map("asphalt_02-nor_gl.jpg","aggregate",512,82);
    pack_map("floor_pavement-diff.jpg","slabs",768,84);
    pack_map("floor_pavement-nor_gl.jpg","grout",512,80);
    pack_map("leafy_grass-diff.jpg","grass",512,82);
    pack_design();image_context_free(ctx);return 0;
}
