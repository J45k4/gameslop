// Optional offline packer. Run from build with the original 1K JPG maps
// and 1K Radiance panorama in tex/. See surfaces.md for the source files.
import "engine";
import "assets/hdri.flex";
import "image/resize.flex";
import "crypto/base64.flex";

global pack_context=0;
global pack_file=0;
fn pack_input(name,channel) {
    let path=h_cat3("tex/",name,h_cat3("_",channel,"_1k.jpg"));
    let data=h_read(path);let im=image_decode(pack_context,data,h_file_size);
    h_assert(im && image_width(im)==1024 && image_height(im)==1024,path);
    return im;
}
fn pack_jpeg(id,im,quality) {
    let jpg=image_encode_jpeg(pack_context,im,quality);
    h_assert(jpg,image_error(pack_context));
    let n=image_blob_size(jpg);let size=crypto_base64_size(n);let s=h_take(size);
    h_assert(crypto_base64(image_blob_data(jpg),n,s,size)==size,"base64");
    h_print(pack_file,h_cat3("    if id==",h_int(id)," {return \""));
    h_write(pack_file,s,size);h_print(pack_file,"\";}\n");
    image_blob_free(jpg);image_free(im);return 1;
}
fn pack_rgb(p,r,g,b) {
    store8(p,render__limit(r,0,255));store8(p+1,render__limit(g,0,255));
    store8(p+2,render__limit(b,0,255));store8(p+3,255);return 1;
}
fn pack_set(id,name) {
    let base=pack_input(name,"diff");let norm=pack_input(name,"nor_gl");let arm=pack_input(name,"arm");
    let i=0;
    while i<1024*1024 {
        let p=image_pixels(base)+4*i;let f=image_pixels(arm)+4*i;
        let l=im_luma(p);
        if !id {
            // Neutral cement with darker, smoother worn patches. The
            // different fields tint it and provide their own joint layout.
            let v=render__limit((l-68)*13/10+132,28,234);
            pack_rgb(p,v+3,v+1,v-2);
            pack_rgb(f,load8(f),load8(f+1)-53+(l-68)*2,255);
        }else if id==3 {
            // Keep the mill scale and scuffs underneath the paint colour.
            let v=(l-73)*5/4+213;
            pack_rgb(p,v+4,v,v-6);
            pack_rgb(f,load8(f),load8(f+1)+28,load8(f+2));
        }else {
            pack_rgb(p,load8(p)+23,load8(p+1)+24,load8(p+2)+26);
        }
        i=i+1;
    }
    if !id {pack_jpeg(id,base,91);}
    else {pack_jpeg(id,image_resize(pack_context,base,512,512),90);}
    pack_jpeg(id+1,image_resize(pack_context,norm,512,512),94);
    pack_jpeg(id+2,image_resize(pack_context,arm,512,512),89);
    return 1;
}
fn pack_sky() {
    let src=asset_hdr_read("tex/kloppenheim_03_puresky_1k.hdr");
    h_assert(asset_hdr_width(src)==1024 && asset_hdr_height(src)==512,"sky panorama");
    // Match the native probe footprint. Square-root coding preserves
    // energy above diffuse white. Only the upper hemisphere is visible.
    let im=image_create(pack_context,512,128,0);let i=0;
    while i<512*128 {
        let p=asset_hdr_pixel(src,(i%512)*2,(i/512)*2);let k=0;
        while k<3 {
            let avg=(load64(p)+load64(p+24)+load64(p+24576)+load64(p+24600))/4;
            store8(image_pixels(im)+i*4+k,fixed3_root(en_min(avg,1040400)/16));
            k=k+1;p=p+8;
        }
        i=i+1;
    }
    asset_hdr_free(src);return pack_jpeg(9,im,98);
}
fn main(argc,argv) {
    h_environment(argc,argv);pack_context=image_context();
    pack_file=syscall(2,"../surface-data.flex",0x80241,420,0,0,0);
    h_assert(pack_file>=0 && pack_context,"packer");
    h_print(pack_file,"// Generated with tools/pack-surfaces.flex. CC0 sources in surfaces.md\nfn qmat_data(id) {\n");
    pack_set(0,"concrete_floor_damaged_01");pack_set(3,"metal_plate_02");
    pack_set(6,"wood_planks");pack_sky();
    h_print(pack_file,"    return 0;\n}\n");syscall(3,pack_file,0,0,0,0,0);
    return 0;
}
