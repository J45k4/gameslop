// Four recent eliminations. Each row has a 64-bit lifetime in ms, six
// bytes (killer, victim, gun, headshot, both teams), then names at 16/32.
// Keep names with the event since another player may take a bot's place.
import "engine";

global Q_FEED_LIFE=5000;
global Q_FEED_ROWS=4;
global q_feed_data=0;
global q_feed_serial=0;

fn q_feed_reset() {
    if !q_feed_data {q_feed_data=alloc(Q_FEED_ROWS*48);}
    h_assert(q_feed_data>0,"kill feed storage");
    gui__zero(q_feed_data,Q_FEED_ROWS*48);q_feed_serial=0;return 1;
}
fn q_feed_slot(serial) {return q_feed_data+(serial%Q_FEED_ROWS)*48;}
fn q_feed_entry(age) {
    if age<0 || age>=Q_FEED_ROWS || age>=q_feed_serial {return 0;}
    let row=q_feed_slot(q_feed_serial-age);
    if !load64(row) {return 0;}
    return row;
}
fn q_feed_tick(dt) {
    let i=0;
    while i<Q_FEED_ROWS && i<q_feed_serial {
        let row=q_feed_slot(q_feed_serial-i);
        store64(row,en_max(0,load64(row)-dt));i=i+1;
    }
    return 1;
}
fn q_feed_push(killer,victim,gun,head) {
    q_feed_serial=q_feed_serial+1;
    let row=gui__zero(q_feed_slot(q_feed_serial),48);
    store64(row,Q_FEED_LIFE);
    store8(row+8,killer);store8(row+9,victim);store8(row+10,gun);store8(row+11,head);
    return row;
}
fn q_guard_kill(killer,victim,gun,head) {
    let row=q_feed_push(killer,victim,gun,head);
    let name=row+32;if killer {name=row+16;}
    en_copy(name,"Vartija ",8);store8(name+8,48+en_max(killer,victim));
    return 1;
}
