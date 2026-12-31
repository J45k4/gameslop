// Private, two-message signaling for a static host. The game version and
// random invitation ID bind a reply to the offer still on the host's screen.
import "encoding/base64.flex";

global qwr_text=0;
global qwr_nonce=0;
global qwr_enter=0;
// The host may play with an outstanding invite. Hiding this panel never
// releases its peer or starts a new round.
global qwr_panel=0;

fn qw_text_buffer() {
    if !qwr_text {qwr_text=alloc(45032);}
    return qwr_text;
}
fn qw_text_limit() {return 45000;}
fn qw_name_buffer() {return qw_text_buffer()+45000;}
fn qwr_bad(message) {qwr_notice=message;return 0;}
fn qw_clear_notice() {qwr_notice=0;return 1;}
fn qw_notice() {
    if !rtc_available() {return "This browser has no WebRTC support. You can still play solo.";}
    return qwr_notice;
}
fn qw_can_open() {return !q_mode && !qn_phase;}
fn qw_online() {return qnet_port!=0;}
fn qw_hosting() {return qw_online() && qn_host;}
fn qw_in_match() {return qw_online() && qn_phase==4;}
fn qw_room_open() {
    if !qw_can_open() {return 0;}
    qwr_notice=0;return qn_setup();
}
fn qw_room_leave() {
    q_web_room=0;qwr_enter=0;qwr_panel=0;qwr_notice=0;
    if qw_online() {qn_leave();}
    return 1;
}
fn qw_field() {
    if qw_online() {return qn_field;}
    if q_solo_mode==Q_TRAINING {return q_field_choice;}
    return q_chosen_field(q_solo_mode);
}
fn qw_mode() {
    if qw_online() {return qn_game;}
    if q_solo_mode<0 || q_solo_mode==Q_TRAINING {return 0;}
    return q_solo_mode;
}
fn qw_coop() {return qw_online() && qn_coop;}
fn qw_mode_for_field(field,game) {
    if field>=3 {return 3;}
    if game==3 {return 0;}
    return game;
}
fn qw_field_for_mode(field,game) {
    if (game==3)!=(field>=3) {return q_chosen_field(game);}
    return field;
}
fn qw_capacity_label(mode,coop) {
    if coop {return "Up to 3 players on one team. Bots fill the other seats.";}
    if mode==3 {return "2 players · One on one";}
    if mode {return "2–6 players · Two teams";}
    return "2–6 players · Free for all";
}
fn qw_lobby_label() {
    if qw_full() {return "Room full. Everyone is ready to play.";}
    if qw_can_start() {return "Start the match or invite another friend.";}
    return "Invite a friend to start the match.";
}
fn qw_capacity() {if qn_coop {return 3;}return qn_capacity();}
fn qw_player(i) {if !qn_present(i) || qn_bot(i) {return 0;}return qn_name(i);}
fn qw_self() {return qn_me;}
fn qw_full() {return qn_humans()>=qw_capacity();}
fn qw_can_start() {return qw_hosting() && qn_phase==3 && qn_humans()>=2;}
// qn_input accepts new players in deathmatch and on the human side of
// co-op. Competitive team rosters stay fixed while the match is running.
fn qw_can_add() {
    return qw_hosting() && qn_phase==4 && q_mode==2 && (qn_coop || !qn_game) && !qw_full();
}
fn qw_hide_invite() {
    if !qwr_panel {return 0;}
    qwr_panel=0;return 1;
}
fn qw_resume() {
    if !qw_hosting() || qn_phase!=4 || q_mode!=2 || !qw_hide_invite() {return 0;}
    return q_start();
}
fn qw_cancel_invite() {
    if !qw_hosting() || qwr_pending<1 {return 0;}
    qnet_drop(qwr_pending);qwr_notice=0;qwr_panel=0;return 1;
}
fn qw_invite(nonce) {
    if !qw_hosting() || qw_full() || qwr_pending>=0 {return 0;}
    if qn_phase!=3 && !(qwr_panel && qw_can_add()) {return 0;}
    let i=1;while i<6 && qwr_id(i) {i=i+1;}
    if i>=6 || !qwr_bind(i,rtc_offer(RTC_ORDERED)) {return qwr_bad("Could not create an invite. Try again.");}
    qwr_nonce=nonce;return 1;
}
fn qw_show_invite() {
    if !qw_can_add() {return 0;}
    qwr_panel=1;
    if qwr_pending<0 {qw_invite(syscall(108,0,0,0,0,0,0));}
    return 1;
}
fn qwr_valid_name() {
    let name=qw_name_buffer();let i=0;
    while i<14 && load8(name+i) {
        let c=load8(name+i);
        if c<32 || c>126 {return qwr_bad("Use A–Z, numbers, spaces or basic punctuation.");}
        i=i+1;
    }
    if !i || load8(name+i) {return qwr_bad("Enter a player name up to 14 characters long.");}
    return 1;
}
fn qw_host(field,game,coop,nonce) {
    if !qw_can_open() || !rtc_available() || !qwr_valid_name() {return 0;}
    if field<0 || field>4 || game<0 || game>3 || (field>=3)!=(game==3) {return qwr_bad("Choose a compatible arena.");}
    if game==3 {q_aim_choice=field;}else {q_field_choice=field;}
    qn_game=game;
    let code=100000+(nonce&0xffffffff)%900000;
    if !qn_create(1,code,qw_name_buffer()) {return qwr_bad("Could not create the room.");}
    if coop {qn_fill_coop(q_solo_team,q_difficulty);}
    q_web_room=0;return qw_invite(nonce);
}
fn qw_begin() {
    if !qw_can_start() {return 0;}
    qw_cancel_invite();qwr_notice=0;return qn_begin();
}
fn qw_enter() {
    if !qwr_enter || qn_phase!=4 {return 0;}
    qwr_enter=0;return q_start();
}

// One unpadded base64url record. Header: protocol, role, arena, mode,
// co-op flag, invitation ID, match code. The remainder is a complete SDP.
fn qw_signal() {
    let id=qwr_id(qwr_pending);let n=rtc_description_size(id);if !n {return 0;}
    let mark=m_mark();let data=m_take(20+n);
    gui__put32(data,QN_MAGIC);store8(data+4,2-qn_host);
    store8(data+5,qn_field);store8(data+6,qn_game);store8(data+7,qn_coop);
    store64(data+8,qwr_nonce);gui__put32(data+16,qn_code);
    bytes_copy(data+20,rtc_description(id),n);
    let code=enc_base64url(data,n+20);
    bytes_copy(qw_text_buffer(),code,enc_base64_length(n+20)+1);
    m_reset(mark);return qwr_text;
}
fn qwr_import(data,n,reply) {
    if !data || n<=20 || gui__u32(data)!=QN_MAGIC || load8(data+4)!=1+reply {
        return qwr_bad("Check that you pasted the complete invite or reply for this game.");
    }
    let field=load8(data+5);let mode=load8(data+6);let coop=load8(data+7);
    let nonce=load64(data+8);let code=gui__u32(data+16);
    if reply {
        if nonce!=qwr_nonce || code!=qn_code || field!=qn_field || mode!=qn_game || coop!=qn_coop {
            return qwr_bad("This reply is for a different invite. Ask for the latest reply.");
        }
        if !rtc_accept(qwr_id(qwr_pending),data+20,n-20) {return qwr_bad("Invalid reply. Copy the full reply code.");}
        qwr_notice=0;return 1;
    }
    if field>4 || mode>3 || (field>=3)!=(mode==3) || coop>1 || code<100000 || code>999999 {
        return qwr_bad("Invalid invite. Ask the host for a new link.");
    }
    let id=rtc_answer(RTC_ORDERED,data+20,n-20);
    if !id {return qwr_bad("Invalid invite. Copy the full link from the host.");}
    if !qn_join("WebRTC",1,code,qw_name_buffer()) {
        rtc_close(id);return qwr_bad("Could not join this room.");
    }
    qn_field=field;qn_game=mode;qn_coop=coop;qwr_nonce=nonce;q_web_room=0;
    return qwr_bind(0,id);
}
fn qw_paste(reply) {
    if !rtc_available() {return 0;}
    if reply {
        if !qw_hosting() || qwr_pending<1 || rtc_state(qwr_id(qwr_pending))!=RTC_WAITING {return 0;}
    }else if !qw_can_open() || !qwr_valid_name() {return 0;}
    let text=qw_text_buffer();
    let at=h_find(text,"#join=");if at>=0 {text=text+at+6;}
    let n=enc_base64url_size(text);
    if n<=20 || n>20+RTC_MAX_DESCRIPTION {return qwr_bad("Paste the full invite or reply and try again.");}
    let mark=m_mark();let ok=qwr_import(enc_base64url_decode(text),n,reply);
    m_reset(mark);return ok;
}
fn qw_room_step() {
    if q_web_room {return "setup";}
    if !qw_online() {return 0;}
    if qwr_enter {return "enter";}
    if qn_phase==5 || (qn_phase==4 && !qwr_panel) {return 0;}
    if qwr_panel && qwr_pending<0 {return "playing";}
    if qwr_pending<0 {if qn_host {return "lobby";}return "waiting";}
    let id=qwr_id(qwr_pending);
    if rtc_state(id)==RTC_GATHERING {if qn_host {return "inviting";}return "answering";}
    if rtc_description(id) {if qn_host {return "invite";}return "reply";}
    return "connecting";
}
fn qw_room_tick(previous) {
    if qn_phase!=4 {qwr_panel=0;}
    if qn_offline {return 0;}
    if qn_phase==1 {
        qn_leave();q_web_room=1;qwr_enter=0;
        if !qwr_notice {qwr_notice="The host stopped responding or declined the join. Ask for a new invite.";}
        return 0;
    }
    if qn_phase!=4 {qwr_enter=0;}
    if qn_phase==4 && previous!=4 && !qn_host {
        // Receiving a snapshot is not a user gesture for pointer lock.
        q_release();q_mode=2;qwr_enter=1;
    }
    if qwr_pending==0 && qn_phase>=3 {qwr_pending= -1;}
    if qwr_pending>0 && load64(qn_peer(qwr_pending)+16) {qwr_pending= -1;}
    // Drop only an unfinished offer on the results screen. If the last
    // opponent left, keep it usable in the waiting lobby instead.
    if qn_phase==5 && qwr_pending>0 {qw_cancel_invite();}
    return 1;
}
