// Match the Courtyard, Vault, Ministry and Castle IDs in WizardWars.
fn catalog_wizardwars() {
    game("wizardwars","WizardWars","Spell combat","Single player","English",
        "Duel a rival wizard, turn a spell back with a parry or bring a castle wall down. Try Practice to learn the timing of a sword clash.",
        "wizard wars wizardwars magic arena action third-person duels bots solo practice sandbox battle royale survival capture the flag ctf boss dungeon swords");
    arena("Courtyard","Open dueling ground");
    arena("The Vault","Collapsible bridge");
    arena("The Ministry","Emerald atrium");
    arena("Castle Grounds","Villages and battlements");
    return publish_game();
}
