class BellDirective {
  const BellDirective({
    required this.bell,
    required this.eventName,
    required this.objective,
    required this.spawnCount,
    required this.threatBudget,
  });

  final int bell;
  final String eventName;
  final String objective;
  final int spawnCount;
  final int threatBudget;
}

class BellmindDirector {
  const BellmindDirector();

  BellDirective forBell({
    required int bell,
    required int structuresBuilt,
    required int survivingHeroes,
  }) {
    if (bell == 8) {
      return structuresBuilt >= 2
          ? const BellDirective(
              bell: 8,
              eventName: 'THE SIEGE ANSWER',
              objective: 'Protect the defenses the Bellmind marked',
              spawnCount: 4,
              threatBudget: 14,
            )
          : const BellDirective(
              bell: 8,
              eventName: 'THE HUNTER ANSWERS',
              objective: 'Regroup before the hunter reaches you',
              spawnCount: 3,
              threatBudget: 12,
            );
    }

    return switch (bell) {
      1 => const BellDirective(
        bell: 1,
        eventName: 'THE WAKING',
        objective: 'Defeat the Ash Goblins',
        spawnCount: 0,
        threatBudget: 6,
      ),
      2 => const BellDirective(
        bell: 2,
        eventName: 'THE RUMOR',
        objective: 'Hold the courtyard and gather timber',
        spawnCount: 2,
        threatBudget: 8,
      ),
      3 => const BellDirective(
        bell: 3,
        eventName: 'THE CINDER',
        objective: 'Contain the cinder raiders',
        spawnCount: 3,
        threatBudget: 10,
      ),
      4 => const BellDirective(
        bell: 4,
        eventName: 'THE HUNT',
        objective: 'Keep both heroes standing',
        spawnCount: 3,
        threatBudget: 11,
      ),
      5 => const BellDirective(
        bell: 5,
        eventName: 'THE CHOICE',
        objective: 'Spend timber now or preserve it for the siege',
        spawnCount: 2,
        threatBudget: 10,
      ),
      6 => const BellDirective(
        bell: 6,
        eventName: 'THE UNQUIET',
        objective: 'Clear the returned dead',
        spawnCount: 4,
        threatBudget: 13,
      ),
      7 => const BellDirective(
        bell: 7,
        eventName: 'THE BREACH',
        objective: 'Defend the inner ward',
        spawnCount: 4,
        threatBudget: 15,
      ),
      9 => const BellDirective(
        bell: 9,
        eventName: 'THE RETREAT',
        objective: 'Open a path to the throne room',
        spawnCount: 5,
        threatBudget: 17,
      ),
      _ => BellDirective(
        bell: 10,
        eventName: survivingHeroes == 2 ? 'THE LAST BELL' : 'THE LAST STAND',
        objective: 'Survive the final toll',
        spawnCount: 5,
        threatBudget: 20,
      ),
    };
  }
}
