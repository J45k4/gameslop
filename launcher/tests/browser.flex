// Exercise the generated catalog and both imported browser builds.
// Isolated file URLs keep this test independent of a server or a deployed site.
import "../../laituri09/flexscript/tests/monolith/cdp.flex";

global profile=0;
fn stop_browser() {h_stop(cd_chrome);h_remove(profile);return 0;}
fn wait_for(tab,condition) {
    let end=net_now()+45000;
    while net_now()<end {
        let v=cd_eval(tab,condition);
        if j_kind(v)==5 && j_value(v) {return 1;}
        if j_value(cd_eval(tab,"document.body?.dataset.phase==='failed'")) {end=0;}
        h_pump(cd_chrome,40);
    }
    let status=j_value(cd_eval(tab,"document.body?.innerText.slice(0,350) || location.href"));
    stop_browser();h_die(h_cat3("Browser check failed for ",condition,h_cat("\n",status)));return 0;
}
fn check_wizards(tab) {
    cd_eval(tab,"const card=document.querySelector('[data-game=wizardwars]'), query=document.getElementById('query');true");
    wait_for(tab,"!!card && !card.hidden && card.querySelectorAll('input[name=arena]').length===4 && [...card.querySelectorAll('img')].every(i=>i.naturalWidth>0)");
    wait_for(tab,"card.querySelector('form').action===new URL('./wizardwars/',location.href).href && card.querySelector('.together').hidden && card.querySelector('.download').hidden");
    cd_eval(tab,"query.value='Castle Grounds';query.dispatchEvent(new Event('input'));card.querySelector('.guide').click();true");
    wait_for(tab,"!card.hidden && document.querySelectorAll('article.game:not([hidden])').length===1 && card.querySelector('dialog').open && card.querySelector('dialog').textContent.includes('Parry drill')");
    cd_eval(tab,"card.querySelector('.dismiss').click();card.querySelectorAll('input[name=arena]')[3].click();card.querySelector('form').action+='index.html';card.querySelector('.play').click();true");
    wait_for(tab,"location.pathname.endsWith('/wizardwars/index.html') && location.search==='?arena=3' && !!document.querySelector('#castle:checked') && !!document.body?.classList.contains('loaded')");
    wait_for(tab,"!document.querySelector('#slots') && document.querySelector('#createServer').textContent==='Play solo'");
    cd_eval(tab,"document.querySelector('#createServer').click();true");
    wait_for(tab,"document.body.dataset.phase==='playing' && document.activeElement===document.querySelector('#world')");
    cd_eval(tab,"document.querySelector('#menu').click();document.querySelector('#exitMatch').click();true");
    wait_for(tab,"document.body.dataset.phase==='home' && !!document.querySelector('#castle:checked')");
    cd_eval(tab,"document.querySelector('#vault').click();document.querySelector('#quickPractice').click();document.querySelector('#pickPartner').click();document.querySelector('[data-partner=parry]').click();document.querySelector('#pickPartner').click();true");
    wait_for(tab,"document.body.dataset.phase==='playing' && document.querySelector('[data-partner=parry]').getAttribute('aria-pressed')==='true'");
    h_print(1,"WizardWars map selection, solo duel and practice partner passed\n");return 0;
}
fn main(argc,argv) {
    h_environment(argc,argv);
    h_assert(argc==3,"usage: test-catalog CHROMIUM PATH-TO-LAUNCHER-INDEX");
    let page=h_cat("file://",h_real(load64(argv+16)));profile=h_temp();
    let args=h_args(load64(argv+8),"--headless","--mute-audio","--no-first-run","--allow-file-access-from-files","--disable-background-networking");
    h_add(args,"--use-angle=swiftshader");h_add(args,"--enable-unsafe-swiftshader");
    h_add(args,h_cat("--user-data-dir=",profile));h_add(args,"--remote-debugging-port=0");h_add(args,"about:blank");
    cd_chrome=h_spawn(args,"",0);
    let file=h_join(profile,"DevToolsActivePort");let end=net_now()+30000;
    while !cd_port && net_now()<end && h_status(cd_chrome)== -999 {
        h_pump(cd_chrome,10);cd_port=cd_port_file(file);
    }
    if !cd_port {h_print(2,h_err(cd_chrome));stop_browser();h_die("Chromium failed to start");}
    let tab=cd_tab("about:blank");let params=j_object();j_set(params,"url",j_string(page));
    // Keep the software GPU workload small. A file URL needs an explicit
    // index filename after the same directory the Pages form targets.
    let metrics=j_object();j_set(metrics,"width",j_int(320));j_set(metrics,"height",j_int(180));
    j_set(metrics,"mobile",j_bool(0));j_set(metrics,"deviceScaleFactor",j_int(1));
    cd_call(load64(tab),"Emulation.setDeviceMetricsOverride",metrics);
    cd_call(load64(tab),"Page.navigate",params);
    wait_for(tab,"!!document.documentElement?.classList.contains('ready')");
    check_wizards(tab);
    cd_call(load64(tab),"Page.navigate",params);
    wait_for(tab,"!!document.documentElement?.classList.contains('ready')");
    cd_eval(tab,"const solo=document.querySelector('[data-game=holywar]'), arena=document.querySelector('[data-game=laituri09]'), search=document.getElementById('query');true");
    wait_for(tab,"!!solo && !!arena && !solo.hidden && !arena.hidden && [...solo.querySelectorAll('img')].every(i=>i.naturalWidth>0)");
    wait_for(tab,"solo.querySelector('form').action===new URL('./holywar/',location.href).href && solo.querySelector('.arenas').hidden && solo.querySelector('.together').hidden && solo.querySelector('.download').hidden");
    cd_eval(tab,"search.value='Rain Spire';search.dispatchEvent(new Event('input'));true");
    wait_for(tab,"!solo.hidden && arena.hidden");
    cd_eval(tab,"solo.querySelector('.guide').click();true");
    wait_for(tab,"solo.querySelector('dialog').open && solo.querySelector('dialog').textContent.includes('14 metres')");
    cd_eval(tab,"solo.querySelector('.dismiss').click();solo.querySelector('.save').click();search.value='';document.getElementById('stars').click();true");
    wait_for(tab,"!solo.hidden && arena.hidden && solo.querySelector('.save').getAttribute('aria-pressed')==='true'");
    cd_call(load64(tab),"Runtime.disable",j_object());
    cd_eval(tab,"solo.querySelector('form').action+='index.html';solo.querySelector('.play').click();true");
    wait_for(tab,"location.pathname.endsWith('/holywar/index.html') && !!document.querySelector('canvas')?.dataset.renderer && document.querySelector('[role=status]')?.textContent===''");
    cd_close(tab);stop_browser();
    h_print(1,"Catalog search, guide, favorites and Holy War rendering passed\n");return 0;
}
