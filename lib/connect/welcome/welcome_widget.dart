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

  static const Color _primaryGreen = Color(0xFF0F766E);
  static const Color _lightGreenBg = Color(0xFFE6F4F1);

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

  void _goToIntro() {
    context.goNamed(IntroWidget.routeName);
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_currentPage];
    final features = slide['features'] as List<(IconData, String)>;

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ── IMAGE PLEINE LARGEUR + HEADER SUPERPOSÉ ──
          Expanded(
            flex: 5,
            child: PageView.builder(
              controller: _pageController,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _currentPage = i),
              itemBuilder: (context, index) {
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      _slides[index]['image'] as String,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                    // Barre verte en bas de l'image
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        height: 16,
                        decoration: const BoxDecoration(
                          color: _primaryGreen,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                      ),
                    ),
                    // Logo Allô Docteur + Passer
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24.0),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    'assets/images/Logo_Mini-removebg-preview.png',
                                    width: 22.0,
                                    height: 22.0,
                                    fit: BoxFit.contain,
                                  ),
                                  const SizedBox(width: 6.0),
                                  Text(
                                    'Allô Docteur',
                                    style: GoogleFonts.outfit(
                                      fontSize: 13.0,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF0F2D1F),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: _goToIntro,
                              borderRadius: BorderRadius.circular(20.0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                                decoration: BoxDecoration(
                                  color: _lightGreenBg.withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(20.0),
                                ),
                                child: Text(
                                  'Passer',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w600,
                                    color: _primaryGreen,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // ── CONTENU BAS ──
          Expanded(
            flex: 6,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 14.0),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    decoration: BoxDecoration(
                      color: _lightGreenBg,
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      slide['badge'] as String,
                      style: GoogleFonts.outfit(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: _primaryGreen,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  Text(
                    slide['title'] as String,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 26.0,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  Text(
                    slide['subtitle'] as String,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 13.5,
                      color: Colors.grey.shade600,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  // 3 mini-icônes
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (int i = 0; i < features.length; i++) ...[
                        if (i > 0)
                          Container(width: 1, height: 34, color: Colors.grey.shade200),
                        Column(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: _lightGreenBg,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(features[i].$1, color: _primaryGreen, size: 22),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              features[i].$2,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14.0),
                  // Indicateurs de page
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (i) {
                      final active = i == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4.0),
                        width: active ? 28.0 : 8.0,
                        height: 6.0,
                        decoration: BoxDecoration(
                          color: active ? _primaryGreen : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4.0),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16.0),
                  // Bouton Continuer / Commencer
                  SizedBox(
                    width: double.infinity,
                    height: 50.0,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_currentPage < _slides.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          _goToIntro();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryGreen,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25.0)),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _currentPage == _slides.length - 1 ? 'Commencer' : 'Continuer',
                            style: GoogleFonts.outfit(
                              fontSize: 16.0,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8.0),
                          const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18.0),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.verified_user_outlined, size: 14.0, color: _primaryGreen),
                      const SizedBox(width: 6.0),
                      Text(
                        'Données de santé chiffrées & certifiées au Congo',
                        style: GoogleFonts.outfit(fontSize: 11.0, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
