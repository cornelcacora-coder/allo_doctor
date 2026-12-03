import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/buttons3d.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'welcome_model.dart';
export 'welcome_model.dart';

class WelcomeWidget extends StatefulWidget {
  const WelcomeWidget({super.key});

  static String routeName = 'Welcome';
  static String routePath = '/welcome';

  @override
  State<WelcomeWidget> createState() => _WelcomeWidgetState();
}

class _WelcomeWidgetState extends State<WelcomeWidget> {
  late WelcomeModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const Color _primaryGreen = Color(0xFF007560);

  final List<Map<String, dynamic>> _slides = [
    {
      'image': 'assets/images/medecin.png',
      'focus': Alignment(0.0, -0.75),
      'badge': 'Plateforme Médicale Agréée',
      'title': 'Bienvenue sur\nAllô Docteur',
      'subtitle': 'Votre santé connectée, partout et en toute sérénité au Congo.',
      'features': [
        (FontAwesomeIcons.userDoctor, 'Consultez\nun médecin'),
        (FontAwesomeIcons.heartPulse, 'Soins\nrapides'),
        (FontAwesomeIcons.shieldHeart, 'En toute\nsécurité'),
      ],
    },
    {
      'image': 'assets/images/teleconsultation.jpg',
      'focus': Alignment(0.0, 0.0),
      'badge': 'Soins à Distance',
      'title': 'Téléconsultations\n24h/24 & 7j/7',
      'subtitle': 'Consultez des médecins généralistes et spécialistes en visio sécurisée où que vous soyez.',
      'features': [
        (FontAwesomeIcons.video, 'Consultation\nvidéo'),
        (FontAwesomeIcons.clock, 'Disponible\n24h/24'),
        (FontAwesomeIcons.stethoscope, 'Médecins\nqualifiés'),
      ],
    },
    {
      'image': 'assets/images/pharmacie_consultation.jpg',
      'focus': Alignment(0.35, -0.2),
      'badge': 'Services Intégrés',
      'title': 'Pharmacies &\nLaboratoires',
      'subtitle': 'Commandez vos médicaments, faites-vous livrer et planifiez vos analyses facilement.',
      'features': [
        (FontAwesomeIcons.pills, 'Médicaments\nen ligne'),
        (FontAwesomeIcons.flaskVial, 'Analyses\nmédicales'),
        (FontAwesomeIcons.motorcycle, 'Livraison\nrapide'),
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => WelcomeModel());
  }

  @override
  void dispose() {
    _pageController.dispose();
    _model.dispose();
    super.dispose();
  }

  void _goToIntro() => context.goNamed(IntroWidget.routeName);

  void _next() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    } else {
      _goToIntro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 820;

    // Photos plein écran, cadrées sur le sujet, avec un lent zoom (effet « vivant »).
    final images = PageView.builder(
      controller: _pageController,
      itemCount: _slides.length,
      onPageChanged: (i) => setState(() => _currentPage = i),
      itemBuilder: (context, index) => _KenBurnsImage(
        asset: _slides[index]['image'] as String,
        focus: _slides[index]['focus'] as Alignment,
        active: index == _currentPage,
      ),
    );

    final content = _SlideContent(
      slide: _slides[_currentPage],
      index: _currentPage,
      total: _slides.length,
      onNext: _next,
      onDotTap: (i) => _pageController.animateToPage(i,
          duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic),
    );

    final scrim = const IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.22, 0.48, 0.72, 1.0],
            colors: [
              Color(0x66000000),
              Color(0x00000000),
              Color(0x0003261E),
              Color(0xD903261E),
              Color(0xFA03261E),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: const Color(0xFF03261E),
      body: Stack(
        fit: StackFit.expand,
        children: [
          images,
          scrim,
          SafeArea(
            child: Column(
              children: [
                _topBar(),
                const Spacer(),
                Align(
                  alignment: wide ? Alignment.bottomLeft : Alignment.bottomCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(wide ? 56 : 24, 0, 24, wide ? 48 : 18),
                      child: content,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: Image.asset('assets/images/Logo_Mini-removebg-preview.png', width: 22, height: 22),
          ),
          const SizedBox(width: 8),
          Text('Allô Docteur',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                shadows: const [Shadow(color: Color(0x66000000), blurRadius: 8)],
              )),
          const Spacer(),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 250),
            opacity: _currentPage < _slides.length - 1 ? 1 : 0,
            child: TextButton3D(
              onPressed: _currentPage < _slides.length - 1 ? _goToIntro : null,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: StadiumBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.35))),
              ),
              child: Text('Passer', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Image plein écran qui zoome lentement quand la page est active.
class _KenBurnsImage extends StatelessWidget {
  const _KenBurnsImage({required this.asset, required this.focus, required this.active});
  final String asset;
  final Alignment focus;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: TweenAnimationBuilder<double>(
        key: ValueKey('$asset-$active'),
        tween: Tween(begin: 1.0, end: active ? 1.08 : 1.0),
        duration: const Duration(seconds: 8),
        curve: Curves.easeOut,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, alignment: focus, child: child),
        child: Image.asset(asset, fit: BoxFit.cover, alignment: focus),
      ),
    );
  }
}

class _SlideContent extends StatelessWidget {
  const _SlideContent({
    required this.slide,
    required this.index,
    required this.total,
    required this.onNext,
    required this.onDotTap,
  });
  final Map<String, dynamic> slide;
  final int index;
  final int total;
  final VoidCallback onNext;
  final ValueChanged<int> onDotTap;

  static const _mint = Color(0xFF00C896);

  @override
  Widget build(BuildContext context) {
    final features = slide['features'] as List<(FaIconData, String)>;
    final last = index == total - 1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(anim),
              child: child,
            ),
          ),
          child: Column(
            key: ValueKey(index),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 18, height: 2, color: _mint),
                  const SizedBox(width: 8),
                  Text((slide['badge'] as String).toUpperCase(),
                      style: GoogleFonts.outfit(
                          fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1.4, color: _mint)),
                ],
              ),
              const SizedBox(height: 12),
              Text(slide['title'] as String,
                  style: GoogleFonts.outfit(
                      fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white, height: 1.08)),
              const SizedBox(height: 12),
              Text(slide['subtitle'] as String,
                  style: GoogleFonts.outfit(fontSize: 15, color: Colors.white.withValues(alpha: 0.82), height: 1.45)),
              const SizedBox(height: 20),
              Row(
                children: [
                  for (var i = 0; i < features.length; i++) ...[
                    if (i > 0)
                      Container(
                        width: 1,
                        height: 38,
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    Expanded(
                      child: Row(
                        children: [
                          FaIcon(features[i].$1, size: 18, color: _mint),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(features[i].$2,
                                style: GoogleFonts.outfit(
                                    fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white, height: 1.25)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            ...List.generate(total, (i) {
              final active = i == index;
              return GestureDetector(
                onTap: () => onDotTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.only(right: 6),
                  width: active ? 28 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? _mint : Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
            const Spacer(),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              child: ElevatedButton3D(
                onPressed: onNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: last ? _mint : Colors.white,
                  foregroundColor: const Color(0xFF03261E),
                  elevation: 0,
                  padding: EdgeInsets.symmetric(horizontal: last ? 28 : 22, vertical: 16),
                  shape: const StadiumBorder(),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(last ? 'Commencer' : 'Suivant',
                        style: GoogleFonts.outfit(fontSize: 15.5, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 19),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(Icons.lock_outline_rounded, size: 13, color: Colors.white.withValues(alpha: 0.6)),
            const SizedBox(width: 6),
            Expanded(
              child: Text('Données de santé chiffrées & certifiées au Congo',
                  style: GoogleFonts.outfit(fontSize: 11, color: Colors.white.withValues(alpha: 0.6))),
            ),
          ],
        ),
      ],
    );
  }
}
