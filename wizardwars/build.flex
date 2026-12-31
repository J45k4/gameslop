// Bundle the pinned WizardWars web client without its private room server.
import "scripts/lib/json.flex";
import "../launcher/upstream.flex";

fn publish_client(dir) {
    // The upstream packager lists public files separately from its Bun room
    // service. Static hosts serve the ordinary files, not pre-gzipped copies.
    let files=j_parse(h_read(h_join(dir,"files.json")));
    j_need(files,"game.wasm");j_need(files,"index.html");j_need(files,"resources.mjs");
    h_assert(!j_get(files,"server.mjs") && !j_get(files,"rooms.mjs"),"Unexpected room server");
    h_remove("build/web");h_mkdir("build/web");
    let i=0;
    while i<j_count(files) {
        let name=load64(h_at(j_value(files),i));
        h_assert(!h_has(name,"/") && !h_starts(name,"."),"Invalid browser asset path");
        h_ok(h_args("cp",h_join(dir,name),"build/web",0,0,0));i=i+1;
    }
    h_ok(h_args("cp","-R","assets","build/web",0,0));
    return 0;
}

fn test_client(work) {
    let args=h_args("target/flex","--platform","../../tests/web.flex","--target","wasm32","wizardwars.seta");
    h_add(args,"-o");h_add(args,"target/test.wasm");in_dir(work,args);
    h_save(h_join(work,"target/test.json"),"{\"module\":\"target/test.wasm\",\"calls\":[{\"name\":\"test_solo\"}]}");
    let run=in_dir(work,h_args("bun","flexscript/scripts/wasm-runner.js","target/test.json",0,0,0));
    let report=j_parse(h_out(run));
    h_assert(j_n(report,"valid") && !j_get(report,"error") && h_equal(j_dump(j_get(report,"values")),"[\"0\"]"),h_out(run));
    h_print(1,"WizardWars solo modes, maps, controls and practice passed in WebAssembly\n");
    return 0;
}

fn main(argc,argv) {
    h_environment(argc,argv);h_timeout=180000;
    h_assert(argc==2 && (h_equal(load64(argv+8),"web") || h_equal(load64(argv+8),"web-test")),
        "usage: build/make web|web-test");
    h_mkdir("build");
    let inputs=h_args("game","web","tools","assets","mods",0);
    let source=checkout(".","puppycorp","wizardwars",inputs);
    let sdk=browser_sdk();
    let work="build/wasm";
    h_remove(work);h_mkdir(work);
    h_add(inputs,"wizardwars.seta");
    let i=0;
    while i<h_count(inputs) {
        let name=h_at(inputs,i);
        h_ok(h_args("cp","-R",h_join(source,name),work,0,0));i=i+1;
    }
    h_ok(h_args("ln","-s",h_real(sdk),h_join(work,"flexscript"),0,0));
    h_ok(h_args("cp","web/solo.flex","build/wasm/web",0,0,0));
    in_dir(work,h_args("patch","--batch","--fuzz=0","-p1","-i","../../web/browser.patch"));
    h_mkdir("build/wasm/target");
    h_ok(h_args("cp","build/flex","build/wasm/target/flex",0,0,0));
    // Run the game's own asset baker and packager with our locked compiler.
    in_dir(work,h_args("python3","-B","tools/bake.py",0,0,0));
    in_dir(work,h_args("python3","-B","tools/web.py",0,0,0));
    if h_equal(load64(argv+8),"web-test") {test_client(work);}
    publish_client(h_join(work,"target/web"));
    h_remove(work);
    h_print(1,"Built WizardWars in build/web/index.html\n");
    return 0;
}
