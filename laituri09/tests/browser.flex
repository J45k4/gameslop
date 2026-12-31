// Connect two copies of the packaged game and invite a third during play.
// Use host candidates only. No external signaling.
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
fn br_match(tab,count) {
    let active="!document.getElementById('room').open && document.getElementById('status').hidden && !document.getElementById('online').hidden";
    return br_wait(tab,h_cat(active,h_cat3(" && document.getElementById('online').textContent.includes('",count," / 6')")));
}
fn br_guest(page,invite) {
    let hash=h_find(invite,"#join=");
    if hash<0 {br_stop();h_die("Missing offer fragment");}
    // file:// URLs require an explicit filename instead of the Pages directory.
    let guest=br_open(h_cat3(page,"?arena=0",invite+hash));
    br_wait(guest,"!location.hash && document.getElementById('invite-in').value.length>60");
    return guest;
}
fn br_answer(tab,name) {
    br_value(tab,"nickname",name);br_click(tab,"local");br_click(tab,"create");
    return br_signal(tab);
}
fn br_accept(host,reply) {
    br_front(host);br_value(host,"reply-in",reply);br_click(host,"connect");return 1;
}
fn br_enter(tab,count) {
    br_front(tab);br_wait(tab,"!document.getElementById('enter-match').hidden");
    br_click(tab,"enter-match");br_match(tab,count);return 1;
}
fn br_pause_invite(host) {
    br_front(host);
    // Focus loss always opens the game menu, even if the browser had
    // already released mouse capture when we switched tabs.
    cd_eval(host,"window.dispatchEvent(new Event('blur'));window.dispatchEvent(new Event('focus'));true");
    let params=j_object();j_set(params,"type",j_string("keyDown"));j_set(params,"code",j_string("KeyN"));
    cd_call(load64(host),"Input.dispatchKeyEvent",params);
    j_set(params,"type",j_string("keyUp"));cd_call(load64(host),"Input.dispatchKeyEvent",params);
    br_wait(host,"document.getElementById('room').open && !document.getElementById('resume-match').hidden && document.getElementById('leave-room').hidden");
    return br_signal(host);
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
    let host=br_open(h_cat(page,"?multiplayer=1&arena=0"));
    br_value(host,"nickname","Harbor");br_click(host,"local");br_click(host,"create");
    let invite=br_signal(host);let guest=br_guest(page,invite);
    // Opening a link again in the same tab may change only the fragment.
    br_value(guest,"invite-in","");
    cd_eval(guest,h_cat3("location.hash=",j_dump(j_string(invite+h_find(invite,"#join="))),";true"));
    br_wait(guest,"!location.hash && document.getElementById('invite-in').value.length>60");
    let reply=br_answer(guest,"Pilot");br_accept(host,reply);
    br_wait(host,"!document.getElementById('start-match').hidden && document.getElementById('roster').textContent.includes('Pilot')");
    br_front(guest);br_wait(guest,"document.getElementById('roster').textContent.includes('Harbor')");
    br_front(host);br_click(host,"start-match");br_match(host,"2");br_enter(guest,"2");
    let link=br_pause_invite(host);
    br_click(host,"resume-match");br_match(host,"2");
    let late=br_guest(page,link);let answer=br_answer(late,"Deckhand");
    if !h_equal(link,br_pause_invite(host)) {br_stop();h_die("Lost the pending invitation on resume");}
    br_accept(host,answer);
    br_wait(host,"document.getElementById('roster').textContent.includes('Deckhand') && document.getElementById('start-match').hidden && !document.getElementById('another').hidden");
    br_click(host,"resume-match");br_match(host,"3");
    // The guest's first touch can be Enter match, before any canvas input.
    let touch=j_object();j_set(touch,"enabled",j_bool(1));
    cd_call(load64(late),"Emulation.setTouchEmulationEnabled",touch);
    br_enter(late,"3");
    cd_eval(late,"new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(()=>resolve(true))))");
    br_wait(late,"matchMedia('(pointer:coarse)').matches && document.getElementById('status').hidden");
    br_front(guest);br_match(guest,"3");
    cd_close(late);br_front(host);br_match(host,"2");
    cd_close(guest);br_front(host);
    br_wait(host,"document.getElementById('room').open && document.getElementById('player-count').textContent==='1 / 6'");
    br_click(host,"another");br_signal(host);br_value(host,"reply-in",reply);br_click(host,"connect");
    br_wait(host,"document.getElementById('room-error').textContent.includes('different invite')");
    br_click(host,"cancel-invite");br_click(host,"leave-room");
    br_wait(host,"!document.getElementById('room').open && !document.getElementById('multiplayer').hidden");
    cd_close(host);br_stop();
    h_print(1,"PASS: WebRTC lobby, live invitation, resume, three connected players, disconnect and stale reply rejection\n");return 0;
}
