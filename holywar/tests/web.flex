// Use the actual mission simulation and collision data through the SDK's
// in-memory Wasm filesystem. No GPU or audio device is needed here.
import "../build/wasm/game/simulation.flex";

fn read_header(path,dst) {
    let fd=syscall(2,path,0,0,0,0,0);
    if fd<0 {return 0;}
    let n=syscall(0,fd,dst,256,0,0,0);
    syscall(3,fd,0,0,0,0,0);return n==256;
}
fn main() {
    if !read_header("assets/spire.mesh",spireHeader()) ||
       !read_header("assets/squad.mesh",squadHeader()) ||
       !read_header("assets/lander.mesh",landerHeader()) {return 1;}
    if !startEngine() || playMode()!=TITLE || !aboard {return 2;}
    if beginPlay()!=LIVE || !leaveTransport() || aboard {return 3;}
    let z=game_z(player);setInput(1);
    let i=0;while i<30 {simulate();i=i+1;}
    if game_z(player)>=z || missionTicks!=30 {return 4;}
    if togglePause()!=PAUSE {return 5;}
    simulate();
    if missionTicks!=30 || beginPlay()!=LIVE {return 6;}
    resetGame(TITLE);
    if beginRidge()!=LIVE || !marchAge || aboard {return 7;}
    return 0;
}
