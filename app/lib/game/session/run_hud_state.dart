class RunHudState {
  const RunHudState({
    required this.bell,
    required this.secondsRemaining,
    required this.score,
    required this.objective,
    required this.jesterStance,
    required this.playerOneHealth,
    required this.playerTwoHealth,
    required this.enemiesRemaining,
    required this.valorRank,
    required this.timber,
    required this.iron,
    required this.aether,
    required this.structuresBuilt,
    required this.bellEvent,
    required this.threatBudget,
    required this.relicName,
    required this.bossHealth,
    required this.bossActive,
    required this.victory,
  });

  const RunHudState.initial()
    : bell = 1,
      secondsRemaining = 600,
      score = 0,
      objective = 'Defeat the Ash Goblins',
      jesterStance = 'FOLLOW',
      playerOneHealth = 5,
      playerTwoHealth = 5,
      enemiesRemaining = 3,
      valorRank = 'STEADY',
      timber = 3,
      iron = 2,
      aether = 2,
      structuresBuilt = 0,
      bellEvent = 'THE WAKING',
      threatBudget = 6,
      relicName = 'NONE',
      bossHealth = 0,
      bossActive = false,
      victory = false;

  final int bell;
  final int secondsRemaining;
  final int score;
  final String objective;
  final String jesterStance;
  final int playerOneHealth;
  final int playerTwoHealth;
  final int enemiesRemaining;
  final String valorRank;
  final int timber;
  final int iron;
  final int aether;
  final int structuresBuilt;
  final String bellEvent;
  final int threatBudget;
  final String relicName;
  final int bossHealth;
  final bool bossActive;
  final bool victory;

  String get formattedTime {
    final minutes = secondsRemaining ~/ 60;
    final seconds = secondsRemaining % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String get bellRoman => switch (bell) {
    1 => 'I',
    2 => 'II',
    3 => 'III',
    4 => 'IV',
    5 => 'V',
    6 => 'VI',
    7 => 'VII',
    8 => 'VIII',
    9 => 'IX',
    _ => 'X',
  };
}
