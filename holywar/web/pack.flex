// Match the upstream offline format. Keep the existing browser adapter and
// the SDK engine modules intact, including their relative shader imports.
fn encode_bytes(data,n) {
    let size=crypto_base64_size(n);let text=h_take(size+1);
    h_assert(crypto_base64(data,n,text,size)==size,"Base64 encoding failed");
    store8(text+size,0);return text;
}
fn module_url(text) {
    return h_cat("data:text/javascript;base64,",encode_bytes(text,h_len(text)));
}
fn substitute(text,marker,value) {
    h_assert(h_has(text,marker),h_cat("Browser template is missing ",marker));
    return h_replace(text,marker,value);
}
fn embed_engine(sdk) {
    let dir=h_join(sdk,"libs/engine");
    let shader=h_read(h_join(dir,"rays.wgsl"));
    let rays=substitute(h_read(h_join(dir,"web-rays.js")),"./rays.wgsl",
        h_cat("data:text/plain;base64,",encode_bytes(shader,h_len(shader))));
    let gpu=substitute(h_read(h_join(dir,"webgpu.js")),"./web-rays.js",module_url(rays));
    let host=substitute(h_read(h_join(dir,"web.js")),"./webgpu.js",module_url(gpu));
    let names=h_args("web-fps.js","webgl.js","passes.js",0,0,0);
    let i=0;
    while i<h_count(names) {
        let name=h_at(names,i);
        host=substitute(host,h_cat("./",name),module_url(h_read(h_join(dir,name))));
        i=i+1;
    }
    return module_url(host);
}
fn pack_asset(path) {
    let gzip=h_ok(h_args("gzip","-n","-c","--",path,0));
    return j_string(encode_bytes(h_out(gzip),h_size(load64(gzip+16))));
}
fn pack_page(sdk,source) {
    let page=h_read(h_join(source,"game/browser.html"));
    page=substitute(page,"/*LICENSE*/",h_read(h_join(source,"assets/Noto-OFL.txt")));
    page=substitute(page,"/*HOST*/",h_read(h_join(source,"game/browser.js")));
    page=substitute(page,"/*ENGINE*/",j_dump(j_string(embed_engine(sdk))));
    page=h_replace(page,"Wizards &amp; Sand","Holy War");
    let data=j_object();j_set(data,"game.wasm",pack_asset("build/game.wasm"));
    let args=h_args("git","ls-files","-z","assets/*.mesh","assets/*.rgba","assets/*.wav");
    h_add(args,"assets/*.r8");h_add(args,"assets/roster.json");
    let files=in_dir(source,args);let path=h_out(files);let end=path+h_size(load64(files+16));
    while path<end {
        let name=path+7;
        h_assert(h_starts(path,"assets/") && !h_has(name,"/"),h_cat("Unexpected asset path ",path));
        j_set(data,name,pack_asset(h_join(source,path)));
        path=path+h_len(path)+1;
    }
    h_assert(j_get(data,"spire.mesh") && j_get(data,"type.r8") && j_get(data,"transport.wav"),
        "Incomplete Holy War assets");
    h_save("build/web/index.html",substitute(page,"/*ASSETS*/",j_dump(data)));
    return 0;
}
