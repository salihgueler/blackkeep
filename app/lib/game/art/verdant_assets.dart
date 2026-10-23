import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart' show Vector2;
import 'package:flame/sprite.dart';

import '../../app/team_identity.dart';
import '../components/blackkeep_hero.dart';

class VerdantAssets {
  const VerdantAssets({
    required this.warden,
    required this.arcanist,
    required this.jesterWarden,
    required this.jesterArcanist,
    required this.ashGoblin,
    required this.bellEater,
    required this.defenses,
    required this.relics,
    required this.effects,
    required this.courtyard,
  });

  static Future<VerdantAssets> load(Images images) async {
    final loaded = await Future.wait(<Future<Image>>[
      images.load('verdant/warden.png'),
      images.load('verdant/arcanist.png'),
      images.load('verdant/jester_warden.png'),
      images.load('verdant/jester_arcanist.png'),
      images.load('verdant/ash_goblin.png'),
      images.load('verdant/bell_eater.png'),
      images.load('verdant/defenses.png'),
      images.load('verdant/relics.png'),
      images.load('verdant/effects.png'),
      images.load('verdant/courtyard.png'),
    ]);
    return VerdantAssets(
      warden: loaded[0],
      arcanist: loaded[1],
      jesterWarden: loaded[2],
      jesterArcanist: loaded[3],
      ashGoblin: loaded[4],
      bellEater: loaded[5],
      defenses: loaded[6],
      relics: loaded[7],
      effects: loaded[8],
      courtyard: loaded[9],
    );
  }

  final Image warden;
  final Image arcanist;
  final Image jesterWarden;
  final Image jesterArcanist;
  final Image ashGoblin;
  final Image bellEater;
  final Image defenses;
  final Image relics;
  final Image effects;
  final Image courtyard;

  Image heroSheet(HeroClass heroClass, HeroControl control) {
    final jester = control == HeroControl.jester;
    return switch ((heroClass, jester)) {
      (HeroClass.warden, false) => warden,
      (HeroClass.arcanist, false) => arcanist,
      (HeroClass.warden, true) => jesterWarden,
      (HeroClass.arcanist, true) => jesterArcanist,
    };
  }

  Sprite get courtyardSprite => Sprite(courtyard);

  Sprite defenseSprite(int index) => Sprite(
    defenses,
    srcPosition: Vector2(index * 80.0, 0),
    srcSize: Vector2(80, 80),
  );

  Sprite relicSprite(int index) => Sprite(
    relics,
    srcPosition: Vector2(index * 48.0, 0),
    srcSize: Vector2(48, 48),
  );
}
