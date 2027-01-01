// Drive the SDK device boundary deterministically. tests/browser.flex also
// connects the shipped game through real RTCPeerConnections in Chromium.
fn room_text(s) {bytes_copy(qw_text_buffer(),s,h_len(s)+1);return 1;}
fn room_description(id) {
    let s="v=0\r\nm=application 9 UDP/DTLS/SCTP webrtc-datachannel\r\n";
    bytes_copy(rtc__local(id,h_len(s)),s,h_len(s));
    return qw_signal();
}
fn room_reply(id) {
    h_assert(rtc__take(id)==1,"one complete offer");
    let mark=m_mark();
    let offer=room_description(id);let size=enc_base64url_size(offer);
    let data=enc_base64url_decode(offer);
    store8(data+4,2);room_text(enc_base64url(data,size));
    m_reset(mark);return 1;
}
fn room_connect(id) {
    h_assert(qw_paste(1) && rtc__take(id)==3 && rtc__opened(id),"host accepted reply");
    let hello=gui__zero(rtc__incoming(id,128),128);
    gui__put32(hello,QN_MAGIC);gui__put32(hello+4,1);gui__put32(hello+8,qn_code);
    bytes_copy(hello+12,"Guest",6);frame(32);
    h_assert(rtc__front_size(id)==QNT_FRAME && gui__u32(rtc__front(id))==QN_MAGIC,"initial snapshot");
    h_assert(qwr_pending<0 && (qw_can_start() || qw_in_match()),"joined and ready");
    return 1;
}
fn check_slow_presenter(id) {
    // At 50 Hz a tab can receive more than a full queue between renders.
    // Keep the game clock and the transport alive without drawing a frame.
    let i=0;
    while i<80 {
        let input=rtc__incoming(id,128);h_assert(input,"room for control message");
        gui__zero(input,128);gui__put32(input,QN_MAGIC);gui__put32(input+4,2);
        gui__put32(input+8,qn_generation);
        test_us=test_us+20000;i=i+1;
        h_assert(qw_poll(test_us)==(i%5==0),"poll after a 100 ms gap");
    }
    h_assert(!rtc_peek(id) && rtc_state(id)==RTC_OPEN && !qw_poll(test_us),"drain without repeating a tick");
    return 1;
}
fn check_late_join() {
    let existing=qwr_id(1);let generation=qn_generation;
    qn_countdown=0;q_time=75000;
    store64(qn_slot(1)+8,1);store64(qn_slot(0)+16,1);
    press(17);h_assert(!qw_room_step(),"gameplay key cannot open an invite");
    press(41);click(222,510);
    h_assert(h_equal(qw_room_step(),"inviting") && qwr_pending==4,"pause button uses freed peer");
    let id=qwr_id(4);room_reply(id);
    h_assert(qw_resume() && qw_live() && !qw_room_step(),"play while waiting");
    frame(160);press(41);press(17);
    h_assert(qwr_id(4)==id && h_equal(qw_room_step(),"invite") && !qw_invite(777),"reuse the outstanding offer");
    h_assert(qw_hide_invite() && !qw_live() && !qw_room_step(),"dismiss to pause menu");
    qw_touch(1,51,170,506);qw_touch(0,51,170,506);
    h_assert(h_equal(qw_room_step(),"invite"),"touch reopens invite");
    room_connect(id);
    let f=rtc__front(id);
    h_assert(qn_humans()==6 && qnet_epoch(1)==existing && qnet_epoch(4)==id && !qw_can_add(),"only vacant seat filled");
    h_assert(qn_phase==4 && qn_generation==generation && q_time>75000 && qn_score(1)==1 &&
        qn_deaths(0)==1 && !qn_countdown,"clock, round and scores survive a late join");
    h_assert(gui__u32(f+4)==4 && gui__u32(f+8)==4 && gui__u32(f+16)==q_time &&
        gui__u32(f+52)==generation && gui__u32(f+112+152+4)==1,"late player's first snapshot is the running match");
    h_assert(h_equal(qw_room_step(),"playing") && !qw_begin() && qw_resume(),"host resumes without restarting");
    rtc__end(id,0);frame(32);press(41);press(17);
    let canceled=qwr_id(4);
    h_assert(canceled && qw_cancel_invite() && !qw_room_step() && qnet_epoch(1)==existing,"cancel only the pending peer");
    press(17);let failed=qwr_id(4);rtc__end(failed,RTC_CONNECTION_ERROR);frame(32);
    h_assert(qw_notice() && h_equal(qw_room_step(),"playing") && qw_invite(312),"retry failed invite in place");
    let unfinished=qwr_id(4);q_time=299999;frame(32);
    h_assert(unfinished && qn_phase==5 && !qw_room_step() && !qwr_id(4) && qnet_epoch(1)==existing,"results retire unfinished invite only");
    h_assert(qn_begin() && qn_phase==4,"rematch still works");
    return 1;
}
fn check_rooms() {
    h_assert(!rtc_available() && !qw_host(0,0,0,1),"solo without a device");
    rtc__attach(1);qw_room_open();
    bytes_copy(qw_name_buffer(),"Host",5);
    room_text("bad");h_assert(!qw_paste(0) && qw_notice() && !qw_online(),"bad invite");
    h_assert(qw_field_for_mode(2,3)>=3 && qw_mode_for_field(2,3)==0 && !qw_host(1,3,0,10),"map compatibility");
    h_assert(qw_host(0,0,0,100) && !qw_can_start() && qw_capacity()==6,"six-player room");
    let first=qwr_id(1);room_reply(first);
    h_assert(qw_cancel_invite() && qw_invite(101) && !qw_paste(1),"stale reply");
    h_assert(!rtc__opened(first) && rtc_state(qwr_id(1))==RTC_GATHERING,"old peer cannot reopen");
    let i=1;
    while i<6 {
        if i>1 {h_assert(qw_invite(100+i),"invite next guest");}
        let id=qwr_id(i);room_reply(id);room_connect(id);
        h_assert(qn_humans()==i+1 && qw_player(i) && qnet_epoch(i)==id,"peer roster");
        i=i+1;
    }
    h_assert(qw_full() && !qw_invite(200) && qw_begin(),"full lobby starts");
    frame(16);h_assert(qw_live() && !qn_offline && qn_phase==4,"network match");
    check_slow_presenter(qwr_id(1));
    press(41);press(17);h_assert(!qw_room_step() && !qw_can_add(),"full match has no invite");press(40);
    rtc__incoming(qwr_id(4),127);frame(16);
    h_assert(!qnet_open(4) && qn_humans()==5,"short input drops only its sender");
    check_late_join();
    qw_room_leave();h_assert(!qw_online() && !qw_room_step() && !rtc__active(0),"leave and release");
    h_assert(qw_host(1,1,1,201) && qw_capacity()==3,"co-op room");
    let peer=qwr_id(1);room_reply(peer);room_connect(peer);
    h_assert(qw_begin() && !qn_bot(1) && qn_humans()==2,"friend replaced an ally");
    frame(32);rtc__end(peer,0);frame(32);
    h_assert(qn_phase==4 && qn_humans()==1 && qn_bot(1),"ally takes over immediately");
    press(41);press(17);let replacement=qwr_id(1);
    store64(qn_slot(1)+80,53);room_reply(replacement);room_connect(replacement);
    h_assert(!qn_bot(1) && load64(qn_slot(1)+80)==53 && qn_humans()==2,"late friend inherits ally health");
    h_assert(qw_invite(203),"invite another co-op friend");
    let last=qwr_id(2);room_reply(last);room_connect(last);
    h_assert(qw_full() && !qw_invite(204) && qw_resume(),"co-op stops at three humans");
    qw_room_leave();
    h_assert(qw_host(0,1,0,205),"competitive team room");
    peer=qwr_id(1);room_reply(peer);room_connect(peer);qw_begin();frame(32);
    press(41);press(17);click(222,510);
    h_assert(!qw_room_step() && !qw_invite(206) && !qw_can_add(),"competitive team rosters stay locked");
    qw_room_leave();
    h_assert(qw_host(4,3,0,202) && qw_capacity()==2,"duel capacity");
    let offer=room_description(qwr_id(1));qw_room_leave();
    room_text(h_cat("https://example.test/gameslop/laituri09/?arena=4#join=",offer));
    h_assert(qw_paste(0) && qw_field()==4 && qw_mode()==3,"join from complete link");
    let guest=qwr_id(0);
    h_assert(rtc__take(guest)==2 && room_description(guest) && h_equal(qw_room_step(),"reply"),"guest reply");
    frame(16);frame(12000);
    h_assert(qn_phase==2 && !qn_hello && qw_online(),"reply exchange can exceed packet timeout");
    rtc__opened(guest);frame(16);
    h_assert(qn_hello && rtc__front_size(guest)==128 && gui__u32(rtc__front(guest)+8)==qn_code,"guest hello");
    let control=gui__zero(qn_wire,128);gui__put32(control,QN_MAGIC);gui__put32(control+4,2);
    h_assert(qnet_send(0,control) && !qnet_send(0,control),"coalesce identical held controls");
    gui__put32(control+12,8);
    h_assert(qnet_send(0,control),"press forwarded immediately");
    frame(150);h_assert(qnet_send(0,control),"repeat held controls before timeout");
    gui__put32(control+16,4);
    h_assert(qnet_send(0,control) && qnet_send(0,control),"preserve consecutive tap events");
    rtc__end(guest,0);frame(16);
    h_assert(qw_notice() && !qw_online() && h_equal(qw_room_step(),"setup"),"host disconnect");
    qw_room_leave();rtc__attach(0);return 1;
}
