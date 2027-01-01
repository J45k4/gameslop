// End-to-end test of the public controls and accessible HUD. The browser
// loads the published Wasm without any instrumentation or test-only exports.
import "tests/monolith/cdp.flex";

global profile=0;
global browser_tab=0;

fn finish() {h_stop(cd_chrome);h_remove(profile);return 0;}
fn wait_for(condition) {
    let end=net_now()+50000;
    while net_now()<end {
        let v=cd_eval(browser_tab,condition);
        if j_kind(v)==5 && j_value(v) {return 1;}
        h_pump(cd_chrome,40);
    }
    let report=j_value(cd_eval(browser_tab,"(document.querySelector('#hud')?.ariaLabel || '')+' '+(document.body?.innerText || location.href).slice(0,320)"));
    finish();h_die(h_cat3("Timed out waiting for ",condition,h_cat("\n",report)));return 0;
}
fn status(fragment) {
    return wait_for(h_cat3("!!document.querySelector('#hud')?.ariaLabel?.includes('",fragment,"')"));
}
fn send_key(k,down) {
    let kind="keyUp";if down {kind="rawKeyDown";}
    let p=j_object();j_set(p,"type",j_string(kind));
    j_set(p,"windowsVirtualKeyCode",j_int(k));
    cd_call(load64(browser_tab),"Input.dispatchKeyEvent",p);return 1;
}
fn tap(k) {send_key(k,1);send_key(k,0);return 1;}
// Input can straddle frames, particularly on software rendering. Measure
// the burst on the HUD and require the reload to conserve ammunition.
fn fire_and_reload(weapon,size,reserve,minimum) {
    let prefix=h_cat(weapon," ");let suffix=h_cat3(" / ",h_int(reserve),". ");
    status(h_cat3(prefix,h_int(size),h_cat(suffix,"Ready.")));
    let end=net_now()+10000;let left=size;let released=0;
    send_key(74,1);
    while net_now()<end {
        let hud=j_value(cd_eval(browser_tab,"document.querySelector('#hud').ariaLabel"));
        let start=h_find(hud,prefix);let stop=h_find(hud,suffix);
        if start>=0 && stop>start+h_len(prefix) {
            start=start+h_len(prefix);left=h_number(h_slice(hud+start,stop-start));
            if left<=size-minimum && left>0 {
                if !released {send_key(74,0);released=1;}
                else if h_has(hud,"Ready.") {
                    tap(82);
                    return status(h_cat3(prefix,h_int(size),h_cat3(" / ",h_int(reserve-size+left),". Ready.")));
                }
            }
        }
        h_pump(cd_chrome,30);
    }
    finish();h_die(h_cat("No completed burst for ",weapon));return 0;
}
fn catalog_open() {
    wait_for("!!document.documentElement?.classList.contains('ready')");
    let tab=browser_tab;
    cd_eval(tab,"const card=document.querySelector('[data-game=setaworld]'),query=document.getElementById('query');true");
    wait_for("!!card && !card.hidden && [...card.querySelectorAll('img')].every(i=>i.naturalWidth>0)");
    wait_for("card.querySelector('form').action===new URL('./setaworld/',location.href).href && card.querySelector('.arenas').hidden && card.querySelector('.together').hidden");
    cd_eval(tab,"query.value='Port Seta';query.dispatchEvent(new Event('input'));card.querySelector('.guide').click();true");
    wait_for("!card.hidden && document.querySelectorAll('article.game:not([hidden])').length===1 && card.querySelector('dialog').open && card.querySelector('dialog').textContent.includes('Coast Run')");
    cd_eval(tab,"card.querySelector('.dismiss').click();if(location.protocol==='file:')card.querySelector('form').action+='index.html';card.querySelector('.play').click();true");
    wait_for("location.pathname.includes('/setaworld/') && document.querySelector('#loading')?.hidden===true && !!document.querySelector('#scene')?.dataset.backend");
    h_print(1,"Setaworld catalog search, art, guide and launch passed\n");return 1;
}
fn play() {
    status("Enter to play");
    tap(13);status("On foot. Sidearm 12 / 72.");
    tap(69);status("Driving Solstice GT.");
    send_key(87,1);
    wait_for("/[1-9][0-9]* km[/]h/.test(document.querySelector('#hud').ariaLabel)");
    send_key(87,0);send_key(32,1);status(". 0 km/h.");send_key(32,0);
    tap(69);status("On foot.");
    fire_and_reload("Sidearm",12,72,1);
    tap(50);fire_and_reload("Vector SMG",30,120,2);
    tap(77);status("City map.");
    tap(70);status("Jobs. Coast Run.");tap(40);status("Jobs. Special Delivery.");
    tap(13);status("Special Delivery. Find a car.");
    tap(80);status("Paused. Sound on.");tap(86);status("Paused. Sound off.");
    tap(13);status("Special Delivery.");
    cd_call(load64(browser_tab),"Page.reload",j_object());
    wait_for("document.querySelector('#loading')?.hidden===true && !!document.querySelector('#hud')?.ariaLabel?.includes('Enter to play')");
    tap(80);status("Paused. Sound off.");
    h_print(1,"Driving, braking, exit, fire, reload, SMG, map, job, pause and local save passed\n");
    return 1;
}
fn main(argc,argv) {
    h_environment(argc,argv);
    h_assert(argc==3,"usage: test-browser CHROMIUM CATALOG-PATH-OR-URL");
    let page=load64(argv+16);
    if !h_starts(page,"https://") {page=h_cat("file://",h_real(page));}
    profile=h_temp();
    let args=h_args(load64(argv+8),"--headless","--mute-audio","--allow-file-access-from-files",
        "--no-first-run","--disable-background-networking");
    // Make CI independent of the host's driver and of SwiftShader support.
    h_add(args,"--disable-gpu");h_add(args,"--disable-webgl");
    h_add(args,h_cat("--user-data-dir=",profile));h_add(args,"--remote-debugging-port=0");h_add(args,"about:blank");
    cd_chrome=h_spawn(args,"",0);
    let file=h_join(profile,"DevToolsActivePort");let end=net_now()+30000;
    while !cd_port && net_now()<end && h_status(cd_chrome)== -999 {
        h_pump(cd_chrome,10);cd_port=cd_port_file(file);
    }
    if !cd_port {h_print(2,h_err(cd_chrome));finish();h_die("Chromium failed to start");}
    browser_tab=cd_tab("about:blank");let params=j_object();j_set(params,"url",j_string(page));
    cd_call(load64(browser_tab),"Page.navigate",params);
    catalog_open();play();cd_close(browser_tab);return finish();
}
