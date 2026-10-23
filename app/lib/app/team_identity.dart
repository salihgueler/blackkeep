enum TeamMode { friend, jester }

enum HeroClass {
  warden('Warden', 'Shield, control, and castle defense'),
  arcanist('Arcanist', 'Arcane range, blink, and elemental runes');

  const HeroClass(this.label, this.description);

  final String label;
  final String description;
}

class TeamDraft {
  const TeamDraft({
    required this.mode,
    required this.teamName,
    required this.playerOneName,
    required this.playerTwoName,
    required this.playerOneClass,
    required this.playerTwoClass,
  });

  final TeamMode mode;
  final String teamName;
  final String playerOneName;
  final String playerTwoName;
  final HeroClass playerOneClass;
  final HeroClass playerTwoClass;
}
