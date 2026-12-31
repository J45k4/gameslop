import "scripts/lib/host.flex";
import "../library.flex";

fn search(s) {
    let p=sl_search_buffer();
    h_assert(h_len(s)<=sl_limit,"test search too long");
    return h_copy(p,s,h_len(s)+1);
}
fn main() {
    let a=sl_add("Laituri 09 First-person shooter Satama FPS",5,0);
    let b=sl_add("Another game",0,1);
    h_assert(a && b && sl_visible(a) && sl_visible(b),"initial library");
    search("  SaTaMa    09 ");h_assert(sl_visible(a) && !sl_visible(b),"search words in any order");
    search("fps");h_assert(sl_visible(a) && !sl_visible(b),"keyword");
    search("laituri nope");h_assert(!sl_visible(a) && sl_empty()==1,"no results");
    search("   ");sl_filter_favorites(1);
    h_assert(!sl_visible(a) && sl_visible(b) && sl_empty()==2,"favorites filter");
    h_assert(sl_toggle(a) && sl_visible(a) && sl_pick(a,4) && sl_starred(a),"star and choose arena");
    h_assert(!sl_pick(a,5) && !sl_pick(a,-1) && sl_arena(a)==4 && !sl_pick(b,0),"arena limits");
    let restored=sl_add("Laituri 09",5,sl_settings(a));
    h_assert(sl_starred(restored) && sl_arena(restored)==4,"preferences restored");
    h_assert(sl_settings(sl_add("Laituri 09",3,sl_settings(a)))==1,"removed arena");
    h_assert(!sl_toggle(a) && !sl_visible(a) && sl_arena(a)==4,"unstar preserves arena");
    sl_filter_favorites(0);h_assert(sl_visible(a) && sl_visible(b),"all games");
    h_print(1,"Library tests passed\n");return 0;
}
