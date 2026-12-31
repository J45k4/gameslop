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
    h_assert(qwr_pending<0 && qw_can_start(),"joined and ready");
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
    rtc__incoming(qwr_id(4),127);frame(16);
    h_assert(!qnet_open(4) && qn_humans()==5,"short input drops only its sender");
    qw_room_leave();h_assert(!qw_online() && !qw_room_step() && !rtc__active(0),"leave and release");
    h_assert(qw_host(1,1,1,201) && qw_capacity()==3,"co-op room");
    let peer=qwr_id(1);room_reply(peer);room_connect(peer);
    h_assert(qw_begin() && !qn_bot(1) && qn_humans()==2,"friend replaced an ally");
    frame(32);rtc__end(peer,0);frame(32);
    h_assert(qn_phase==4 && qn_humans()==1 && qn_bot(1),"ally takes over immediately");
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
    rtc__end(guest,0);frame(16);
    h_assert(qw_notice() && !qw_online() && h_equal(qw_room_step(),"setup"),"host disconnect");
    qw_room_leave();rtc__attach(0);return 1;
}
