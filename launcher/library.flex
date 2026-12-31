// Slop Launcher state. Each HTML form has one game record. The saved
// integer stores the starting arena above a low-bit favorite flag.
global sl_filter=0;
global sl_query=0;
global sl_limit=256;
fn sl_search_buffer() {
    if !sl_query {sl_query=alloc(sl_limit+1);}
    return sl_query;
}
fn sl_filter_favorites(enabled) {sl_filter=enabled!=0;return sl_filter;}
fn sl_favorites() {return sl_filter;}
fn sl_add(terms,count,saved) {
    let g=alloc(24);
    if g<=0 || !terms || count<0 || saved<0 {return 0;}
    store64(g,terms);store64(g+8,count);
    if (saved>>1)>=count {saved=saved&1;}
    store64(g+16,saved);
    return g;
}
fn sl_settings(g) {return load64(g+16);}
fn sl_starred(g) {return sl_settings(g)&1;}
fn sl_toggle(g) {store64(g+16,sl_settings(g)^1);return sl_starred(g);}
fn sl_arena(g) {return sl_settings(g)>>1;}
fn sl_pick(g,id) {
    if id<0 || id>=load64(g+8) {return 0;}
    store64(g+16,id*2+sl_starred(g));return 1;
}
fn sl_lower(ch) {
    if ch>=65 && ch<=90 {return ch+32;}
    return ch;
}
fn sl_contains(text,word,n) {
    while load8(text) {
        let i=0;
        while i<n && load8(text+i) && sl_lower(load8(text+i))==sl_lower(load8(word+i)) {i=i+1;}
        if i==n {return 1;}
        text=text+1;
    }
    return 0;
}
fn sl_visible(g) {
    if sl_filter && !sl_starred(g) {return 0;}
    let s=sl_search_buffer();
    while load8(s) {
        if load8(s)<=32 {s=s+1;}
        else {
            let start=s;while load8(s)>32 {s=s+1;}
            if !sl_contains(load64(g),start,s-start) {return 0;}
        }
    }
    return 1;
}
fn sl_empty() {
    let p=sl_search_buffer();while load8(p) && load8(p)<=32 {p=p+1;}
    if load8(p) {return 1;}
    return 2;
}
