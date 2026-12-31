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
        else {out=h_cat(out,".cpp");}
    }
    h_add(args,source);h_add(args,"-o");h_add(args,out);
    h_ok(args);
    return out;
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
    h_assert(run || (argc<=2 && (test || target || h_equal(mode,"build"))),
        "usage: build/make [build|run [options]|test|windows|macos]");
    h_mkdir("build");sdk_prepare();
    let game=compile_game("main.flex","laituri09",target);
    if test || target {game_tests(target);}
    if run {
        store64(argv+8,game);
        syscall(59,game,argv+8,h_env,0,0,0);
        h_die("could not launch Laituri 09");
    }
    h_print(1,h_cat3("Built ",game,"\n"));
    return 0;
}
