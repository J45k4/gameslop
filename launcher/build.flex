// Static site generator and Wasm build driver. Run from the repository root.
import "scripts/lib/host.flex";
import "games.flex";

global output=0;
global articles=0;
global compiler=0;
global testing=0;
global slug=0;
global details=0;
global arenas=0;
global count=0;
global files=0;
global terms=0;
global tag=0;
global together=0;

fn escape_html(s) {
    s=h_replace(s,"&","&amp;");
    s=h_replace(s,"<","&lt;");s=h_replace(s,">","&gt;");
    return h_replace(s,"\"","&quot;");
}
fn fill(source,key,value) {return h_replace(source,h_cat3("{{",key,"}}"),value);}
fn field(key,value) {details=fill(details,key,escape_html(value));return 1;}
fn run_here(dir,args) {
    let child=h_wait(h_spawn(args,"",dir));
    h_print(1,h_out(child));h_print(2,h_err(child));
    h_assert(!h_status(child),h_cat("build failed in ",dir));
    return 0;
}
fn game(id,title,genre,players,language,description,keywords) {
    h_assert(!slug && h_isdir(id) && !h_has(id,"/") && !h_has(id,"."),"invalid game directory");
    h_assert(!h_exists(h_join(output,id)),h_cat("duplicate game ",id));
    slug=id;details=h_read("launcher/game.html");arenas=h_buffer();files=h_buffer();count=0;together=0;
    if h_size(articles) {field("eyebrow","In the library");}else {field("eyebrow","Featured game");}
    field("id",slug);field("title",title);field("genre",genre);
    field("players",players);field("language",language);field("description",description);
    terms=h_cat3(title," ",h_cat3(genre," ",h_cat3(players," ",h_cat3(language," ",keywords))));
    tag="";let version=h_join(id,"VERSION");
    if h_exists(version) {tag=h_trim(h_read(version));}
    field("version",tag);
    return 1;
}
fn multiplayer() {together=1;return 1;}
fn arena(name,hint) {
    let id=h_int(count);
    let tile=fill(h_read("launcher/arena.html"),"id",slug);
    tile=fill(tile,"number",id);tile=fill(tile,"name",escape_html(name));
    tile=fill(tile,"hint",escape_html(hint));
    let checked="";if !count {checked="checked";}
    h_text(arenas,fill(tile,"checked",checked));
    terms=h_cat3(terms," ",h_cat3(name," ",hint));
    count=count+1;return 1;
}
fn download(icon,label,cpu,asset) {
    h_assert(h_len(tag),"desktop downloads need a release tag in VERSION");
    let link=fill(h_read("launcher/download.html"),"icon",icon);
    link=fill(link,"version",tag);link=fill(link,"asset",asset);
    link=fill(link,"system",escape_html(label));link=fill(link,"cpu",escape_html(cpu));
    h_text(files,link);
    return 1;
}
fn copy_dir(src,dst) {
    h_mkdir(dst);
    h_ok(h_args("cp","-R",h_join(src,"."),dst,0,0));return 0;
}
fn publish_game() {return publish_web(0);}
fn publish_embedded_game() {return publish_web(1);}
fn publish_web(embedded) {
    h_assert(slug,"call game before publishing");
    let dst=h_join(output,slug);
    h_mkdir(h_join(slug,"build"));
    run_here(slug,h_args(compiler,"build.flex","-o","build/make",0,0));
    let mode="web";if testing {mode="web-test";}
    run_here(slug,h_args("build/make",mode,0,0,0,0));
    copy_dir(h_join(slug,"build/web"),dst);
    let required=h_args("index.html","assets/cover.webp","assets/title.svg",0,0,0);
    if !embedded {h_add(required,"game.wasm");}
    let i=0;
    while i<count {h_add(required,h_cat3("assets/arena-",h_int(i),".webp"));i=i+1;}
    i=0;
    while i<h_count(required) {
        let path=h_join(dst,h_at(required,i));
        h_assert(h_exists(path),h_cat("missing game file ",path));i=i+1;
    }
    details=fill(details,"guide",h_read(h_join(slug,"web/guide.html")));
    let maps="";if !count {maps="hidden";}
    let packages="";if !h_size(files) {packages="hidden";}
    let online="hidden";if together {online="";}
    field("multiplayerView",online);
    field("mapView",maps);field("packageView",packages);
    details=fill(details,"arenas",h_data(arenas));
    details=fill(details,"downloads",h_data(files));
    field("terms",terms);
    h_assert(!h_has(details,"{{"),"unresolved game template");
    h_text(articles,details);slug=0;return 0;
}
fn main(argc,argv) {
    h_environment(argc,argv);h_timeout=300000;output="launcher/build/site";
    testing=argc==2 && h_equal(load64(argv+8),"test");
    h_assert(argc==1 || testing,"usage: launcher/build/make [test]");
    h_assert(h_exists("launcher/games.flex"),"run from the gameslop repository root");
    compiler=h_getenv("FLEXSCRIPT_COMPILER");if !compiler {compiler="flexscript";}
    if testing {
        h_compile(compiler,"launcher/tests/library.flex","launcher/build/test-library");
        run_here(".",h_args("launcher/build/test-library",0,0,0,0,0));
    }
    h_remove(output);h_mkdir(output);
    h_ok(h_args(compiler,"--target","wasm32","launcher/main.flex","-o",h_join(output,"launcher.wasm")));
    copy_dir("launcher/assets",h_join(output,"assets"));
    articles=h_buffer();catalog();h_assert(h_size(articles)>0 && !slug,"incomplete catalog");
    let page=fill(h_read("launcher/index.html"),"games",h_data(articles));
    h_assert(!h_has(page,"{{"),"unresolved library template");
    h_save(h_join(output,"index.html"),page);
    h_print(1,h_cat3("Built Slop Launcher in ",output,"\n"));
    return 0;
}
