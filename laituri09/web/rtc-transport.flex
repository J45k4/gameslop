// Same slots and wire records as transport.flex. One ordered data channel
// carries complete messages, so a partial or extra record is a protocol error.
import "webrtc";

global qnet_addr=0;
global qnet_port=0;
global qnet_error=0;
global qwr_peers=0;
global qwr_pending= -1;
global qwr_notice=0;
global qwr_last_input=0;
global qwr_last_send=0;

fn qwr_id(slot) {
    if !qwr_peers || slot<0 || slot>5 {return 0;}
    return load64(qwr_peers+slot*8);
}
fn qwr_bind(slot,id) {
    if !id {return 0;}
    if !slot {qwr_last_send=0;}
    store64(qwr_peers+slot*8,id);qwr_pending=slot;qwr_notice=0;return 1;
}
fn qnet_open(slot) {return rtc_state(qwr_id(slot))==RTC_OPEN;}
fn qnet_epoch(slot) {if qnet_open(slot) {return qwr_id(slot);}return 0;}
fn qnet_drop(slot) {
    let id=qwr_id(slot);
    if id {
        rtc_close(id);store64(qwr_peers+slot*8,0);
        if qwr_pending==slot {qwr_pending= -1;}
    }
    return 0;
}
fn qnet_stop() {
    let i=0;while i<6 {qnet_drop(i);i=i+1;}
    qnet_port=0;qnet_addr=0;return 0;
}
fn qnet_host(port) {
    if !rtc_available() {return 0;}
    if !qwr_peers {
        let p=alloc(48);if p<=0 {return 0;}
        qwr_peers=gui__zero(p,48);
    }
    qnet_addr="WebRTC";qnet_port=port;return 1;
}
fn qnet_join(address,port) {return qnet_host(port);}
fn qnet_send(slot,ptr) {
    if slot {return rtc_send(qwr_id(slot),ptr,QNT_FRAME);}
    // The ordered channel reliably delivers the last held controls. Send
    // changes and one-shot actions immediately, but only repeat unchanged
    // input as a heartbeat well inside the host's 500 ms release timeout.
    let now=gui_ticks();
    if !qwr_last_input {qwr_last_input=h_take(128);}
    if qwr_last_send && now-qwr_last_send<150 && gui__u32(ptr+4)==2 &&
       !gui__u32(ptr+16) && h_bytes(ptr,qwr_last_input,128) {return 0;}
    if !rtc_send(qwr_id(0),ptr,128) {return 0;}
    bytes_copy(qwr_last_input,ptr,128);qwr_last_send=now;return 1;
}
fn qnet_recv(slot,ptr) {
    let id=qwr_id(slot);let n=rtc_peek(id);if !n {return 0;}
    let size=128;if !slot {size=QNT_FRAME;}
    if n!=size {return qnet_drop(slot);}
    return rtc_receive(id,ptr,size)==size;
}
fn qwr_failure(id) {
    if rtc_error(id)==RTC_DESCRIPTION_ERROR {return "The connection details are invalid. Exchange a fresh invite and reply.";}
    if rtc_error(id)==RTC_CONNECTION_ERROR {return "Could not reach the other player. Try a new invite or the same Wi-Fi network.";}
    if rtc_state(id)==RTC_CLOSED {
        if !qn_host {return "The host disconnected. Ask for a new invite to play again.";}
        return "The other player disconnected.";
    }
    return "Connection lost. Ask for a new invite to reconnect.";
}
fn qnet_pump(now) {
    if !qn_host {
        let id=qwr_id(0);
        if !id || rtc_state(id)>=RTC_CLOSED {qwr_notice=qwr_failure(id);return 0;}
        // The player can take longer than the match timeout to share a reply.
        // Start the seven-second deadline once the first packet is sent.
        if !qn_hello {qn_received=now;}
        return 1;
    }
    let i=1;
    while i<6 {
        let id=qwr_id(i);
        if id && rtc_state(id)>=RTC_CLOSED {
            if qwr_pending==i {qwr_notice=qwr_failure(id);}
            qnet_drop(i);
        }
        i=i+1;
    }
    return 1;
}
