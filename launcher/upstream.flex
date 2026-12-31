// Shared by the build drivers in each game directory. Only fetch the locked
// revision and the source directories needed to build its browser target.
fn in_dir(dir,args) {
    return h_check(h_wait(h_spawn(args,"",dir)),0,0);
}
fn checkout(project,owner,repo,paths) {
    let rev=h_trim(h_read(h_join(project,h_cat(repo,".lock"))));
    h_assert(h_len(rev)==40 && h_equal(h_hex(h_unhex(rev),20),rev),h_cat("Invalid revision for ",repo));
    let cache=h_join(project,"build");
    let dir=h_join(cache,h_cat3(repo,"-",rev));
    if !h_exists(dir) {
        h_mkdir(cache);
        h_print(1,h_cat3("Fetching ",repo,h_cat3(" at ",rev,"\n")));
        let tmp=h_trim(h_out(h_ok(h_args("mktemp","-d",h_join(cache,"fetch.XXXXXXXX"),0,0,0))));
        in_dir(tmp,h_args("git","init","-q",0,0,0));
        let url=h_cat3("https://github.com/",h_join(owner,repo),".git");
        in_dir(tmp,h_args("git","remote","add","origin",url,0));
        let sparse=h_args("git","sparse-checkout","set",0,0,0);
        let i=0;
        while i<h_count(paths) {h_add(sparse,h_at(paths,i));i=i+1;}
        in_dir(tmp,sparse);
        let fetch=h_args("git","fetch","--no-tags","--filter=blob:none","--depth=1","origin");
        h_add(fetch,rev);in_dir(tmp,fetch);
        in_dir(tmp,h_args("git","checkout","-q","--detach",rev,0));
        h_assert(syscall(316,-100,tmp,-100,dir,1,0)==0,h_cat("Cannot install ",dir));
    }
    let head=h_trim(h_out(in_dir(dir,h_args("git","rev-parse","HEAD",0,0,0))));
    h_assert(h_equal(head,rev) && !h_len(h_out(in_dir(dir,h_args("git","status","--porcelain",0,0,0)))),
        h_cat("Changed checkout left untouched at ",dir));
    return dir;
}
fn browser_sdk() {
    let paths=h_args("compiler","lib","libs","platform","scripts","vm");h_add(paths,"keys");
    let sdk=checkout("../launcher","J45k4","flexscript",paths);
    let seed=h_getenv("FLEXSCRIPT_COMPILER");if !seed {seed="flexscript";}
    h_setenv("FLEXSCRIPT_LIB",h_absolute(h_join(sdk,"libs")));
    h_compile(seed,h_join(sdk,"compiler/main.flex"),"build/flex");
    return sdk;
}
