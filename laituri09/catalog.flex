// Browser arena IDs are the zero-based order used by quay_field().
fn catalog_laituri09() {
    game("laituri09","Laituri 09","First-person shooter","1–6 players","Finnish",
        "Face the dock patrol solo or invite friends to five arenas. Team up against bots, rescue hostages or settle a rivalry in a duel.",
        "fps single player solo multiplayer online co-op webrtc bots vartijat dm deathmatch pommi bomb panttivangit hostages aim duel 1v1 harjoitus training");
    multiplayer();
    arena("Satama","Cargo port");
    arena("Valimo","Foundry");
    arena("Kasvihuone","Greenhouse");
    arena("Halli","Training hall · Aim 1v1");
    arena("Tutka","Radar station · Aim 1v1");
    arena("Ampumarata","Shooting range");
    download("windows","Windows","x64","Laituri09-windows-x64.zip");
    download("linux","Linux","x64","Laituri09-linux-x64.tar.gz");
    download("macos","macOS","Apple silicon","Laituri09-macos-arm64.zip");
    return publish_game();
}
