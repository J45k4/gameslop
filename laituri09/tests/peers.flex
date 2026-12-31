// Run from the directory containing the network test. Each host reports its
// own ephemeral loopback port. All peer loops have a deadline in network.flex.
global nt_open=0;
global nt_close=0;
global nt_gets=0;
global nt_program=0;

fn nt_start(role,port,game) {
    // Only fixed role names and decimal integers enter this command.
    let command=h_cat3(nt_program,role," ");
    command=h_cat(command,h_cat3(h_int(port)," ",h_int(game)));
    let pipe=ffi_call(nt_open,command,"r",0,0,0,0);
    h_assert(pipe,h_cat("cannot start ",role));
    return pipe;
}
fn nt_line(pipe) {
    let line=h_take(80);
    h_assert(ffi_call(nt_gets,line,80,pipe,0,0,0),"missing peer response");
    return h_trim(line);
}
fn nt_port(host) {
    let port=h_number(nt_line(host));
    h_assert(port>0 && port<=65535,"invalid loopback port");
    return port;
}
fn nt_joined(role,port,game) {
    let peer=nt_start(role,port,game);
    h_assert(h_equal(nt_line(peer),"joined"),h_cat("join failed for ",role));
    return peer;
}
fn nt_done(pipe) {
    h_assert(ffi_call_i32(nt_close,pipe,0,0,0,0,0)==0,"network peer failed");
    return 0;
}
fn nt_lobbies() {
    let host=nt_start("host",0,0);let port=nt_port(host);
    nt_done(nt_start("wrong",port,0));
    let west=nt_joined("west",port,0);
    let east=nt_joined("east",port,0);
    nt_done(host);nt_done(west);nt_done(east);
    h_print(1,"Loopback join, incorrect code, input replication and host disconnect passed\n");

    host=nt_start("duel",0,0);port=nt_port(host);
    let player=nt_joined("duelist",port,0);
    nt_done(nt_start("full",port,0));
    nt_done(host);nt_done(player);
    h_print(1,"Duel capacity and full-room rejection passed\n");
    return 0;
}
fn nt_coop(game,name) {
    let host=nt_start("coop",0,game);let port=nt_port(host);
    let west=nt_joined("ally",port,game);
    let east=nt_joined("leaver",port,game);
    nt_done(nt_start("full",port,game));nt_done(east);
    h_assert(h_equal(nt_line(west),"refilled"),"missing bot replacement");
    let sub=nt_joined("substitute",port,game);
    nt_done(host);nt_done(west);nt_done(sub);
    h_print(1,h_cat3("Co-op ",name," settings, 3v3, bot movement and live substitution passed\n"));

    // An empty seat takes priority over an earlier seat occupied by a bot.
    host=nt_start("custom",0,game);port=nt_port(host);
    nt_done(nt_start("wrong",port,game));
    let first=nt_joined("first",port,game);
    let second=nt_joined("second",port,game);
    nt_done(nt_start("full",port,game));
    nt_done(second);nt_done(first);nt_done(host);
    h_print(1,h_cat3("Co-op ",name," custom field, bot limits, seat order and disconnects passed\n"));
    return 0;
}
fn nt_suite() {
    nt_program="./network ";
    let library="libc.so.6";let prefix="";
    if platform_windows() {library="msvcrt.dll";prefix="_";nt_program=".\\network.exe ";}
    let runtime=ffi_open(library);h_assert(runtime,"C runtime");
    nt_open=ffi_symbol(runtime,h_cat(prefix,"popen"));
    nt_close=ffi_symbol(runtime,h_cat(prefix,"pclose"));
    nt_gets=ffi_symbol(runtime,"fgets");
    h_assert(nt_open && nt_close && nt_gets,"process pipes");
    nt_lobbies();
    nt_coop(0,"team deathmatch");nt_coop(1,"sites");
    nt_coop(2,"rescue");nt_coop(3,"aim");
    return 0;
}
