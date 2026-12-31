// Build the public mission from a pinned sparse checkout. The upstream browser
// host consumes gzip-compressed assets and a single embedded Wasm module.
import "scripts/lib/json.flex";
import "libs/crypto/base64.flex";
import "../launcher/upstream.flex";
import "web/pack.flex";

fn prepare_sdk(sdk,source) {
    // Upstream imports both "engine" and ../flexscript/libs/game.flex.
    // Stage both against one Wasm overlay, keeping both checkouts read-only.
    h_remove("build/wasm");h_mkdir("build/wasm/flexscript");
    h_ok(h_args("cp","-R",h_join(source,"game"),"build/wasm",0,0));
    h_ok(h_args("cp","-aL",h_join(sdk,"lib"),h_join(sdk,"libs"),"build/wasm/flexscript",0));
    h_ok(h_args("cp","-aL",h_join(sdk,"platform/wasm/."),"build/wasm/flexscript",0,0));
    h_setenv("FLEXSCRIPT_LIB",h_absolute("build/wasm/flexscript/libs"));
    return 0;
}
fn test_web(sdk,source) {
    h_ok(h_args("build/flex","--target","wasm32","tests/web.flex","-o","build/test.wasm"));
    let files=j_object();let meshes=h_args("spire.mesh","squad.mesh","lander.mesh",0,0,0);
    let i=0;
    while i<h_count(meshes) {
        let path=h_join("assets",h_at(meshes,i));
        let bytes=h_read(h_join(source,path));h_assert(h_file_size>=256,path);
        let header=j_array();let n=0;
        while n<256 {j_push(header,j_int(load8(bytes+n)));n=n+1;}
        j_set(files,path,header);i=i+1;
    }
    let config=j_object();j_set(config,"module",j_string("build/test.wasm"));j_set(config,"files",files);
    h_save("build/test.json",j_dump(config));
    let runner=h_join(sdk,"scripts/wasm-runner.js");
    let report=h_out(h_ok(h_args("bun",runner,"build/test.json",0,0,0)));
    h_assert(h_has(report,"\"valid\":true") && h_has(report,"\"result\":\"0\""),report);
    h_print(1,"Holy War mission tests passed in WebAssembly\n");
    return 0;
}
fn main(argc,argv) {
    h_environment(argc,argv);h_timeout=180000;
    h_assert(argc==2 && (h_equal(load64(argv+8),"web") || h_equal(load64(argv+8),"web-test")),
        "usage: build/make web|web-test");
    h_mkdir("build");
    let source=checkout(".","J45k4","holywar",h_args("game","assets",0,0,0,0));
    let sdk=browser_sdk();
    prepare_sdk(sdk,source);
    h_ok(h_args("build/flex","--target","wasm32","build/wasm/game/web.flex","-o","build/game.wasm"));
    if h_equal(load64(argv+8),"web-test") {test_web(sdk,source);}
    h_remove("build/wasm");
    h_remove("build/web");h_mkdir("build/web");
    h_ok(h_args("cp","-R","assets","build/web",0,0));
    pack_page(sdk,source);
    h_print(1,"Built Holy War in build/web/index.html\n");
    return 0;
}
