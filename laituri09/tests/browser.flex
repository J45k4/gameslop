// Connect two copies of the packaged WebAssembly game through the actual
// host and join controls. Use host candidates only. No external signaling.
import "../flexscript/tests/monolith/cdp.flex";

global br_temp=0;
fn br_stop() {h_stop(cd_chrome);h_remove(br_temp);return 0;}
fn br_wait(tab,condition) {
    let end=net_now()+25000;
    while net_now()<end {
        let v=cd_eval(tab,condition);
        if j_kind(v)==5 && j_value(v) {return 1;}
        h_pump(cd_chrome,40);
    }
    let status=j_value(cd_eval(tab,"document.body.innerText.slice(0,600)"));
    br_stop();h_die(h_cat3("WebRTC timeout waiting for ",condition,h_cat("\n",status)));return 0;
}
fn br_click(tab,id) {
    cd_eval(tab,h_cat3("document.getElementById('",id,"').click();true"));return 0;
}
fn br_value(tab,id,value) {
    let node=h_cat3("document.getElementById('",id,"').value=");
    cd_eval(tab,h_cat3(node,j_dump(j_string(value)),";true"));return 0;
}
fn br_open(url) {
    let tab=cd_tab("about:blank");let params=j_object();j_set(params,"url",j_string(url));
    cd_call(load64(tab),"Page.navigate",params);
    // Page.navigate can return before the first DOM nodes exist. DevTools
    // omits the value field for undefined, so always return a boolean.
    br_wait(tab,"document.getElementById('room')?.open === true && document.getElementById('status')?.hidden === true");
    return tab;
}
fn br_front(tab) {cd_call(load64(tab),"Page.bringToFront",j_object());return 0;}
fn br_signal(tab) {
    br_wait(tab,"document.getElementById('outgoing').value.length>60");
    return j_value(cd_eval(tab,"document.getElementById('outgoing').value"));
}
fn br_match(tab) {
    return br_wait(tab,"!document.getElementById('room').open && document.getElementById('online').textContent.includes('2 / 2')");
}
fn main(argc,argv) {
    h_environment(argc,argv);
    h_assert(argc==3,"Usage: browser-test CHROMIUM PATH-TO-GAME-INDEX");
    let page=h_cat("file://",h_real(load64(argv+16)));br_temp=h_temp();
    let args=h_args(load64(argv+8),"--headless","--disable-gpu","--no-sandbox","--no-first-run","--allow-file-access-from-files");
    h_add(args,h_cat("--user-data-dir=",br_temp));h_add(args,"--remote-debugging-port=0");h_add(args,"about:blank");
    cd_chrome=h_spawn(args,"",0);
    let file=h_join(br_temp,"DevToolsActivePort");let end=net_now()+30000;
    while !cd_port && net_now()<end && h_status(cd_chrome)== -999 {
        h_pump(cd_chrome,10);cd_port=cd_port_file(file);
    }
    if !cd_port {br_stop();h_die("Chromium failed to start");}
    let host=br_open(h_cat(page,"?multiplayer=1&arena=3"));
    br_value(host,"nickname","Harbor");br_click(host,"local");br_click(host,"create");
    let invite=br_signal(host);let hash=h_find(invite,"#join=");
    if hash<0 {br_stop();h_die("Missing offer fragment");}
    // file:// URLs require an explicit filename instead of the Pages directory.
    let guest=br_open(h_cat3(page,"?arena=3",invite+hash));
    br_wait(guest,"!location.hash && document.getElementById('invite-in').value.length>60");
    // Opening a link again in the same tab may change only the fragment.
    br_value(guest,"invite-in","");
    cd_eval(guest,h_cat3("location.hash=",j_dump(j_string(invite+hash)),";true"));
    br_wait(guest,"!location.hash && document.getElementById('invite-in').value.length>60");
    br_value(guest,"nickname","Pilot");br_click(guest,"local");br_click(guest,"create");
    let reply=br_signal(guest);
    br_front(host);br_value(host,"reply-in",reply);br_click(host,"connect");
    br_wait(host,"!document.getElementById('start-match').hidden && document.getElementById('roster').textContent.includes('Pilot')");
    br_front(guest);br_wait(guest,"document.getElementById('roster').textContent.includes('Harbor')");
    br_front(host);br_click(host,"start-match");br_match(host);
    br_front(guest);br_wait(guest,"!document.getElementById('enter-match').hidden");
    br_click(guest,"enter-match");br_match(guest);
    cd_close(guest);br_front(host);
    br_wait(host,"document.getElementById('room').open && document.getElementById('player-count').textContent==='1 / 2'");
    br_click(host,"another");br_signal(host);br_value(host,"reply-in",reply);br_click(host,"connect");
    br_wait(host,"document.getElementById('room-error').textContent.includes('different invite')");
    br_click(host,"cancel-invite");br_click(host,"leave-room");
    br_wait(host,"!document.getElementById('room').open && !document.getElementById('multiplayer').hidden");
    cd_close(host);br_stop();
    h_print(1,"PASS: WebRTC invite, reply, two browser rosters, match start, disconnect and stale reply rejection\n");return 0;
}
