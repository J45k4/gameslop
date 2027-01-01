// Linux host driver. The release compiler only bootstraps the locked compiler.
import "scripts/lib/host.flex";
import "libs/crypto/base64.flex";
import "../launcher/upstream.flex";

fn prepare() {
    h_mkdir("build");
    let paths=h_args("compiler","lib","libs","platform","scripts","vm");
    h_add(paths,"keys");h_add(paths,"tests/monolith");
    let sdk=checkout(".","J45k4","flexscript",paths);
    let seed=h_getenv("FLEXSCRIPT_COMPILER");if !seed {seed="flexscript";}
    let rev=h_read("flexscript.lock");
    if !h_exists("build/compiler.lock") || !h_equal(h_read("build/compiler.lock"),rev) || !h_exists("build/flex") {
        h_setenv("FLEXSCRIPT_LIB",h_absolute(h_join(sdk,"libs")));
        h_compile(seed,h_join(sdk,"compiler/main.flex"),"build/flex");
        h_save("build/compiler.lock",rev);
    }
    let stage=h_join("build",h_cat("wasm-",h_trim(rev)));
    if !h_exists(h_join(stage,"ready")) {
        h_mkdir(stage);
        h_ok(h_args("cp","-aL",h_join(sdk,"lib"),h_join(sdk,"libs"),stage,0));
        h_ok(h_args("cp","-aL",h_join(sdk,"platform/wasm/."),stage,0,0));
        h_save(h_join(stage,"ready"),rev);
    }
    h_setenv("FLEXSCRIPT_LIB",h_absolute(h_join(stage,"libs")));
    return sdk;
}
fn bundle_data(mime,p,n) {
    let count=crypto_base64_size(n);let dst=h_take(count+1);
    h_assert(crypto_base64(p,n,dst,count)==count,"asset encoding failed");
    store8(dst+count,0);return h_cat3(h_cat("data:",mime),";base64,",dst);
}
fn bundle_file(mime,path) {
    let p=h_read(path);return bundle_data(mime,p,h_file_size);
}
fn inline_module(src,path,body) {
    return h_replace(src,path,bundle_data("text/javascript",body,h_len(body)));
}
fn material_names() {
    let names=h_args("sky","road","aggregate","slabs","grout","grass");
    h_add(names,"blocks");h_add(names,"shops");h_add(names,"rock");h_add(names,"clouds");
    h_add(names,"landmarks");h_add(names,"outfits");h_add(names,"heads");return names;
}
// CPU emulation of the full GPU shadow pass can block input for seconds.
// Let ENGINE_AUTO try the next backend on emulated adapters. Adapt only
// the browser bindings copied into the output, never the SDK checkout.
fn filter_emulators(dir) {
    let path=h_join(dir,"webgl.js");let gl=h_read(path);
    let before="    const hdr = !!gl.getExtension";
    h_assert(h_has(gl,before),"check WebGL adapter detection after SDK upgrade");
    let filter="    const info = gl.getExtension('WEBGL_debug_renderer_info')\n";
    filter=h_cat(filter,"    if (info && /SwiftShader|llvmpipe|lavapipe/i.test(gl.getParameter(info.UNMASKED_RENDERER_WEBGL))) throw Error('Emulated WebGL')\n");
    h_save(path,h_replace(gl,before,h_cat(filter,before)));
    path=h_join(dir,"webgpu.js");let gpu=h_read(path);
    before="    const candidate = options.rayTracing";
    h_assert(h_has(gpu,before) && h_has(gpu,"const software ="),"check WebGPU adapter detection after SDK upgrade");
    filter="    if (software) { device.destroy(); throw Error('Emulated WebGPU') }\n";
    h_save(path,h_replace(gpu,before,h_cat(filter,before)));
    return 1;
}
// Assemble an offline edition with the same Wasm, texture maps and SDK
// adapters as the Pages build. It works with file:// and in airplane mode.
fn standalone(page,dir) {
    let host=h_read(h_join(dir,"web.js"));
    let files=h_args("webgl.js","web-fps.js","passes.js",0,0,0);let i=0;
    while i<h_count(files) {
        let f=h_at(files,i);
        host=inline_module(host,h_cat("./",f),h_read(h_join(dir,f)));i=i+1;
    }
    let rays=h_replace(h_read(h_join(dir,"web-rays.js")),"./rays.wgsl",bundle_file("text/plain",h_join(dir,"rays.wgsl")));
    let gpu=inline_module(h_read(h_join(dir,"webgpu.js")),"./web-rays.js",rays);
    host=inline_module(host,"./webgpu.js",gpu);
    page=inline_module(page,"./web.js",host);
    page=inline_module(page,"./wasm-host.js",h_read(h_join(dir,"wasm-host.js")));
    page=h_replace(page,"./game.wasm",bundle_file("application/wasm",h_join(dir,"game.wasm")));
    let names=material_names();i=0;
    while i<h_count(names) {
        let path=h_cat3("assets/",h_at(names,i),".webp");
        page=h_replace(page,path,bundle_file("image/webp",path));i=i+1;
    }
    page=h_replace(page,"./assets/title.svg",bundle_file("image/svg+xml","assets/title.svg"));
    page=h_replace(page,"href=\"../\"","href=\"https://j45k4.github.io/gameslop/\"");
    h_save("build/Setaworld.html",page);
    h_print(1,"Wrote build/Setaworld.html\n");return 0;
}
fn tests(sdk) {
    h_ok(h_args("build/flex","--target","wasm32","tests/game.flex","-o","build/test.wasm"));
    h_save("build/test.json","{\"module\":\"build/test.wasm\"}");
    let out=h_out(h_ok(h_args("bun",h_join(sdk,"scripts/wasm-runner.js"),"build/test.json",0,0,0)));
    h_assert(h_has(out,"\"valid\":true") && h_has(out,"\"result\":\"0\"") &&
        h_has(out,"Setaworld gameplay passed"),out);
    h_print(1,"Setaworld gameplay passed\n");return 0;
}
fn main(argc,argv) {
    h_environment(argc,argv);h_timeout=180000;
    let mode="offline";if argc>1 {mode=load64(argv+8);}
    let test=h_equal(mode,"web-test");
    let offline=h_equal(mode,"offline");
    let cover=h_equal(mode,"cover");
    h_assert(argc<=2 && (test || offline || cover || h_equal(mode,"web")),"usage: build/make [web|web-test|offline|cover]");
    let sdk=prepare();let dir="build/web";
    let entry="main.flex";
    if cover {dir="build/cover";entry="tools/cover.flex";}
    h_mkdir(dir);
    h_ok(h_args("build/flex","--target","wasm32",entry,"-o",h_join(dir,"game.wasm")));
    h_ok(h_args("cp","-R","assets",dir,0,0));
    let files=h_args("cp",h_join(sdk,"platform/wasm-host.js"),0,0,0,0);
    let adapters=h_args("web.js","webgl.js","webgpu.js","web-fps.js","web-rays.js","rays.wgsl");
    h_add(adapters,"passes.js");let i=0;
    while i<h_count(adapters) {
        h_add(files,h_join(h_join(sdk,"libs/engine"),h_at(adapters,i)));i=i+1;
    }
    h_add(files,dir);h_ok(files);filter_emulators(dir);
    let page=h_read("web/index.html");let names=material_names();let urls=h_buffer();i=0;
    while i<h_count(names) {
        if i {h_text(urls,",");}
        h_text(urls,h_cat3("\"assets/",h_at(names,i),".webp\""));i=i+1;
    }
    page=h_replace(page,"/* material URLs */",h_data(urls));
    if cover {
        page=h_replace(page,"game.frame(","game.cover_frame(");
        page=h_replace(page,"game.overlay()","");
        page=h_replace(page,"</style>","main{width:100%;height:100%;aspect-ratio:auto}</style>");
    }
    h_save(h_join(dir,"index.html"),page);
    if test {tests(sdk);}
    if offline {standalone(page,dir);}
    h_print(1,h_cat3("Built ",dir,"/index.html\n"));return 0;
}
