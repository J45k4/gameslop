// The engine uses the small HDR panorama for image-based lighting.
// Its higher-resolution cloud layer is a distant curved surface. Keep
// the horizon below the waterline in all playable camera positions.
import "coast.flex";
global clouds=0;
global near_shore=0;
global far_shore=0;
global hill_cache=0;

fn cloud_vertex(a,b) {
    let v=b*93000/20;let h=90000-v;
    let r=cos1(h)*1480;
    let u=a*360000/84-180000;
    return vertex(cos1(u)*r/1000,sin1(h)*1480,sin1(u)*r/1000,0,-1000,0,a*1000/84,b*1000/20);
}
fn cloud_layer() {
    if !get(materials,9) {return 1;}
    start_mesh();let a=0;
    while a<84 {
        let b=0;
        while b<20 {
            cloud_vertex(a,b);cloud_vertex(a,b+1);cloud_vertex(a+1,b+1);
            cloud_vertex(a,b);cloud_vertex(a+1,b+1);cloud_vertex(a+1,b);b=b+1;
        }
        a=a+1;
    }
    let sky=engine_pbr(world,0xf2f9ff,0,1000,0,1085,get(materials,9));
    clouds=flags(place_mesh(0,sky,0,0,0),ENGINE_NO_SHADOW|ENGINE_NO_COLLISION);
    return clouds;
}
fn ridge_point(i,j,layer) {
    let key=hill_cache+(i*10+j)*24;
    let a= -185000+i*715;
    let distance=682000+layer*110000+j*13400;
    let shore=sin1(a*6)*14+cos1(a*14)*11+sin1(a*19)*4;
    let ridges=sin1(a*34+j*13500)*3+sin1(5*a+layer*15300)*4;
    let top=41900+layer*50700+shore+ridges;
    if a< -51000 || a>11000 {top=top*75/100;}
    if a< -70000 && a> -108000 {distance=distance+102000;}
    if a>42000 {top=top*clamp((79000-a)/37,0,1000)/1000;}
    let y=top*(j*19-j*j)/90+mix_seed(i+j*173,layer)%4300-6640;
    let d=distance+sin1(7*a)*13700/1000+mix_seed(i*3,j*7)%3760;
    return en_vec(key,sin1(a)*d/1000,y,-cos1(a)*d/1000);
}
fn ridge_tile(a,b,c,d,i,j) {
    let u=i*160;let v=j*115;
    return uv_quad(get(a,0),get(a,1),get(a,2),get(b,0),get(b,1),get(b,2),
        get(c,0),get(c,1),get(c,2),get(d,0),get(d,1),get(d,2),u,v+115,u+160,v);
}
fn hills() {
    hill_cache=engine_buffer(371*10*24);
    near_shore=group(0,-82000,0,-58000);
    far_shore=group(0,-82000,0,-58000);visible(far_shore,0);
    let layer=0;
    while layer<2 {
        let i=0;
        while i<=370 {
            let j=0;
            while j<10 {ridge_point(i,j,layer);j=j+1;}
            i=i+1;
        }
        let row=0;
        while row<2 {
            start_mesh();i=0;
            while i<370 {
                let j=0;let last=3;
                if row {j=3;last=9;}
                while j<last {
                    let p=hill_cache+(i*10+j)*24;
                    ridge_tile(p+24,p,p+240,p+264,i,j);j=j+1;
                }
                i=i+1;
            }
            let tint=0xb3cad5;if layer {tint=0xbcd8ed;}
            if row {tint=0x97bbaa;if layer {tint=0xb5cfe3;}}
            let m=engine_pbr(world,tint,0,894,0,440+layer*305,get(materials,8));
            m=engine_wrap(world,m,ENGINE_REPEAT,ENGINE_REPEAT);
            flags(place_mesh(near_shore,m,0,0,0),ENGINE_NO_SHADOW);row=row+1;
        }
        start_mesh();i=0;
        while i<370 {
            let p=hill_cache+i*240;
            ridge_tile(p+216,p,p+1200,p+1416,i,0);i=i+5;
        }
        flags(place_mesh(far_shore,mat(0x779096,0,850),0,0,0),ENGINE_NO_SHADOW);
        layer=layer+1;
    }
    engine_buffer_free(hill_cache,371*10*24);hill_cache=0;
    return cloud_layer();
}
