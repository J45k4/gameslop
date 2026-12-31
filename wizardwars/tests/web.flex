// Link the same browser platform and actors as the shipping game. No graphics
// or network host is present in the SDK's in-memory Wasm runner.
import "../build/wasm/web/client.flex";

fn test_solo() {
    web_init();
    let id=DUEL;
    while id<=PRACTICE {
        let map=COURTYARD;
        while map<=CASTLE {
            if valid_arena(id,map) {
                solo_start(id,235,1,map);
                if rules!=id || arena_id!=map || humans!=1 || room_stage || tick || build!=1 {return 1;}
                if solo_advance(5000,0) || solo_advance(21667,0) || tick!=1 {return 2;}
                if id==DUEL && !living(actor(1)) {return 3;}
            }
            map=map+1;
        }
        id=id+1;
    }
    solo_start(SANDBOX,197,2,COURTYARD);
    let z=game_z(self());play_key(26,1);solo_advance(0,0);solo_advance(100000,0);play_key(26,0);
    if tick!=6 || game_z(self())>=z {return 4;}
    solo_advance(200000,1);solo_advance(1200000,0);
    if tick!=6 {return 5;}
    solo_advance(2200000,0);
    if tick!=14 {return 6;}
    solo_start(PRACTICE,125,0,VAULT);solo_advance(0,0);
    play_key(19,1);play_key(19,0);solo_advance(20000,0);
    if practice_current()!=1 {return 7;}
    let n=round_no;play_key(40,1);play_key(40,0);solo_advance(40000,0);
    if round_no!=n+1 || practice_current()!=1 {return 8;}
    solo_practice(DRILL_BLOCK,1);solo_advance(80000,0);
    if practice_current()!=DRILL_BLOCK || ability(self())!=METHUSELAH {return 9;}
    web_reset();solo_start(DUEL,9,0,CASTLE);
    if result || tick || !living(self()) || game_input_held(input) {return 10;}
    return 0;
}
