import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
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
      'badge': 'Plateforme Médicale Agréée',
      'title': 'Bienvenue sur\nAllô Docteur',
      'subtitle': 'Votre santé connectée, partout et en toute sérénité au Congo.',
      'features': [
        (Icons.medical_services_outlined, 'Consultez\nun médecin'),
        (Icons.bolt_rounded, 'Accédez à des\nsoins rapides'),
        (Icons.verified_user_outlined, 'En toute\nsécurité'),
      ],
    },
    {
      'image': 'assets/images/teleconsultation.jpg',
      'badge': 'Soins à Distance',
      'title': 'Téléconsultations\n24h/24 & 7j/7',
      'subtitle': 'Consultez des médecins généralistes et spécialistes en visio sécurisée où que vous soyez.',
      'features': [
        (Icons.videocam_rounded, 'Consultation\nsécurisée'),
        (Icons.bolt_rounded, 'Rapide &\naccessible'),
        (Icons.groups_rounded, 'Médecins\nqualifiés'),
      ],
    },
    {
      'image': 'assets/images/pharmacie_consultation.jpg',
      'badge': 'Services Intégrés',
      'title': 'Pharmacies &\nLaboratoires',
      'subtitle': 'Commandez vos médicaments, faites-vous livrer et planifiez vos analyses facilement.',
      'features': [
        (Icons.medication_rounded, 'Médicaments\nen ligne'),
        (Icons.science_rounded, 'Analyses\nmédicales'),
        (Icons.moped_rounded, 'Livraison\nrapide'),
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
      _pageController.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    } else {
      _goToIntro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 820;
    final images = PageView.builder(
      controller: _pageController,
      itemCount: _slides.length,
      onPageChanged: (i) => setState(() => _currentPage = i),
      itemBuilder: (context, index) => AnimatedBuilder(
        animation: _pageController,
        builder: (context, child) {
          double offset = 0;
          if (_pageController.hasClients && _pageController.position.haveDimensions) {
            offset = (_pageController.page ?? 0) - index;
          }
          // Léger effet de parallaxe sur l'image.
          return Transform.translate(offset: Offset(offset * -60, 0), child: child);
        },
        child: Image.asset(_slides[index]['image'] as String, fit: BoxFit.cover, alignment: Alignment.topCenter),
      ),
    );

    final content = _SlideContent(
      slide: _slides[_currentPage],
      index: _currentPage,
      total: _slides.length,
      onNext: _next,
      onDotTap: (i) => _pageController.animateToPage(i,
          duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic),
    );

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: Colors.white,
      body: wide
          ? Row(
              children: [
                Expanded(
                  flex: 6,
                  child: Stack(fit: StackFit.expand, children: [images, _topBar(onImage: true)]),
                ),
                Expanded(
                  flex: 5,
                  child: SafeArea(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Padding(padding: const EdgeInsets.all(32), child: content),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Stack(
              fit: StackFit.expand,
              children: [
                images,
                // Dégradé pour la lisibilité du texte.
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.35, 0.62],
                        colors: [Color(0x33000000), Color(0x00000000), Color(0xF2FFFFFF)],
                      ),
                    ),
                  ),
                ),
                _topBar(onImage: true),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                      boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 24, offset: Offset(0, -6))],
                    ),
                    child: SafeArea(
                      top: false,
                      child: Padding(padding: const EdgeInsets.fromLTRB(24, 22, 24, 16), child: content),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _topBar({required bool onImage}) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 10)],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/Logo_Mini-removebg-preview.png', width: 22, height: 22),
                  const SizedBox(width: 6),
                  Text('Allô Docteur',
                      style: GoogleFonts.outfit(fontSize: 13.5, fontWeight: FontWeight.w800, color: _primaryGreen)),
                ],
              ),
            ),
            if (_currentPage < _slides.length - 1)
              TextButton(
                onPressed: _goToIntro,
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.92),
                  foregroundColor: _primaryGreen,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: const StadiumBorder(),
                ),
                child: Text('Passer', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
              ),
          ],
        ),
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

  static const _green = Color(0xFF007560);
  static const _soft = Color(0xFFE8F5F0);

  @override
  Widget build(BuildContext context) {
    final features = slide['features'] as List<(IconData, String)>;
    final last = index == total - 1;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(anim),
          child: child,
        ),
      ),
      child: Column(
        key: ValueKey(index),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: _soft, borderRadius: BorderRadius.circular(20)),
            child: Text(slide['badge'] as String,
                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700, color: _green)),
          ),
          const SizedBox(height: 14),
          Text(slide['title'] as String,
              style: GoogleFonts.outfit(
                  fontSize: 28, fontWeight: FontWeight.w800, color: const Color(0xFF0D2B1F), height: 1.12)),
          const SizedBox(height: 10),
          Text(slide['subtitle'] as String,
              style: GoogleFonts.outfit(fontSize: 14.5, color: const Color(0xFF56605B), height: 1.45)),
          const SizedBox(height: 18),
          Row(
            children: [
              for (final f in features)
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: _soft, borderRadius: BorderRadius.circular(10)),
                        child: Icon(f.$1, color: _green, size: 19),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(f.$2,
                            style: GoogleFonts.outfit(
                                fontSize: 11.5, fontWeight: FontWeight.w600, color: const Color(0xFF0D2B1F))),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              ...List.generate(total, (i) {
                final active = i == index;
                return GestureDetector(
                  onTap: () => onDotTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    margin: const EdgeInsets.only(right: 6),
                    width: active ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? _green : const Color(0xFFD8EFE8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
              const Spacer(),
              ElevatedButton(
                onPressed: onNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: last ? 26 : 20, vertical: 14),
                  shape: const StadiumBorder(),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(last ? 'Commencer' : 'Suivant',
                        style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 6),
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.verified_user_outlined, size: 14, color: _green),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Données de santé chiffrées & certifiées au Congo',
                    style: GoogleFonts.outfit(fontSize: 11, color: const Color(0xFF56605B))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
