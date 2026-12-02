import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/app_state.dart';

const List<String> kSupportedCities = ['Brazzaville', 'Pointe-Noire', 'Toutes'];

String _normalizeCity(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r'[àâä]'), 'a')
      .replaceAll(RegExp(r'[éèêë]'), 'e')
      .replaceAll(RegExp(r'[îï]'), 'i')
      .replaceAll(RegExp(r'[ôö]'), 'o')
      .replaceAll(RegExp(r'[ùûü]'), 'u')
      .replaceAll('-', ' ')
      .replaceAll('_', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Retourne true si le document Firestore correspond à la ville sélectionnée.
bool matchesSelectedCity(Map<String, dynamic> data, String selectedCity) {
  final normSelected = _normalizeCity(selectedCity);
  if (normSelected.isEmpty || normSelected == 'toutes' || normSelected == 'all') {
    return true;
  }

  final rawCity = (data['city'] ?? data['ville'] ?? '').toString();
  final rawAddress = (data['address'] ?? data['adresse'] ?? data['location'] ?? '').toString();
  final combined = _normalizeCity('$rawCity $rawAddress');

  if (combined.isEmpty) {
    return false;
  }

  if (normSelected == 'pointe noire') {
    return combined.contains('pointe noire') || combined.contains('pointenoire') || combined.contains('pnr');
  }
  if (normSelected == 'brazzaville') {
    return combined.contains('brazzaville') || combined.contains('bzv');
  }

  return combined.contains(normSelected);
}

/// Widget compact affichant et permettant de changer la ville active dans les pages de liste.
class ActiveCityFilterBar extends StatelessWidget {
  const ActiveCityFilterBar({
    super.key,
    required this.onCityChanged,
    this.accentColor = const Color(0xFF007560),
  });

  final VoidCallback onCityChanged;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final currentCity = FFAppState().selectedCity;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        children: [
          Icon(Icons.location_on_rounded, size: 16, color: accentColor),
          const SizedBox(width: 6),
          Text(
            'Ville :',
            style: GoogleFonts.outfit(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: kSupportedCities.map((city) {
                  final isSelected = currentCity == city;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        FFAppState().selectedCity = city;
                        onCityChanged();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: isSelected ? accentColor : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected ? accentColor : Colors.grey.shade300,
                          ),
                        ),
                        child: Text(
                          city == 'Toutes' ? 'Toutes les villes' : city,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
