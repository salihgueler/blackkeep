import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/team_identity.dart';
import 'ai/bellmind_director.dart';
import 'art/verdant_assets.dart';
import 'components/ash_goblin.dart';
import 'components/bell_eater.dart';
import 'components/blackkeep_hero.dart';
import 'components/courtyard_component.dart';
import 'components/defense_components.dart';
import 'components/relic_pickup.dart';
import 'session/run_hud_state.dart';
import 'session/run_score.dart';

class BlackkeepWorld extends World {}

class BlackkeepGame extends FlameGame<BlackkeepWorld>
    with SingleGameInstance, KeyboardEvents {
  BlackkeepGame({required this.draft}) : super(world: BlackkeepWorld());

  static const double runDurationSeconds = 600;
  static const double bellDurationSeconds = 60;

  final TeamDraft draft;
  final BellmindDirector director = const BellmindDirector();
  final ValueNotifier<RunHudState> hudState = ValueNotifier<RunHudState>(
    const RunHudState.initial(),
  );
  final Set<LogicalKeyboardKey> _pressed = <LogicalKeyboardKey>{};
  final Set<LogicalKeyboardKey> _previousPressed = <LogicalKeyboardKey>{};
  final List<AshGoblin> enemies = <AshGoblin>[];
  final List<DefenseSocket> defenseSockets = <DefenseSocket>[];
  final List<DefenseStructure> defenses = <DefenseStructure>[];
  final List<RelicPickup> relics = <RelicPickup>[];

  late final RunScoreLedger scoreLedger;
  late final List<RelicDefinition> _relicDefinitions;
  late final VerdantAssets art;

  late final CourtyardComponent courtyard;
  late final BlackkeepHero playerOne;
  late final BlackkeepHero playerTwo;
  BellEater? boss;
  double _secondsRemaining = runDurationSeconds;
  int _lastDisplayedSecond = 600;
  int _simulationTick = 0;
  double _tickAccumulator = 0;
  int _defeatedEnemies = 0;
  int _spawnedEnemies = 0;
  int _scoredEnemySpawns = 0;
  int _reinforcementSerial = 0;
  double _reinforcementTimer = 4;
  int _currentBell = 1;
  bool _initialClearAwarded = false;
  bool _victory = false;
  late BellDirective _activeDirective;
  int _timber = 3;
  int _iron = 2;
  int _aether = 2;
  int _structuresBuilt = 0;
  String _relicName = 'NONE';
  final Set<String> _recoveredRelicIds = <String>{};
  final Set<RelicEffect> _activeRelicEffects = <RelicEffect>{};
  bool _unstruckBellReady = false;
  bool _mapShortcutReady = false;
  bool _gravediggerUsed = false;
  bool _mirrorCharge = false;
  double _hourglassSlowRemaining = 0;

  int get _score => scoreLedger.score;
  int get simulationTick => _simulationTick;
  List<RunScoreEvent> get scoreEvents => scoreLedger.events;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    scoreLedger = RunScoreLedger(await RunScoreRules.load());
    _relicDefinitions = await RelicDefinition.loadAll();
    art = await VerdantAssets.load(images);
    _recordScore(
      eventId: 'roomDiscovered:courtyard',
      type: 'roomDiscovered',
      actor: 'team',
      targetId: 'courtyard',
    );
    camera.viewfinder
      ..anchor = Anchor.topLeft
      ..position = Vector2.zero();
    _activeDirective = director.forBell(
      bell: 1,
      structuresBuilt: _structuresBuilt,
      survivingHeroes: 2,
    );

    courtyard = CourtyardComponent(
      arenaSize: size.clone(),
      backgroundSprite: art.courtyardSprite,
    );
    await world.add(courtyard);

    playerOne = BlackkeepHero(
      memberName: draft.playerOneName,
      heroClass: draft.playerOneClass,
      control: HeroControl.humanOne,
      arenaSize: () => size,
      spriteSheet: art.heroSheet(draft.playerOneClass, HeroControl.humanOne),
      position: Vector2(size.x * 0.43, size.y * 0.60),
    );
    await world.add(playerOne);

    playerTwo = BlackkeepHero(
      memberName: draft.playerTwoName,
      heroClass: draft.playerTwoClass,
      control: draft.mode == TeamMode.friend
          ? HeroControl.humanTwo
          : HeroControl.jester,
      arenaSize: () => size,
      spriteSheet: art.heroSheet(
        draft.playerTwoClass,
        draft.mode == TeamMode.friend
            ? HeroControl.humanTwo
            : HeroControl.jester,
      ),
      followTarget: () => playerOne.position,
      position: Vector2(size.x * 0.57, size.y * 0.60),
    );
    await world.add(playerTwo);

    await _addDefenseSocket('west', Vector2(size.x * 0.35, size.y * 0.42));
    await _addDefenseSocket('east', Vector2(size.x * 0.65, size.y * 0.42));
    await _addDefenseSocket('south', Vector2(size.x * 0.50, size.y * 0.72));

    await _spawnRelic(0, Vector2(size.x * 0.50, size.y * 0.50));

    await _spawnGoblin(Vector2(size.x * 0.22, size.y * 0.34));
    await _spawnGoblin(Vector2(size.x * 0.78, size.y * 0.34));
    await _spawnGoblin(Vector2(size.x * 0.50, size.y * 0.27));
    _publishHud();
  }

  Future<void> _addDefenseSocket(String socketId, Vector2 position) async {
    final socket = DefenseSocket(socketId: socketId, position: position);
    defenseSockets.add(socket);
    await world.add(socket);
  }

  Future<void> _spawnGoblin(Vector2 position, {bool awardsScore = true}) async {
    final scoreEligible = awardsScore && _scoredEnemySpawns < 80;
    if (scoreEligible) _scoredEnemySpawns++;
    final enemyId = 'ashGoblin:${_spawnedEnemies + 1}';
    late final AshGoblin goblin;
    goblin = AshGoblin(
      position: position,
      spriteSheet: art.ashGoblin,
      heroes: () => <BlackkeepHero>[playerOne, playerTwo],
      defenses: () => defenses,
      onContact: (hero) {
        _damageHero(hero, 1);
        _publishHud();
      },
      onDefenseContact: (defense) {
        defense.takeDamage(
          _activeRelicEffects.contains(RelicEffect.cinders) ? 2 : 1,
        );
        _publishHud();
      },
      onDefeated: () {
        _defeatedEnemies++;
        if (scoreEligible) {
          _recordScore(
            eventId: 'enemyDefeated:$enemyId',
            type: 'goblinDefeated',
            actor: 'team',
            targetId: enemyId,
          );
        }
        if (!_initialClearAwarded && _defeatedEnemies >= 3) {
          _initialClearAwarded = true;
          _recordScore(
            eventId: 'objectiveCleared:courtyard',
            type: 'courtyardCleared',
            actor: 'team',
            targetId: 'courtyard',
          );
          _triggerHourglassSlow();
        }
        if (awardsScore &&
            _activeRelicEffects.contains(RelicEffect.gravedigger) &&
            !_gravediggerUsed) {
          _gravediggerUsed = true;
          _spawnGoblin(goblin.position.clone(), awardsScore: false);
        }
        _publishHud();
      },
    );
    goblin.moveSpeed = _enemyMoveSpeed;
    enemies.add(goblin);
    _spawnedEnemies++;
    await world.add(goblin);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) courtyard.resize(size);
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    _pressed
      ..clear()
      ..addAll(keysPressed);
    return KeyEventResult.handled;
  }

  @override
  void update(double dt) {
    if (isLoaded) {
      _advanceScoreClock(dt);
      _updateHumanMovement();
      _handleAttacks();
      _handleBuilds();
      _handleRelics();
      _updateRelicEffects(dt);
      _updateJesterCombat();
      _updateRunClock(dt);
      _updateReinforcements(dt);
    }
    super.update(dt);
    _previousPressed
      ..clear()
      ..addAll(_pressed);
  }

  void _updateHumanMovement() {
    playerOne.setMovement(
      _axis(LogicalKeyboardKey.keyA, LogicalKeyboardKey.keyD),
      _axis(LogicalKeyboardKey.keyW, LogicalKeyboardKey.keyS),
    );
    if (draft.mode == TeamMode.friend) {
      playerTwo.setMovement(
        _axis(LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight),
        _axis(LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.arrowDown),
      );
    }
  }

  void _handleAttacks() {
    if (_justPressed(LogicalKeyboardKey.keyF)) _performAttack(playerOne);
    if (draft.mode == TeamMode.friend &&
        _justPressed(LogicalKeyboardKey.keyK)) {
      _performAttack(playerTwo);
    }
  }

  void _handleBuilds() {
    if (_justPressed(LogicalKeyboardKey.keyR)) {
      _buildNearest(playerOne, DefenseKind.barricade);
    }
    if (_justPressed(LogicalKeyboardKey.keyE)) {
      _buildNearest(playerOne, DefenseKind.ballista);
    }
    if (_justPressed(LogicalKeyboardKey.keyQ)) {
      _buildNearest(playerOne, DefenseKind.wardPylon);
    }
    if (draft.mode == TeamMode.friend) {
      if (_justPressed(LogicalKeyboardKey.keyO)) {
        _buildNearest(playerTwo, DefenseKind.barricade);
      }
      if (_justPressed(LogicalKeyboardKey.keyI)) {
        _buildNearest(playerTwo, DefenseKind.ballista);
      }
      if (_justPressed(LogicalKeyboardKey.keyU)) {
        _buildNearest(playerTwo, DefenseKind.wardPylon);
      }
    }
  }

  void _buildNearest(BlackkeepHero hero, DefenseKind kind) {
    if (!_canAfford(kind)) return;
    DefenseSocket? nearest;
    var closest = 110.0 * 110.0;
    for (final socket in defenseSockets) {
      if (socket.occupied) continue;
      final distance = hero.position.distanceToSquared(socket.position);
      if (distance < closest) {
        closest = distance;
        nearest = socket;
      }
    }
    if (nearest == null) return;
    void onDestroyed(DefenseStructure destroyed) {
      defenses.remove(destroyed);
      _publishHud();
    }

    final structure = switch (kind) {
      DefenseKind.barricade => Barricade(
        socket: nearest,
        onDestroyed: onDestroyed,
        sprite: art.defenseSprite(DefenseKind.barricade.index),
      ),
      DefenseKind.ballista => Ballista(
        socket: nearest,
        onDestroyed: onDestroyed,
        sprite: art.defenseSprite(DefenseKind.ballista.index),
        targets: _defenseTargets,
      ),
      DefenseKind.wardPylon => WardPylon(
        socket: nearest,
        onDestroyed: onDestroyed,
        sprite: art.defenseSprite(DefenseKind.wardPylon.index),
        targets: _defenseTargets,
      ),
    };
    defenses.add(structure);
    _spendFor(kind);
    _structuresBuilt++;
    _recordScore(
      eventId: 'defenseBuilt:${nearest.socketId}',
      type: 'barricadeBuilt',
      actor: hero.memberName,
      targetId: '${kind.name}:${nearest.socketId}',
    );
    world.add(structure);
    _publishHud();
  }

  bool _canAfford(DefenseKind kind) => switch (kind) {
    DefenseKind.barricade => _timber >= 1,
    DefenseKind.ballista => _timber >= 1 && _iron >= 1,
    DefenseKind.wardPylon => _timber >= 1 && _aether >= 1,
  };

  void _spendFor(DefenseKind kind) {
    _timber--;
    if (kind == DefenseKind.ballista) _iron--;
    if (kind == DefenseKind.wardPylon) _aether--;
  }

  Iterable<DefenseTarget> _defenseTargets() sync* {
    for (final enemy in enemies) {
      if (!enemy.isDefeated) yield enemy;
    }
    final activeBoss = boss;
    if (activeBoss != null && !activeBoss.isDefeated) yield activeBoss;
  }

  Future<void> _spawnRelic(int index, Vector2 position) async {
    if (index < 0 || index >= _relicDefinitions.length) return;
    final definition = _relicDefinitions[index];
    if (_recoveredRelicIds.contains(definition.id) ||
        relics.any((pickup) => pickup.definition.id == definition.id)) {
      return;
    }
    final pickup = RelicPickup(
      definition: definition,
      position: position,
      sprite: art.relicSprite(index),
      onCollected: _collectRelic,
    );
    relics.add(pickup);
    await world.add(pickup);
  }

  void _handleRelics() {
    if (_justPressed(LogicalKeyboardKey.keyT)) {
      _collectNearestRelic(playerOne, 90);
    }
    if (draft.mode == TeamMode.friend &&
        _justPressed(LogicalKeyboardKey.keyP)) {
      _collectNearestRelic(playerTwo, 90);
    } else if (draft.mode == TeamMode.jester) {
      _collectNearestRelic(playerTwo, 58);
    }
  }

  void _collectNearestRelic(BlackkeepHero hero, double range) {
    RelicPickup? nearest;
    var closest = range * range;
    for (final pickup in relics) {
      if (pickup.collected) continue;
      final distance = hero.position.distanceToSquared(pickup.position);
      if (distance < closest) {
        closest = distance;
        nearest = pickup;
      }
    }
    nearest?.collect();
  }

  void _collectRelic(RelicDefinition definition) {
    if (!_recoveredRelicIds.add(definition.id)) return;
    _activeRelicEffects.add(definition.effect);
    _relicName = '${definition.name} (${_recoveredRelicIds.length}/8)';
    _recordScore(
      eventId: 'relicRecovered:${definition.id}',
      type: 'relicRecovered',
      actor: 'team',
      targetId: definition.id,
    );
    switch (definition.effect) {
      case RelicEffect.trueNames:
        _refreshEnemySpeeds();
      case RelicEffect.cinders:
        break;
      case RelicEffect.sharedFate:
        break;
      case RelicEffect.hourglass:
        _triggerHourglassSlow();
      case RelicEffect.silence:
        _unstruckBellReady = true;
      case RelicEffect.gravedigger:
        break;
      case RelicEffect.mirror:
        _mirrorCharge = true;
      case RelicEffect.shortcut:
        _mapShortcutReady = true;
    }
    _publishHud();
  }

  double get _enemyMoveSpeed {
    if (_hourglassSlowRemaining > 0) return 44;
    if (_activeRelicEffects.contains(RelicEffect.trueNames)) return 58;
    return 72;
  }

  void _triggerHourglassSlow() {
    if (!_activeRelicEffects.contains(RelicEffect.hourglass)) return;
    _hourglassSlowRemaining = 20;
    _refreshEnemySpeeds();
  }

  void _updateRelicEffects(double dt) {
    if (_hourglassSlowRemaining <= 0) return;
    final before = _hourglassSlowRemaining;
    _hourglassSlowRemaining = (_hourglassSlowRemaining - dt).clamp(0, 20);
    if (before > 0 && _hourglassSlowRemaining == 0) _refreshEnemySpeeds();
  }

  void _refreshEnemySpeeds() {
    for (final enemy in enemies) {
      if (!enemy.isDefeated) enemy.moveSpeed = _enemyMoveSpeed;
    }
  }

  void _updateJesterCombat() {
    if (draft.mode != TeamMode.jester || playerTwo.isDown) return;
    AshGoblin? nearest;
    var closest = double.infinity;
    for (final enemy in enemies) {
      if (enemy.isDefeated) continue;
      final distance = playerTwo.position.distanceToSquared(enemy.position);
      if (distance < closest) {
        closest = distance;
        nearest = enemy;
      }
    }
    if (nearest != null && closest <= 92 * 92) {
      playerTwo.facing.setFrom(
        (nearest.position - playerTwo.position).normalized(),
      );
      _performAttack(playerTwo);
      return;
    }
    final activeBoss = boss;
    if (activeBoss != null &&
        !activeBoss.isDefeated &&
        playerTwo.position.distanceToSquared(activeBoss.position) <=
            118 * 118) {
      playerTwo.facing.setFrom(
        (activeBoss.position - playerTwo.position).normalized(),
      );
      _performAttack(playerTwo);
    }
  }

  void _performAttack(BlackkeepHero hero) {
    if (!hero.beginAttack()) return;
    var range = hero.heroClass == HeroClass.warden ? 78.0 : 98.0;
    var damage = hero.heroClass == HeroClass.warden ? 2 : 1;
    if (_activeRelicEffects.contains(RelicEffect.cinders)) {
      range += 14;
      damage++;
    }
    for (final enemy in enemies) {
      if (enemy.isDefeated) continue;
      final delta = enemy.position - hero.position;
      if (delta.length2 > range * range || delta.length2 == 0) continue;
      if (hero.facing.dot(delta.normalized()) < -0.15) continue;
      enemy.takeDamage(damage);
    }
    final activeBoss = boss;
    if (activeBoss != null && !activeBoss.isDefeated) {
      final delta = activeBoss.position - hero.position;
      if (delta.length2 <= range * range &&
          delta.length2 > 0 &&
          hero.facing.dot(delta.normalized()) >= -0.15) {
        activeBoss.takeDamage(damage);
        _publishHud();
      }
    }
  }

  void _updateReinforcements(double dt) {
    if (_victory || _secondsRemaining <= 0) return;
    _reinforcementTimer -= dt;
    if (_reinforcementTimer > 0) return;

    final activeEnemies = enemies.where((enemy) => !enemy.isDefeated).length;
    final maximumActive = 5 + _currentBell * 2;
    if (activeEnemies >= maximumActive) {
      _reinforcementTimer = 0.75;
      return;
    }

    final burstSize = _currentBell >= 7 ? 2 : 1;
    final availableSlots = maximumActive - activeEnemies;
    final toSpawn = burstSize < availableSlots ? burstSize : availableSlots;
    for (var index = 0; index < toSpawn; index++) {
      final serial = _reinforcementSerial++;
      final lane = (serial + _currentBell) % 3;
      final x = lane == 0
          ? size.x * 0.18
          : lane == 1
          ? size.x * 0.50
          : size.x * 0.82;
      final y = 96.0 + (serial % 2) * 34;
      _spawnGoblin(Vector2(x, y));
    }

    _reinforcementTimer = (7.0 - _currentBell * 0.42).clamp(2.4, 6.6);
  }

  void _updateRunClock(double dt) {
    _secondsRemaining = (_secondsRemaining - dt).clamp(0, runDurationSeconds);
    final wholeSecond = _secondsRemaining.ceil();
    if (wholeSecond == _lastDisplayedSecond) return;
    _lastDisplayedSecond = wholeSecond;
    final elapsed = runDurationSeconds - _secondsRemaining;
    final bell = (elapsed ~/ bellDurationSeconds + 1).clamp(1, 10);
    if (bell != _currentBell) {
      _currentBell = bell;
      _startBell(bell);
    }
    _publishHud();
  }

  void _startBell(int bell) {
    _reinforcementTimer = 1.5;
    _activeDirective = director.forBell(
      bell: bell,
      structuresBuilt: _structuresBuilt,
      survivingHeroes: (playerOne.isDown ? 0 : 1) + (playerTwo.isDown ? 0 : 1),
    );
    if (_activeRelicEffects.contains(RelicEffect.mirror)) {
      _mirrorCharge = true;
    }
    if (bell >= 2 && bell <= 8) {
      final relicIndex = bell - 1;
      final lane = relicIndex % 3;
      final x = lane == 0
          ? size.x * 0.28
          : lane == 1
          ? size.x * 0.50
          : size.x * 0.72;
      final y = size.y * (relicIndex.isEven ? 0.48 : 0.68);
      _spawnRelic(relicIndex, Vector2(x, y));
    }
    if (bell == 10 && boss == null) _spawnBoss();
    var spawnCount = _activeDirective.spawnCount;
    if (_unstruckBellReady) {
      spawnCount = 0;
      _unstruckBellReady = false;
    } else if (_mapShortcutReady) {
      spawnCount = spawnCount > 2 ? spawnCount - 2 : 0;
      _mapShortcutReady = false;
    }
    for (var index = 0; index < spawnCount; index++) {
      final lane = (index + bell) % 3;
      final x = lane == 0
          ? size.x * 0.18
          : lane == 1
          ? size.x * 0.50
          : size.x * 0.82;
      final y = 118.0 + (index % 2) * 42;
      _spawnGoblin(Vector2(x, y));
    }
  }

  void _spawnBoss() {
    late final BellEater bellEater;
    bellEater = BellEater(
      position: Vector2(size.x * 0.50, 150),
      spriteSheet: art.bellEater,
      heroes: () => <BlackkeepHero>[playerOne, playerTwo],
      defenses: () => defenses,
      siegeAnswer: _structuresBuilt >= 2,
      onHeroContact: (hero) {
        _damageHero(hero, 1);
        _publishHud();
      },
      onDefenseContact: (defense) {
        defense.takeDamage(
          _activeRelicEffects.contains(RelicEffect.cinders) ? 3 : 2,
        );
        _publishHud();
      },
      onDefeated: () {
        _victory = true;
        _recordScore(
          eventId: 'bossDefeated:bellEater',
          type: 'bossDefeated',
          actor: 'team',
          targetId: 'bellEater',
        );
        _publishHud();
      },
    );
    boss = bellEater;
    world.add(bellEater);
  }

  void _publishHud() {
    final elapsed = runDurationSeconds - _secondsRemaining;
    final bell = (elapsed ~/ bellDurationSeconds + 1).clamp(1, 10);
    final remaining = _spawnedEnemies - _defeatedEnemies;
    hudState.value = RunHudState(
      bell: bell,
      secondsRemaining: _secondsRemaining.ceil(),
      score: _score,
      objective: _victory
          ? 'Blackkeep survives the final toll'
          : remaining > 0
          ? '${_activeDirective.objective} ($remaining)'
          : _activeDirective.objective,
      jesterStance: draft.mode == TeamMode.jester
          ? (remaining > 0 ? 'ENGAGE' : 'FOLLOW')
          : 'HUMAN',
      playerOneHealth: playerOne.health,
      playerTwoHealth: playerTwo.health,
      enemiesRemaining: remaining,
      valorRank: scoreLedger.valorRank.label,
      timber: _timber,
      iron: _iron,
      aether: _aether,
      structuresBuilt: defenses.length,
      bellEvent: _activeDirective.eventName,
      threatBudget: _activeDirective.threatBudget,
      relicName: _relicName,
      bossHealth: boss?.health ?? 0,
      bossActive: boss != null && !(boss?.isDefeated ?? true),
      victory: _victory,
    );
  }

  void _advanceScoreClock(double dt) {
    _tickAccumulator += dt.clamp(0, 0.25);
    const tickSeconds = 1 / 60;
    while (_tickAccumulator >= tickSeconds) {
      _tickAccumulator -= tickSeconds;
      _simulationTick++;
    }
    scoreLedger.advanceToTick(_simulationTick);
  }

  void _damageHero(BlackkeepHero hero, int amount) {
    if (_mirrorCharge) {
      _mirrorCharge = false;
      return;
    }
    var recipient = hero;
    if (_activeRelicEffects.contains(RelicEffect.sharedFate)) {
      final partner = identical(hero, playerOne) ? playerTwo : playerOne;
      if (!partner.isDown && partner.health > hero.health) recipient = partner;
    }
    final wasDown = recipient.isDown;
    recipient.takeDamage(amount);
    if (!wasDown && recipient.isDown) {
      _recordScore(
        eventId: 'heroDown:${recipient.memberName}',
        type: 'heroDown',
        actor: recipient.memberName,
        targetId: recipient.memberName,
      );
    }
  }

  void _recordScore({
    required String eventId,
    required String type,
    required String actor,
    required String targetId,
  }) {
    scoreLedger.record(
      eventId: eventId,
      tick: _simulationTick,
      type: type,
      actor: actor,
      targetId: targetId,
    );
  }

  bool _justPressed(LogicalKeyboardKey key) {
    return _pressed.contains(key) && !_previousPressed.contains(key);
  }

  double _axis(LogicalKeyboardKey negative, LogicalKeyboardKey positive) {
    return (_pressed.contains(negative) ? -1.0 : 0.0) +
        (_pressed.contains(positive) ? 1.0 : 0.0);
  }

  @override
  void onRemove() {
    hudState.dispose();
    super.onRemove();
  }
}
