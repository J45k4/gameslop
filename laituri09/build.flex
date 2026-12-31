// Linux x86-64 build driver. Use the installed SDK only to bootstrap the
// compiler. Build the game and all tests against the same locked sources.
import "scripts/lib/host.flex";

fn sdk_git(dir,args) {
    let p=h_check(h_wait(h_spawn(args,"",dir)),0,0);
    return h_trim(h_out(p));
}
fn sdk_prepare() {
    let rev=h_trim(h_read("flexscript.lock"));
    h_assert(h_len(rev)==40 && h_equal(h_hex(h_unhex(rev),20),rev),"invalid SDK revision");
    if !h_exists("flexscript") {
        h_print(1,h_cat3("Fetching Flexscript ",rev,"\n"));
        let stage=h_trim(h_out(h_ok(h_args("mktemp","-d","build/sdk.XXXXXXXX",0,0,0))));
        sdk_git(stage,h_args("git","init","-q",0,0,0));
        let paths=h_args("git","sparse-checkout","set","compiler","lib","libs");
        h_add(paths,"platform");h_add(paths,"scripts");h_add(paths,"vm");h_add(paths,"keys");
        h_add(paths,"tests/monolith");
        sdk_git(stage,paths);
        sdk_git(stage,h_args("git","fetch","--no-tags","--depth=1","https://github.com/J45k4/flexscript.git",rev));
        sdk_git(stage,h_args("git","checkout","-q","--detach",rev,0));
        // renameat2 with RENAME_NOREPLACE keeps an existing checkout intact.
        h_assert(syscall(316,-100,stage,-100,"flexscript",1,0)==0,"cannot install the local SDK");
    }
    h_assert(h_exists("flexscript/.git") &&
        h_equal(sdk_git("flexscript",h_args("git","rev-parse","HEAD",0,0,0)),rev),
        h_cat("Existing flexscript/ left untouched. Expected revision ",rev));
    h_setenv("FLEXSCRIPT_LIB",h_absolute("flexscript/libs"));
    if !h_exists("build/flex") || !h_exists("build/sdk") || !h_equal(h_trim(h_read("build/sdk")),rev) {
        let seed=h_getenv("FLEXSCRIPT_COMPILER");if !seed {seed="flexscript";}
        h_ok(h_args(seed,"flexscript/compiler/main.flex","-o","build/flex",0,0));
        h_save("build/sdk",h_cat(rev,"\n"));
    }
    return 0;
}
fn compile_game(source,name,target) {
    let args=h_args("build/flex",0,0,0,0,0);
    let out=h_join("build",name);
    if target {
        h_add(args,"--target");h_add(args,target);
        if h_equal(target,"windows-x86_64") {out=h_cat(out,".exe");}
        else if h_equal(target,"wasm32") {out=h_cat(out,".wasm");}
        else {out=h_cat(out,".cpp");}
    }
    h_add(args,source);h_add(args,"-o");h_add(args,out);
    h_ok(args);
    return out;
}
// Keep the renderer from the previous SDK pin (Flexscript PR #6) until it
// lands upstream. Neither the native nor Wasm build edits the SDK checkout.
fn sdk_stage(web) {
    let stage=h_temp();
    h_ok(h_args("cp","-aL","flexscript/lib","flexscript/libs",stage,0));
    if web {h_ok(h_args("cp","-aL","flexscript/platform/wasm/.",stage,0,0));}
    else {h_ok(h_args("cp","-aL","flexscript/scripts","flexscript/platform","flexscript/keys",stage));}
    h_check(h_wait(h_spawn(h_args("git","apply",h_absolute("retained.patch"),0,0,0),"",stage)),0,0);
    h_setenv("FLEXSCRIPT_LIB",h_join(stage,"libs"));
    return stage;
}
fn game_web(test) {
    let stage=sdk_stage(1);
    let dir="build/web";h_remove(dir);h_mkdir(dir);
    h_ok(h_args("cp","-R","assets",dir,0,0));
    compile_game("web/main.flex","web/game","wasm32");
    if test {compile_game("tests/web.flex","test-web","wasm32");}
    h_remove(stage);
    h_save(h_join(dir,"index.html"),h_replace(h_read("web/index.html"),"<!-- room -->",h_read("web/room.html")));
    let files=h_args("cp","web/room.css","flexscript/platform/wasm-host.js",0,0,0);
    let bridge=h_args("web.js","webgl.js","webgpu.js","web-fps.js","web-rays.js","rays.wgsl");
    h_add(bridge,"passes.js");
    let i=0;
    while i<h_count(bridge) {
        h_add(files,h_join("flexscript/libs/engine",h_at(bridge,i)));i=i+1;
    }
    h_add(files,dir);h_ok(files);
    h_ok(h_args("cp","flexscript/libs/webrtc/web.js",h_join(dir,"webrtc.js"),0,0,0));
    // Apply the CPU driver guard to the deployed adapter only.
    h_ok(h_args("patch","--batch","--fuzz=0","--no-backup-if-mismatch",h_join(dir,"webgl.js"),"web/webgl.patch"));
    if test {
        h_save("build/wasm-test.json","{\"module\":\"build/test-web.wasm\"}");
        let report=h_out(h_ok(h_args("bun","flexscript/scripts/wasm-runner.js","build/wasm-test.json",0,0,0)));
        h_assert(h_has(report,"\"valid\":true") && h_has(report,"\"result\":\"0\"") &&
            h_has(report,"Web gameplay passed"),report);
        h_print(1,"Web gameplay passed\n");
    }
    h_print(1,"Built build/web/game.wasm\n");
    return 0;
}
fn check_program(args) {
    let p=h_wait(h_spawn(args,"","build"));
    h_print(1,h_out(p));h_print(2,h_err(p));
    h_assert(h_status(p)==0,h_cat("failed to run ",h_at(args,0)));
    return 0;
}
fn game_tests(target) {
    let names=h_args("match","versus","navigation","bots","fields","network");
    let i=0;
    while i<h_count(names) {
        let name=h_at(names,i);
        compile_game(h_cat3("tests/",name,".flex"),name,target);
        if !target {check_program(h_args(h_cat("./",name),0,0,0,0,0));}
        i=i+1;
    }
    compile_game("tests/capture.flex","capture",target);
    if !target {
        if !h_getenv("SDL_VIDEODRIVER") {h_setenv("SDL_VIDEODRIVER","dummy");}
        h_setenv("SDL_AUDIODRIVER","dummy");
        check_program(h_args("./laituri09","--capture","satama.png",0,0,0));
        check_program(h_args("./laituri09","--menu","--capture","menu.png",0,0));
        check_program(h_args("./capture","satama.png","menu.png",0,0,0));
    }
    return 0;
}
fn main(argc,argv) {
    h_environment(argc,argv);h_timeout=180000;
    let mode="build";if argc>1 {mode=load64(argv+8);}
    let target=0;
    if h_equal(mode,"windows") {target="windows-x86_64";}
    if h_equal(mode,"macos") {target="macos-cxx";}
    let run=h_equal(mode,"run");let test=h_equal(mode,"test");
    let web=h_equal(mode,"web") || h_equal(mode,"web-test");
    let previews=h_equal(mode,"previews");
    h_assert(run || (argc<=2 && (test || target || web || previews || h_equal(mode,"build"))),
        "usage: build/make [build|run [options]|test|windows|macos|web|web-test|previews]");
    h_mkdir("build");sdk_prepare();
    if web {return game_web(h_equal(mode,"web-test"));}
    let stage=sdk_stage(0);
    if previews {
        let tool=compile_game("web/previews.flex","previews",0);
        h_remove(stage);
        h_print(1,h_out(h_ok(h_args(tool,0,0,0,0,0))));
        return 0;
    }
    let game=compile_game("main.flex","laituri09",target);
    if test || target {game_tests(target);}
    h_remove(stage);
    if run {
        store64(argv+8,game);
        syscall(59,game,argv+8,h_env,0,0,0);
        h_die("could not launch Laituri 09");
    }
    h_print(1,h_cat3("Built ",game,"\n"));
    return 0;
}
