// THESIS: Team formation is a shared oath recorded across an illuminated split folio, not a generic onboarding wizard.
// OWN-WORLD: Sooted stone, aged vellum, oxblood wax, tarnished brass, and ten bell marks define every control.
// STORY: Choose a friend or Jester, name the company, assign both classes, and seal the roster before entering Blackkeep.
// FIRST VIEWPORT: Title and bell count crown two equal folio leaves; the shared roster spans beneath them with one decisive seal action.
// FORM: Split Folio, selected from three structures. FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance.

import 'package:flutter/material.dart';

import '../app/blackkeep_theme.dart';
import '../app/team_identity.dart';
import '../data/repositories/ranked_run_repository.dart';
import '../data/services/blackkeep_backend_service.dart';
import 'game_screen.dart';
import 'leaderboard_screen.dart';

class TeamSetupScreen extends StatefulWidget {
  const TeamSetupScreen({super.key});

  @override
  State<TeamSetupScreen> createState() => _TeamSetupScreenState();
}

class _TeamSetupScreenState extends State<TeamSetupScreen> {
  final TextEditingController _teamController = TextEditingController();
  final TextEditingController _playerOneController = TextEditingController();
  final TextEditingController _playerTwoController = TextEditingController(
    text: 'Jester',
  );
  final FocusNode _teamFocus = FocusNode();
  late final BlackkeepBackendService _backendService;
  late final RankedRunRepository _rankedRepository;

  TeamMode _mode = TeamMode.jester;
  HeroClass _playerOneClass = HeroClass.warden;
  HeroClass _playerTwoClass = HeroClass.arcanist;
  String? _error;

  @override
  void initState() {
    super.initState();
    _backendService = BlackkeepBackendService.fromEnvironment();
    _rankedRepository = RankedRunRepository(service: _backendService);
  }

  @override
  void dispose() {
    _teamController.dispose();
    _playerOneController.dispose();
    _playerTwoController.dispose();
    _teamFocus.dispose();
    _backendService.close();
    super.dispose();
  }

  void _selectMode(TeamMode mode) {
    setState(() {
      _mode = mode;
      _error = null;
      if (mode == TeamMode.jester) {
        _playerTwoController.text = 'Jester';
      } else if (_playerTwoController.text.trim().toLowerCase() == 'jester') {
        _playerTwoController.clear();
      }
    });
  }

  void _sealRoster() {
    final teamName = _teamController.text.trim();
    final playerOne = _playerOneController.text.trim();
    final playerTwo = _mode == TeamMode.jester
        ? 'Jester'
        : _playerTwoController.text.trim();

    String? error;
    if (teamName.length < 2) {
      error = 'Give the company a name of at least two characters.';
    } else if (playerOne.length < 2) {
      error = 'Player one needs a name of at least two characters.';
    } else if (playerOne.toLowerCase() == 'jester') {
      error = 'Jester is reserved for the AI companion. Choose another player name.';
    } else if (_mode == TeamMode.friend && playerTwo.length < 2) {
      error = 'Player two needs a name of at least two characters.';
    } else if (_mode == TeamMode.friend &&
        playerTwo.toLowerCase() == 'jester') {
      error = 'Jester is reserved for the AI companion. Choose another player name.';
    } else if (_mode == TeamMode.friend &&
        playerOne.toLowerCase() == playerTwo.toLowerCase()) {
      error = 'The roster needs two distinct player names.';
    }

    if (error != null) {
      setState(() => _error = error);
      return;
    }

    final draft = TeamDraft(
      mode: _mode,
      teamName: teamName,
      playerOneName: playerOne,
      playerTwoName: playerTwo,
      playerOneClass: _playerOneClass,
      playerTwoClass: _playerTwoClass,
    );

    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) =>
            TeamSealedScreen(
              draft: draft,
              backendService: _backendService,
              rankedRepository: _rankedRepository,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutExpo,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.025),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _DungeonBackdrop(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 860;
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  compact ? 18 : 32,
                  compact ? 20 : 30,
                  compact ? 18 : 32,
                  36,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1160),
                    child: Column(
                      children: [
                        const _BellSequence(),
                        const SizedBox(height: 20),
                        Text(
                          'THE LAST BELL\nOF BLACKKEEP',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineLarge
                              ?.copyWith(
                                shadows: const [
                                  Shadow(
                                    color: Color(0xA6000000),
                                    offset: Offset(0, 3),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                        ),
                        const SizedBox(height: 12),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 620),
                          child: Text(
                            'The keep remembers every name. Choose who stands beside you when the tenth bell falls.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(color: BlackkeepColors.parchment),
                          ),
                        ),
                        SizedBox(height: compact ? 26 : 36),
                        if (compact)
                          Column(
                            children: [
                              _ModeLeaf(
                                mode: TeamMode.friend,
                                selected: _mode == TeamMode.friend,
                                onSelected: _selectMode,
                              ),
                              const SizedBox(height: 12),
                              _ModeLeaf(
                                mode: TeamMode.jester,
                                selected: _mode == TeamMode.jester,
                                onSelected: _selectMode,
                              ),
                            ],
                          )
                        else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _ModeLeaf(
                                  mode: TeamMode.friend,
                                  selected: _mode == TeamMode.friend,
                                  onSelected: _selectMode,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _ModeLeaf(
                                  mode: TeamMode.jester,
                                  selected: _mode == TeamMode.jester,
                                  onSelected: _selectMode,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 12),
                        _RosterPanel(
                          compact: compact,
                          mode: _mode,
                          teamController: _teamController,
                          playerOneController: _playerOneController,
                          playerTwoController: _playerTwoController,
                          teamFocus: _teamFocus,
                          playerOneClass: _playerOneClass,
                          playerTwoClass: _playerTwoClass,
                          error: _error,
                          onPlayerOneClassChanged: (value) =>
                              setState(() => _playerOneClass = value),
                          onPlayerTwoClassChanged: (value) =>
                              setState(() => _playerTwoClass = value),
                          onSeal: _sealRoster,
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => const LeaderboardScreen(),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: BlackkeepColors.bone,
                            side: const BorderSide(
                              color: BlackkeepColors.brass,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          child: const Text('ENTER THE HALL OF BELLS'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ModeLeaf extends StatelessWidget {
  const _ModeLeaf({
    required this.mode,
    required this.selected,
    required this.onSelected,
  });

  final TeamMode mode;
  final bool selected;
  final ValueChanged<TeamMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final isFriend = mode == TeamMode.friend;
    final accent = isFriend ? BlackkeepColors.ward : BlackkeepColors.candle;

    return Semantics(
      button: true,
      selected: selected,
      label: isFriend ? 'Play with a friend' : 'Play with Jester',
      child: Material(
        color: selected
            ? BlackkeepColors.parchment.withValues(alpha: 0.14)
            : BlackkeepColors.slate.withValues(alpha: 0.88),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(3),
          side: BorderSide(
            color: selected ? accent : BlackkeepColors.iron,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: () => onSelected(mode),
          focusColor: accent.withValues(alpha: 0.14),
          hoverColor: accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(3),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ModeSigil(mode: mode, color: accent),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isFriend
                                  ? 'PLAY WITH A FRIEND'
                                  : 'PLAY WITH JESTER',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutExpo,
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected ? accent : Colors.transparent,
                              border: Border.all(color: accent),
                              boxShadow: selected
                                  ? [
                                      BoxShadow(
                                        color: accent.withValues(alpha: 0.28),
                                        offset: const Offset(0, 2),
                                        blurRadius: 8,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Text(
                        isFriend
                            ? 'Two names. Two sets of keys. One company sworn to hold the keep.'
                            : 'You lead the company. Jester reads the field, follows orders, and fights as the second hero.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        isFriend
                            ? 'LOCAL KEYBOARD CO-OP'
                            : 'AI COMPANION · FIXED NAME',
                        style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DungeonBackdrop extends StatelessWidget {
  const _DungeonBackdrop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BlackkeepColors.deepStone,
        image: DecorationImage(
          image: AssetImage('assets/images/verdant/login_dungeon.png'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(Color(0xB8141A17), BlendMode.srcATop),
        ),
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0x99101614),
              Color(0x66101614),
              Color(0xCC080D0B),
            ],
          ),
        ),
        child: child,
      ),
    );
  }
}

class _RosterPanel extends StatelessWidget {
  const _RosterPanel({
    required this.compact,
    required this.mode,
    required this.teamController,
    required this.playerOneController,
    required this.playerTwoController,
    required this.teamFocus,
    required this.playerOneClass,
    required this.playerTwoClass,
    required this.error,
    required this.onPlayerOneClassChanged,
    required this.onPlayerTwoClassChanged,
    required this.onSeal,
  });

  final bool compact;
  final TeamMode mode;
  final TextEditingController teamController;
  final TextEditingController playerOneController;
  final TextEditingController playerTwoController;
  final FocusNode teamFocus;
  final HeroClass playerOneClass;
  final HeroClass playerTwoClass;
  final String? error;
  final ValueChanged<HeroClass> onPlayerOneClassChanged;
  final ValueChanged<HeroClass> onPlayerTwoClassChanged;
  final VoidCallback onSeal;

  @override
  Widget build(BuildContext context) {
    final memberFields = [
      _MemberFields(
        label: 'FIRST NAME ON THE ROSTER',
        nameController: playerOneController,
        heroClass: playerOneClass,
        onClassChanged: onPlayerOneClassChanged,
        hint: 'Your name',
      ),
      _MemberFields(
        label: mode == TeamMode.jester
            ? 'SECOND NAME · BOUND TO THE BELL'
            : 'SECOND NAME ON THE ROSTER',
        nameController: playerTwoController,
        heroClass: playerTwoClass,
        onClassChanged: onPlayerTwoClassChanged,
        hint: mode == TeamMode.jester ? 'Jester' : 'Friend name',
        nameEnabled: mode == TeamMode.friend,
      ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: BlackkeepColors.slate.withValues(alpha: 0.94),
        border: Border.all(
          color: BlackkeepColors.brass.withValues(alpha: 0.72),
        ),
        borderRadius: BorderRadius.circular(3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            offset: Offset(0, 8),
            blurRadius: 24,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(compact ? 18 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const _WaxSeal(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SEAL THE COMPANY ROSTER',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'This name follows the team into the Chronicle and Hall of Bells.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: teamController,
              focusNode: teamFocus,
              maxLength: 24,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'TEAM NAME',
                hintText: 'The Ashen Wardens',
                counterText: '',
              ),
            ),
            const SizedBox(height: 14),
            if (compact)
              Column(
                children: [
                  memberFields[0],
                  const SizedBox(height: 14),
                  memberFields[1],
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: memberFields[0]),
                  const SizedBox(width: 14),
                  Expanded(child: memberFields[1]),
                ],
              ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: error == null
                  ? const SizedBox(height: 18)
                  : Padding(
                      key: ValueKey(error),
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(
                        error!,
                        style: const TextStyle(
                          color: BlackkeepColors.fire,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 2),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: onSeal,
                style: FilledButton.styleFrom(
                  backgroundColor: BlackkeepColors.candle,
                  foregroundColor: BlackkeepColors.deepStone,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 26,
                    vertical: 18,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(3),
                  ),
                  shadowColor: Colors.black,
                  elevation: 5,
                ),
                child: const Text('SEAL THE ROSTER'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberFields extends StatelessWidget {
  const _MemberFields({
    required this.label,
    required this.nameController,
    required this.heroClass,
    required this.onClassChanged,
    required this.hint,
    this.nameEnabled = true,
  });

  final String label;
  final TextEditingController nameController;
  final HeroClass heroClass;
  final ValueChanged<HeroClass> onClassChanged;
  final String hint;
  final bool nameEnabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: BlackkeepColors.brass,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: nameController,
          enabled: nameEnabled,
          maxLength: 16,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'PLAYER NAME',
            hintText: hint,
            counterText: '',
            disabledBorder: const OutlineInputBorder(
              borderSide: BorderSide(color: BlackkeepColors.brass),
              borderRadius: BorderRadius.all(Radius.circular(3)),
            ),
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<HeroClass>(
          initialValue: heroClass,
          decoration: const InputDecoration(labelText: 'CLASS'),
          dropdownColor: BlackkeepColors.slate,
          items: [
            for (final item in HeroClass.values)
              DropdownMenuItem(value: item, child: Text(item.label)),
          ],
          onChanged: (value) {
            if (value != null) onClassChanged(value);
          },
        ),
        const SizedBox(height: 7),
        Text(
          heroClass.description,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _BellSequence extends StatelessWidget {
  const _BellSequence();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ten bells remain',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var index = 0; index < 10; index++) ...[
            Container(
              width: index == 9 ? 14 : 8,
              height: index == 9 ? 14 : 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: index == 9
                    ? BlackkeepColors.oxblood
                    : BlackkeepColors.brass,
                border: Border.all(
                  color: BlackkeepColors.candle.withValues(alpha: 0.52),
                ),
                boxShadow: index == 9
                    ? [
                        BoxShadow(
                          color: BlackkeepColors.oxblood.withValues(
                            alpha: 0.50,
                          ),
                          offset: const Offset(0, 2),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
            ),
            if (index < 9)
              Container(
                width: 19,
                height: 1,
                color: BlackkeepColors.brass.withValues(alpha: 0.46),
              ),
          ],
        ],
      ),
    );
  }
}

class _ModeSigil extends StatelessWidget {
  const _ModeSigil({required this.mode, required this.color});

  final TeamMode mode;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size.square(54),
      painter: _ModeSigilPainter(mode: mode, color: color),
    );
  }
}

class _ModeSigilPainter extends CustomPainter {
  const _ModeSigilPainter({required this.mode, required this.color});

  final TeamMode mode;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawCircle(size.center(Offset.zero), 25, stroke);
    if (mode == TeamMode.friend) {
      canvas.drawCircle(const Offset(19, 21), 6, stroke);
      canvas.drawCircle(const Offset(35, 21), 6, stroke);
      canvas.drawArc(
        const Rect.fromLTWH(10, 28, 18, 15),
        3.35,
        2.75,
        false,
        stroke,
      );
      canvas.drawArc(
        const Rect.fromLTWH(26, 28, 18, 15),
        3.35,
        2.75,
        false,
        stroke,
      );
    } else {
      final mask = Path()
        ..moveTo(13, 17)
        ..quadraticBezierTo(27, 10, 41, 17)
        ..lineTo(38, 35)
        ..quadraticBezierTo(27, 44, 16, 35)
        ..close();
      canvas.drawPath(mask, stroke);
      canvas.drawArc(
        const Rect.fromLTWH(17, 20, 8, 7),
        0.15,
        2.85,
        false,
        stroke,
      );
      canvas.drawArc(
        const Rect.fromLTWH(29, 20, 8, 7),
        0.15,
        2.85,
        false,
        stroke,
      );
      canvas.drawArc(
        const Rect.fromLTWH(21, 28, 12, 8),
        0.1,
        2.95,
        false,
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ModeSigilPainter oldDelegate) {
    return oldDelegate.mode != mode || oldDelegate.color != color;
  }
}

class _WaxSeal extends StatelessWidget {
  const _WaxSeal();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: BlackkeepColors.oxblood,
        border: Border.all(
          color: BlackkeepColors.candle.withValues(alpha: 0.46),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88000000),
            offset: Offset(0, 4),
            blurRadius: 9,
          ),
        ],
      ),
      child: const Text(
        'X',
        style: TextStyle(
          color: BlackkeepColors.bone,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class TeamSealedScreen extends StatefulWidget {
  const TeamSealedScreen({
    required this.draft,
    required this.backendService,
    required this.rankedRepository,
    super.key,
  });

  final TeamDraft draft;
  final BlackkeepBackendService backendService;
  final RankedRunRepository rankedRepository;

  @override
  State<TeamSealedScreen> createState() => _TeamSealedScreenState();
}

class _TeamSealedScreenState extends State<TeamSealedScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  bool _working = false;
  bool _authenticated = false;
  bool _awaitingCode = false;
  DailyChallenge? _challenge;
  String? _status;
  bool _statusIsError = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _authenticate({required bool create}) async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final email = _emailController.text.trim();
    if (username.length < 2 || password.length < 8) {
      setState(() {
        _status =
            'Enter a username and a password of at least eight characters.';
        _statusIsError = true;
      });
      return;
    }
    if (create && !email.contains('@')) {
      setState(() {
        _status = 'Enter an email address to receive your verification code.';
        _statusIsError = true;
      });
      return;
    }
    await _runAuthStep(
      create ? 'INSCRIBING YOUR ACCOUNT…' : 'VERIFYING YOUR SEAL…',
      () async {
        if (create) {
          final outcome = await widget.backendService.signUp(
            username,
            email,
            password,
          );
          return outcome == AuthOutcome.signedIn;
        }
        await widget.backendService.signIn(username, password);
        return true;
      },
    );
  }

  Future<void> _confirmCode() async {
    final username = _usernameController.text.trim();
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() {
        _status = 'Enter the verification code from your email.';
        _statusIsError = true;
      });
      return;
    }
    await _runAuthStep('CONFIRMING YOUR SEAL…', () async {
      await widget.backendService.confirmSignUp(username, code);
      return true;
    });
  }

  Future<void> _resendCode() async {
    final username = _usernameController.text.trim();
    await _runAuthStep('SENDING A NEW CODE…', () async {
      await widget.backendService.resendSignUpCode(username);
      return false;
    });
  }

  /// Runs one auth call. [step] returns true once the user is signed in;
  /// false means a verification code is still needed.
  Future<void> _runAuthStep(
    String workingStatus,
    Future<bool> Function() step,
  ) async {
    setState(() {
      _working = true;
      _status = workingStatus;
      _statusIsError = false;
    });
    try {
      final signedIn = await step();
      if (!signedIn) {
        if (!mounted) return;
        setState(() {
          _awaitingCode = true;
          _status =
              'A verification code was sent to your email. Enter it below.';
          _statusIsError = false;
        });
        return;
      }
      final challenge = await widget.backendService.getDailyChallenge();
      if (!mounted) return;
      setState(() {
        _authenticated = true;
        _awaitingCode = false;
        _challenge = challenge;
        _status = 'RANKED SEAL READY · DAILY ${challenge.date}';
        _statusIsError = false;
      });
    } on BackendRpcException catch (error) {
      if (!mounted) return;
      setState(() {
        if (error.name == 'UserNotConfirmedException') _awaitingCode = true;
        _status = '${error.message}. Check the account details and try again.';
        _statusIsError = true;
      });
    } on BackendTransportException {
      if (!mounted) return;
      setState(() {
        _status =
            'The Hall cannot be reached. You can still enter a local run.';
        _statusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _enterBlackkeep() async {
    if (_working) return;
    RankedRunSession? session;
    final challenge = _challenge;
    if (_authenticated && challenge != null) {
      setState(() {
        _working = true;
        _status = 'OPENING A VERIFIED RUN…';
        _statusIsError = false;
      });
      session = await widget.rankedRepository.tryStart(
        challengeId: challenge.challengeId,
        team: widget.draft,
      );
      if (!mounted) return;
      if (session == null) {
        setState(() {
          _status = 'The ranked seal failed. This run will remain local.';
          _statusIsError = true;
        });
      }
    }
    if (!mounted) return;
    setState(() => _working = false);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => GameScreen(
          draft: widget.draft,
          rankedRepository: widget.rankedRepository,
          rankedSession: session,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final backendConfigured = widget.backendService.isConfigured;
    return Scaffold(
      body: _DungeonBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 660),
                child: Column(
                  children: [
                    const _BellSequence(),
                    const SizedBox(height: 30),
                    const _WaxSeal(),
                    const SizedBox(height: 20),
                    Text(
                      widget.draft.teamName.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.draft.mode == TeamMode.jester
                          ? 'JESTER TEAM · ROSTER SEALED'
                          : 'FRIEND TEAM · ROSTER SEALED',
                      style: const TextStyle(
                        color: BlackkeepColors.brass,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: _SealedMember(
                            name: widget.draft.playerOneName,
                            heroClass: widget.draft.playerOneClass,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SealedMember(
                            name: widget.draft.playerTwoName,
                            heroClass: widget.draft.playerTwoClass,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _RankedSealPanel(
                      configured: backendConfigured,
                      authenticated: _authenticated,
                      working: _working,
                      usernameController: _usernameController,
                      passwordController: _passwordController,
                      emailController: _emailController,
                      codeController: _codeController,
                      awaitingCode: _awaitingCode,
                      status: _status,
                      statusIsError: _statusIsError,
                      onSignIn: () => _authenticate(create: false),
                      onCreate: () => _authenticate(create: true),
                      onConfirmCode: _confirmCode,
                      onResendCode: _resendCode,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'The first bell waits beyond the courtyard.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        FilledButton(
                          onPressed: _working ? null : _enterBlackkeep,
                          style: FilledButton.styleFrom(
                            backgroundColor: BlackkeepColors.candle,
                            foregroundColor: BlackkeepColors.deepStone,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 17,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          child: Text(
                            _working ? 'PREPARING…' : 'ENTER BLACKKEEP',
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _working
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: BlackkeepColors.bone,
                            side: const BorderSide(
                              color: BlackkeepColors.brass,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          child: const Text('RETURN TO THE ROSTER'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RankedSealPanel extends StatelessWidget {
  const _RankedSealPanel({
    required this.configured,
    required this.authenticated,
    required this.working,
    required this.usernameController,
    required this.passwordController,
    required this.emailController,
    required this.codeController,
    required this.awaitingCode,
    required this.status,
    required this.statusIsError,
    required this.onSignIn,
    required this.onCreate,
    required this.onConfirmCode,
    required this.onResendCode,
  });

  final bool configured;
  final bool authenticated;
  final bool working;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final TextEditingController emailController;
  final TextEditingController codeController;
  final bool awaitingCode;
  final String? status;
  final bool statusIsError;
  final VoidCallback onSignIn;
  final VoidCallback onCreate;
  final VoidCallback onConfirmCode;
  final VoidCallback onResendCode;

  @override
  Widget build(BuildContext context) {
    final effectiveStatus =
        status ??
        (configured
            ? 'Sign in to enter today’s ranked challenge, or continue locally.'
            : 'The Hall’s seal is offline. This run will be saved locally.');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BlackkeepColors.slate,
        border: Border.all(
          color: authenticated ? BlackkeepColors.ward : BlackkeepColors.iron,
        ),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              authenticated ? 'THE HALL’S SEAL IS READY' : 'THE HALL’S SEAL',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 7),
            Semantics(
              liveRegion: true,
              child: Text(
                effectiveStatus,
                style: TextStyle(
                  color: statusIsError
                      ? BlackkeepColors.fire
                      : authenticated
                      ? BlackkeepColors.ward
                      : BlackkeepColors.parchment,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (configured && !authenticated) ...[
              const SizedBox(height: 16),
              AutofillGroup(
                child: Column(
                  children: [
                    TextField(
                      controller: usernameController,
                      enabled: !working,
                      autofillHints: const <String>[AutofillHints.username],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'USERNAME'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: passwordController,
                      enabled: !working,
                      obscureText: true,
                      enableSuggestions: false,
                      autocorrect: false,
                      autofillHints: const <String>[AutofillHints.password],
                      onSubmitted: (_) => onSignIn(),
                      decoration: const InputDecoration(labelText: 'PASSWORD'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: emailController,
                      enabled: !working,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      autofillHints: const <String>[AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'EMAIL (NEW ACCOUNTS)',
                      ),
                    ),
                  ],
                ),
              ),
              if (awaitingCode) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: codeController,
                  enabled: !working,
                  keyboardType: TextInputType.number,
                  autocorrect: false,
                  autofillHints: const <String>[AutofillHints.oneTimeCode],
                  onSubmitted: (_) => onConfirmCode(),
                  decoration: const InputDecoration(
                    labelText: 'VERIFICATION CODE',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (awaitingCode) ...[
                    FilledButton(
                      onPressed: working ? null : onConfirmCode,
                      child: const Text('CONFIRM CODE'),
                    ),
                    OutlinedButton(
                      onPressed: working ? null : onResendCode,
                      child: const Text('RESEND CODE'),
                    ),
                  ] else ...[
                    FilledButton(
                      onPressed: working ? null : onSignIn,
                      child: const Text('SIGN IN'),
                    ),
                    OutlinedButton(
                      onPressed: working ? null : onCreate,
                      child: const Text('CREATE ACCOUNT'),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SealedMember extends StatelessWidget {
  const _SealedMember({required this.name, required this.heroClass});

  final String name;
  final HeroClass heroClass;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: BlackkeepColors.slate,
        border: Border.all(color: BlackkeepColors.iron),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        children: [
          Text(
            name.toUpperCase(),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            heroClass.label.toUpperCase(),
            style: const TextStyle(
              color: BlackkeepColors.candle,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
