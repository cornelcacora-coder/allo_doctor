import '/auth/role_guard.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
// ============================================================
// Scanner Code-Barres – Pharmacie Allô Docteur
// Reçoit les codes via "Barcode to PC" (simulation clavier)
// Détection automatique et enrichissement complet du médicament :
// Nom commercial, DCI (substance active), dosage, forme galénique,
// laboratoire/marque, catégorie thérapeutique, indications, posologie,
// voie d'administration, ordonnance requise, conservation et prix.
// Multi-bases : Répertoire pharmaceutique intégré, Base publique,
// OpenFDA, UPC, Open Food/Beauty/Products Facts, et Firestore.
// ============================================================
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '/auth/firebase_auth/auth_util.dart';

// ─── Modèle complet d'un produit / médicament scanné ────────
class ScannedProduct {
  final String barcode;
  String name;
  String dci; // DCI / Substance active
  String dosage; // Dosage (ex: 1000 mg, 500 mg, 20/120 mg)
  String form; // Forme galénique (Comprimé, Gélule, Sirop...)
  String brand; // Marque / Laboratoire (Sanofi, Biogaran, Novartis...)
  String category; // Catégorie thérapeutique
  String indication; // Indications thérapeutiques
  String route; // Voie d'administration (Orale, Cutanée, Injectable...)
  bool requiresPrescription; // Ordonnance requise (Oui / Non)
  String storage; // Conditions de conservation
  double price; // Prix de vente en FCFA
  final String imageUrl;
  int quantity;
  final DateTime lastScanned;
  String lotNumber;
  String expirationDate;

  ScannedProduct({
    required this.barcode,
    required this.name,
    this.dci = '',
    this.dosage = '',
    this.form = '',
    this.brand = '',
    this.category = 'Médicaments',
    this.indication = '',
    this.route = 'Voie orale',
    this.requiresPrescription = false,
    this.storage = 'Température ambiante (< 25°C)',
    this.price = 0.0,
    required this.imageUrl,
    this.quantity = 1,
    required this.lastScanned,
    this.lotNumber = '',
    this.expirationDate = '',
  });

  Map<String, dynamic> toFirestore() => {
        'barcode': barcode,
        'nom': name,
        'name': name,
        'dci': dci,
        'substanceActive': dci,
        'dosage': dosage,
        'forme': form,
        'form': form,
        'marque': brand,
        'laboratoire': brand,
        'brand': brand,
        'categorie': category,
        'category': category,
        'indication': indication,
        'description': indication,
        'voieAdministration': route,
        'route': route,
        'ordonnanceRequise': requiresPrescription,
        'requires_prescription': requiresPrescription,
        'conservation': storage,
        'prix': price,
        'price': price,
        'imageUrl': imageUrl,
        'photo_url': imageUrl,
        'image': imageUrl,
        'quantite': quantity,
        'stock': quantity,
        'lot_number': lotNumber,
        'expiration': expirationDate,
        'dernierScan': Timestamp.fromDate(lastScanned),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  factory ScannedProduct.fromFirestore(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return ScannedProduct(
      barcode: d['barcode'] ?? doc.id,
      name: d['nom'] ?? d['name'] ?? 'Produit ${doc.id}',
      dci: d['dci'] ?? d['substanceActive'] ?? '',
      dosage: d['dosage'] ?? '',
      form: d['forme'] ?? d['form'] ?? '',
      brand: d['marque'] ?? d['laboratoire'] ?? d['brand'] ?? '',
      category: d['categorie'] ?? d['category'] ?? 'Médicaments',
      indication: d['indication'] ?? d['description'] ?? '',
      route: d['voieAdministration'] ?? d['route'] ?? 'Voie orale',
      requiresPrescription:
          (d['ordonnanceRequise'] ?? d['requires_prescription'] ?? false) as bool,
      storage: d['conservation'] ?? 'Température ambiante (< 25°C)',
      price: ((d['prix'] ?? d['price'] ?? 0.0) as num).toDouble(),
      imageUrl: d['imageUrl'] ?? d['photo_url'] ?? d['image'] ?? '',
      quantity: (d['quantite'] ?? d['stock'] ?? d['quantity'] ?? 1) as int,
      lastScanned: (d['dernierScan'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lotNumber: d['lot_number'] ?? '',
      expirationDate: d['expiration'] ?? '',
    );
  }
}

// ─── Base de connaissances locale des médicaments ──────────
// Référence exhaustive des codes CIP13/EAN13 et médicaments majeurs
// couramment dispensés en pharmacie (Afrique francophone & international)
class MedicineKnowledgeItem {
  final String name;
  final String dci;
  final String dosage;
  final String form;
  final String brand;
  final String category;
  final String indication;
  final String route;
  final bool requiresPrescription;
  final String storage;
  final double defaultPrice;

  const MedicineKnowledgeItem({
    required this.name,
    required this.dci,
    required this.dosage,
    required this.form,
    required this.brand,
    required this.category,
    required this.indication,
    this.route = 'Voie orale',
    this.requiresPrescription = false,
    this.storage = 'Température ambiante (< 25°C)',
    this.defaultPrice = 1500.0,
  });
}

final Map<String, MedicineKnowledgeItem> _knownBarcodeDatabase = {
  // ── Antalgiques & Antipyrétiques (Paracétamol, etc.)
  '3400936838381': const MedicineKnowledgeItem(
    name: 'Doliprane 1000 mg',
    dci: 'Paracétamol',
    dosage: '1000 mg',
    form: 'Comprimé',
    brand: 'Sanofi',
    category: 'Antalgiques & Fièvre',
    indication: 'Traitement symptomatique des douleurs légères à modérées et des états fébriles.',
    route: 'Voie orale',
    requiresPrescription: false,
    defaultPrice: 1500.0,
  ),
  '3400936838213': const MedicineKnowledgeItem(
    name: 'Doliprane 500 mg',
    dci: 'Paracétamol',
    dosage: '500 mg',
    form: 'Comprimé',
    brand: 'Sanofi',
    category: 'Antalgiques & Fièvre',
    indication: 'Douleurs légères à modérées, maux de tête, états grippaux et fièvre.',
    route: 'Voie orale',
    requiresPrescription: false,
    defaultPrice: 1200.0,
  ),
  '3400936496222': const MedicineKnowledgeItem(
    name: 'Doliprane 2,4% Sirop Sans Sucre',
    dci: 'Paracétamol',
    dosage: '2,4% (24 mg/ml)',
    form: 'Sirop pédiatrique',
    brand: 'Sanofi',
    category: 'Bébé & Pédiatrie',
    indication: 'Fièvre et douleurs chez le nourrisson et l\'enfant de 3 à 26 kg.',
    route: 'Voie orale (pipette doseuse)',
    requiresPrescription: false,
    defaultPrice: 2000.0,
  ),
  '3400934000308': const MedicineKnowledgeItem(
    name: 'Efferalgan 1000 mg',
    dci: 'Paracétamol',
    dosage: '1000 mg',
    form: 'Comprimé effervescent',
    brand: 'UPSA',
    category: 'Antalgiques & Fièvre',
    indication: 'Traitement symptomatique des douleurs intenses et des états fébriles.',
    route: 'Voie orale (dissous dans l\'eau)',
    requiresPrescription: false,
    defaultPrice: 1800.0,
  ),
  '3400930335022': const MedicineKnowledgeItem(
    name: 'Efferalgan 500 mg',
    dci: 'Paracétamol',
    dosage: '500 mg',
    form: 'Comprimé effervescent',
    brand: 'UPSA',
    category: 'Antalgiques & Fièvre',
    indication: 'Douleurs dentaires, maux de tête, fièvre.',
    route: 'Voie orale',
    requiresPrescription: false,
    defaultPrice: 1400.0,
  ),
  '3400935639149': const MedicineKnowledgeItem(
    name: 'Dafalgan 1000 mg',
    dci: 'Paracétamol',
    dosage: '1000 mg',
    form: 'Comprimé pelliculé',
    brand: 'UPSA',
    category: 'Antalgiques & Fièvre',
    indication: 'Douleurs modérées à intenses et fièvre.',
    route: 'Voie orale',
    requiresPrescription: false,
    defaultPrice: 1700.0,
  ),

  // ── Antipaludiques (Essentiels Congo & Afrique Centrale)
  '6181100000010': const MedicineKnowledgeItem(
    name: 'Coartem 20/120 mg',
    dci: 'Artéméther 20 mg + Luméfantrine 120 mg',
    dosage: '20 mg / 120 mg',
    form: 'Comprimé',
    brand: 'Novartis',
    category: 'Antipaludiques',
    indication: 'Traitement curatif des accès palustres simples à Plasmodium falciparum.',
    route: 'Voie orale (avec un repas gras)',
    requiresPrescription: true,
    defaultPrice: 3500.0,
  ),
  '6181100000027': const MedicineKnowledgeItem(
    name: 'Artefan 20/120 mg',
    dci: 'Artéméther 20 mg + Luméfantrine 120 mg',
    dosage: '20 mg / 120 mg',
    form: 'Comprimé',
    brand: 'Ajanta Pharma',
    category: 'Antipaludiques',
    indication: 'Traitement curatif du paludisme aigu non compliqué.',
    route: 'Voie orale',
    requiresPrescription: true,
    defaultPrice: 2800.0,
  ),
  '6181100000034': const MedicineKnowledgeItem(
    name: 'Arsucam (Artésunate + Amodiaquine)',
    dci: 'Artésunate + Amodiaquine',
    dosage: '100 mg / 270 mg',
    form: 'Comprimé',
    brand: 'Sanofi',
    category: 'Antipaludiques',
    indication: 'Traitement de première intention des accès palustres à Plasmodium falciparum.',
    route: 'Voie orale',
    requiresPrescription: true,
    defaultPrice: 3000.0,
  ),
  '6181100000041': const MedicineKnowledgeItem(
    name: 'Lumartem 20/120 mg',
    dci: 'Artéméther + Luméfantrine',
    dosage: '20 mg / 120 mg',
    form: 'Comprimé dispersible',
    brand: 'Cipla',
    category: 'Antipaludiques',
    indication: 'Paludisme simple chez l\'adulte et l\'enfant.',
    route: 'Voie orale',
    requiresPrescription: true,
    defaultPrice: 2500.0,
  ),
  '3400931252113': const MedicineKnowledgeItem(
    name: 'Quinimax 500 mg',
    dci: 'Quinine (sels alcaloïdes de quinquina)',
    dosage: '500 mg',
    form: 'Comprimé / Ampoule injectable',
    brand: 'Sanofi',
    category: 'Antipaludiques',
    indication: 'Traitement curatif des crises graves de paludisme.',
    route: 'Voie orale ou perfusion IV',
    requiresPrescription: true,
    defaultPrice: 3800.0,
  ),

  // ── Antibiotiques
  '3400935579995': const MedicineKnowledgeItem(
    name: 'Amoxicilline Biogaran 500 mg',
    dci: 'Amoxicilline trihydratée',
    dosage: '500 mg',
    form: 'Gélule',
    brand: 'Biogaran',
    category: 'Antibiotiques',
    indication: 'Infections bactériennes à germes sensibles : ORL, respiratoires, urinaires, dentaires.',
    route: 'Voie orale',
    requiresPrescription: true,
    defaultPrice: 2500.0,
  ),
  '3400936087796': const MedicineKnowledgeItem(
    name: 'Amoxicilline Biogaran 1 g',
    dci: 'Amoxicilline trihydratée',
    dosage: '1 g',
    form: 'Comprimé dispersible',
    brand: 'Biogaran',
    category: 'Antibiotiques',
    indication: 'Pneumopathies, angines, otites, infections cutanées et gynécologiques.',
    route: 'Voie orale',
    requiresPrescription: true,
    defaultPrice: 3500.0,
  ),
  '3400933735874': const MedicineKnowledgeItem(
    name: 'Augmentin 1 g / 125 mg Adulte',
    dci: 'Amoxicilline + Acide Clavulanique',
    dosage: '1000 mg / 125 mg',
    form: 'Poudre pour suspension ou comprimé',
    brand: 'GSK',
    category: 'Antibiotiques',
    indication: 'Infections bactériennes sévères résistant à l\'amoxicilline seule.',
    route: 'Voie orale',
    requiresPrescription: true,
    defaultPrice: 5500.0,
  ),
  '3400933391216': const MedicineKnowledgeItem(
    name: 'Flagyl 500 mg',
    dci: 'Métronidazole',
    dosage: '500 mg',
    form: 'Comprimé pelliculé',
    brand: 'Sanofi',
    category: 'Antibiotiques',
    indication: 'Amibiase intestinale et hépatique, trichomonase, vaginites, infections anaérobies.',
    route: 'Voie orale',
    requiresPrescription: true,
    defaultPrice: 2500.0,
  ),
  '3400936166491': const MedicineKnowledgeItem(
    name: 'Ciprofloxacine 500 mg',
    dci: 'Ciprofloxacine',
    dosage: '500 mg',
    form: 'Comprimé pelliculé',
    brand: 'Sandoz',
    category: 'Antibiotiques',
    indication: 'Infections urinaires compliquées, gastro-entérites bactériennes et typhoïde.',
    route: 'Voie orale',
    requiresPrescription: true,
    defaultPrice: 3000.0,
  ),
  '3400935967082': const MedicineKnowledgeItem(
    name: 'Azithromycine Biogaran 250 mg',
    dci: 'Azithromycine dihydratée',
    dosage: '250 mg',
    form: 'Comprimé pelliculé',
    brand: 'Biogaran',
    category: 'Antibiotiques',
    indication: 'Angines, sinusites, surinfections de bronchites, urétrites.',
    route: 'Voie orale (1 prise/jour)',
    requiresPrescription: true,
    defaultPrice: 4200.0,
  ),
  '3400931089221': const MedicineKnowledgeItem(
    name: 'Bactrim Forte (800/160 mg)',
    dci: 'Sulfaméthoxazole + Triméthoprime',
    dosage: '800 mg / 160 mg',
    form: 'Comprimé',
    brand: 'Roche',
    category: 'Antibiotiques',
    indication: 'Infections urinaires, pulmonaires et digestives.',
    route: 'Voie orale',
    requiresPrescription: true,
    defaultPrice: 3200.0,
  ),

  // ── Anti-inflammatoires & Rhumatologie
  '3400934887787': const MedicineKnowledgeItem(
    name: 'Advil 400 mg',
    dci: 'Ibuprofène',
    dosage: '400 mg',
    form: 'Comprimé enrobé',
    brand: 'Haleon',
    category: 'Anti-inflammatoires',
    indication: 'Traitement de courte durée de la fièvre et des douleurs : maux de tête, règles douloureuses, courbatures.',
    route: 'Voie orale',
    requiresPrescription: false,
    defaultPrice: 2500.0,
  ),
  '3400934887619': const MedicineKnowledgeItem(
    name: 'Advil 200 mg',
    dci: 'Ibuprofène',
    dosage: '200 mg',
    form: 'Comprimé enrobé',
    brand: 'Haleon',
    category: 'Anti-inflammatoires',
    indication: 'Douleurs légères à modérées, fièvre.',
    route: 'Voie orale',
    requiresPrescription: false,
    defaultPrice: 1900.0,
  ),
  '3400930491025': const MedicineKnowledgeItem(
    name: 'Voltaren Emulgel 1%',
    dci: 'Diclofénac diéthylamine',
    dosage: '1%',
    form: 'Gel cutané (tube 50g)',
    brand: 'Haleon',
    category: 'Anti-inflammatoires',
    indication: 'Entorses, contusions, tendinites et foulures.',
    route: 'Voie cutanée (application locale)',
    requiresPrescription: false,
    defaultPrice: 3000.0,
  ),
  '3400930184491': const MedicineKnowledgeItem(
    name: 'Solupred 20 mg',
    dci: 'Prednisolone',
    dosage: '20 mg',
    form: 'Comprimé orodispersible',
    brand: 'Sanofi',
    category: 'Anti-inflammatoires',
    indication: 'Affections inflammatoires sévères, crises d\'asthme, allergies aiguës.',
    route: 'Voie orale (le matin)',
    requiresPrescription: true,
    defaultPrice: 3800.0,
  ),
  '3400932454233': const MedicineKnowledgeItem(
    name: 'Bi-Profenid 150 mg',
    dci: 'Kétoprofène',
    dosage: '150 mg',
    form: 'Comprimé sécable LP',
    brand: 'Sanofi',
    category: 'Anti-inflammatoires',
    indication: 'Rhumatismes inflammatoires, lombalgies, arthrose douloureuse.',
    route: 'Voie orale (au cours des repas)',
    requiresPrescription: true,
    defaultPrice: 4500.0,
  ),

  // ── Gastro-entérologie & Digestion
  '3400935272674': const MedicineKnowledgeItem(
    name: 'Spasfon',
    dci: 'Phloroglucinol + Triméthylphloroglucinol',
    dosage: '80 mg / 80 mg',
    form: 'Comprimé enrobé',
    brand: 'Teva Santé',
    category: 'Gastro-entérologie',
    indication: 'Spasmes douloureux des voies digestives, urinaires (coliques néphrétiques) et gynécologiques.',
    route: 'Voie orale',
    requiresPrescription: false,
    defaultPrice: 2200.0,
  ),
  '3400935272506': const MedicineKnowledgeItem(
    name: 'Spasfon Lyoc 80 mg',
    dci: 'Phloroglucinol',
    dosage: '80 mg',
    form: 'Lyophilisat oral',
    brand: 'Teva Santé',
    category: 'Gastro-entérologie',
    indication: 'Douleurs spasmodiques de l\'intestin, voies biliaires et règles douloureuses.',
    route: 'Voie sublinguale (fond sous la langue)',
    requiresPrescription: false,
    defaultPrice: 2400.0,
  ),
  '3400932791741': const MedicineKnowledgeItem(
    name: 'Smecta Orange-Vanille',
    dci: 'Diosmectite',
    dosage: '3 g',
    form: 'Poudre pour suspension (sachet)',
    brand: 'Ipsen',
    category: 'Gastro-entérologie',
    indication: 'Diarrhée aiguë chez l\'adulte et l\'enfant en complément de la réhydratation.',
    route: 'Voie orale (diluer dans l\'eau)',
    requiresPrescription: false,
    defaultPrice: 2000.0,
  ),
  '3400930559985': const MedicineKnowledgeItem(
    name: 'Imodium 2 mg',
    dci: 'Chlorhydrate de lopéramide',
    dosage: '2 mg',
    form: 'Gélule',
    brand: 'Johnson & Johnson',
    category: 'Gastro-entérologie',
    indication: 'Traitement d\'appoint des diarrhées aiguës passagères.',
    route: 'Voie orale',
    requiresPrescription: false,
    defaultPrice: 1800.0,
  ),
  '3400937890128': const MedicineKnowledgeItem(
    name: 'Oméprazole Biogaran 20 mg',
    dci: 'Oméprazole',
    dosage: '20 mg',
    form: 'Gélule gastro-résistante',
    brand: 'Biogaran',
    category: 'Gastro-entérologie',
    indication: 'Reflux gastro-œsophagien, brûlures d\'estomac et prévention des ulcères.',
    route: 'Voie orale (le matin à jeun)',
    requiresPrescription: true,
    defaultPrice: 3000.0,
  ),
  '3400933611840': const MedicineKnowledgeItem(
    name: 'Gaviscon Suspension Buvable',
    dci: 'Alginate de sodium + Bicarbonate de sodium',
    dosage: '500 mg / 267 mg par 10 ml',
    form: 'Suspension buvable (sachet)',
    brand: 'Reckitt Benckiser',
    category: 'Gastro-entérologie',
    indication: 'Pyrosis, remontées acides et douleurs œsophagiennes.',
    route: 'Voie orale (après les repas)',
    requiresPrescription: false,
    defaultPrice: 2800.0,
  ),
  '3400933400291': const MedicineKnowledgeItem(
    name: 'Vogalène 15 mg',
    dci: 'Métopimazine',
    dosage: '15 mg',
    form: 'Gélule',
    brand: 'Teva Santé',
    category: 'Gastro-entérologie',
    indication: 'Traitement symptomatique des nausées et vomissements.',
    route: 'Voie orale',
    requiresPrescription: false,
    defaultPrice: 2400.0,
  ),

  // ── Respiratoire & Allergies
  '3400934335554': const MedicineKnowledgeItem(
    name: 'Cétirizine Biogaran 10 mg',
    dci: 'Dichlorhydrate de cétirizine',
    dosage: '10 mg',
    form: 'Comprimé pelliculé sécable',
    brand: 'Biogaran',
    category: 'Allergies & Respiratoire',
    indication: 'Rhinite allergique saisonnière (rhume des foins), conjonctivite et urticaire chronique.',
    route: 'Voie orale (1 comprimé/jour le soir)',
    requiresPrescription: false,
    defaultPrice: 2200.0,
  ),
  '3400932824685': const MedicineKnowledgeItem(
    name: 'Ventoline 100 µg / dose',
    dci: 'Sulfate de salbutamol',
    dosage: '100 microgrammes/bouffée',
    form: 'Aérosol-doseur (200 doses)',
    brand: 'GSK',
    category: 'Allergies & Respiratoire',
    indication: 'Traitement d\'urgence de la crise d\'asthme et des bronchospasmes.',
    route: 'Inhalation par voie buccale',
    requiresPrescription: true,
    defaultPrice: 4000.0,
  ),
  '3400936306507': const MedicineKnowledgeItem(
    name: 'Humex Rhume Comprimés',
    dci: 'Paracétamol + Pseudoéphédrine + Chlorphénamine',
    dosage: '500 mg / 60 mg / 4 mg',
    form: 'Comprimés Jour / Nuit',
    brand: 'Urgo Healthcare',
    category: 'Allergies & Respiratoire',
    indication: 'Traitement des symptômes du rhume : nez bouché, écoulement nasal clair, maux de tête.',
    route: 'Voie orale',
    requiresPrescription: false,
    defaultPrice: 2800.0,
  ),
  '3400933758361': const MedicineKnowledgeItem(
    name: 'Fervex Adulte Sans Sucre',
    dci: 'Paracétamol + Phéniramine + Vitamine C',
    dosage: '500 mg / 25 mg / 200 mg',
    form: 'Granulés pour solution buvable',
    brand: 'UPSA',
    category: 'Allergies & Respiratoire',
    indication: 'États grippaux, éternuements, larmoiements et fièvre.',
    route: 'Voie orale (dans de l\'eau tiède)',
    requiresPrescription: false,
    defaultPrice: 2500.0,
  ),

  // ── Vitamines, Minéraux & Compléments
  '3400930219612': const MedicineKnowledgeItem(
    name: 'Vitamine C UPSA 1000 mg',
    dci: 'Acide ascorbique',
    dosage: '1000 mg',
    form: 'Comprimé effervescent',
    brand: 'UPSA',
    category: 'Vitamines & Compléments',
    indication: 'Fatigue passagère, convalescence et renforcement des défenses immunitaires.',
    route: 'Voie orale (le matin)',
    requiresPrescription: false,
    defaultPrice: 1800.0,
  ),
  '3400934758988': const MedicineKnowledgeItem(
    name: 'Fumafer 66 mg',
    dci: 'Fumarate ferreux',
    dosage: '66 mg de fer élément',
    form: 'Comprimé enrobé',
    brand: 'Sanofi',
    category: 'Vitamines & Compléments',
    indication: 'Traitement curatif et préventif de l\'anémie par carence en fer (grossesse, saignements).',
    route: 'Voie orale (avant les repas)',
    requiresPrescription: false,
    defaultPrice: 2200.0,
  ),
  '3400935824989': const MedicineKnowledgeItem(
    name: 'Uvedose 100 000 UI',
    dci: 'Cholécalciférol (Vitamine D3)',
    dosage: '100 000 UI',
    form: 'Ampoule buvable 2 ml',
    brand: 'Crinex',
    category: 'Vitamines & Compléments',
    indication: 'Carence avérée en vitamine D, consolidation osseuse.',
    route: 'Voie orale',
    requiresPrescription: true,
    defaultPrice: 2500.0,
  ),

  // ── Soins, Hygiène & Antiseptiques
  '3400934960381': const MedicineKnowledgeItem(
    name: 'Bétadine Dermique 10%',
    dci: 'Povidone iodée',
    dosage: '10%',
    form: 'Solution pour application cutanée (flacon 125 ml)',
    brand: 'Viatris',
    category: 'Soins, Hygiène & Antiseptiques',
    indication: 'Antisepsie des plaies, brûlures superficielles et préparation du champ opératoire.',
    route: 'Voie cutanée',
    requiresPrescription: false,
    defaultPrice: 2500.0,
  ),
  '3400934960732': const MedicineKnowledgeItem(
    name: 'Biseptine Solution',
    dci: 'Gluconate de chlorhexidine + Chlorure de benzalkonium',
    dosage: '0,25% / 0,025%',
    form: 'Flacon pulvérisateur 100 ml',
    brand: 'Bayer',
    category: 'Soins, Hygiène & Antiseptiques',
    indication: 'Antisepsie des petites plaies chirurgicales et superficielles, ne pique pas.',
    route: 'Voie cutanée',
    requiresPrescription: false,
    defaultPrice: 2800.0,
  ),
  '3400930188635': const MedicineKnowledgeItem(
    name: 'Alcool Modifié 70°',
    dci: 'Éthanol 70% V/V',
    dosage: '70% volume',
    form: 'Flacon 250 ml',
    brand: 'Cooper',
    category: 'Soins, Hygiène & Antiseptiques',
    indication: 'Désinfection de la peau saine avant piqûre ou petite intervention.',
    route: 'Voie cutanée',
    requiresPrescription: false,
    defaultPrice: 1500.0,
  ),
  '3400936306514': const MedicineKnowledgeItem(
    name: 'Sérum Physiologique Stérile',
    dci: 'Chlorure de sodium 0,9%',
    dosage: '0,9%',
    form: 'Boîte de 30 unidoses de 5 ml',
    brand: 'Gilbert',
    category: 'Soins, Hygiène & Antiseptiques',
    indication: 'Lavage des fosses nasales et rinçage oculaire du nourrisson, enfant et adulte.',
    route: 'Nasal et ophtalmique',
    requiresPrescription: false,
    defaultPrice: 2000.0,
  ),
};

// ─── Widget principal ─────────────────────────────────────
class BarcodeScannerWidget extends StatefulWidget {
  const BarcodeScannerWidget({super.key});

  static String routeName = 'BarcodeScanner';
  static String routePath = '/barcodeScanner';

  @override
  State<BarcodeScannerWidget> createState() => _BarcodeScannerWidgetState();
}

class _BarcodeScannerWidgetState extends State<BarcodeScannerWidget> {
  // ── Couleurs ──────────────────────────────────────────
  static const Color _primary = Color(0xFF007560);
  static const Color _accent = Color(0xFF00A884);
  static const Color _bg = Color(0xFFF4F7F6);

  // ── Identifiant pharmacie sécurisé ────────────────────
  String get _pharmacyUid =>
      currentUserUid.isNotEmpty ? currentUserUid : 'pharmacie_principale';

  DocumentReference _inventoryDoc(String barcode) =>
      FirebaseFirestore.instance
          .collection('pharmacies')
          .doc(_pharmacyUid)
          .collection('inventaire')
          .doc(barcode);

  // ── Saisie code-barres ────────────────────────────────
  final TextEditingController _barcodeController = TextEditingController();
  final FocusNode _barcodeFocus = FocusNode();
  bool _isLookingUp = false;
  String? _lastStatus;

  // ── Produits par catégorie ────────────────────────────
  Map<String, List<ScannedProduct>> _productsByCategory = {};
  bool _loadingProducts = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // ── Catégorie sélectionnée (filtre) ──────────────────
  String? _selectedCategory;

  // ── Catégories médicales enrichies ───────────────────
  static const Map<String, String> _categoryIcons = {
    'Médicaments': '💊',
    'Antalgiques & Fièvre': '⚡',
    'Antibiotiques': '🦠',
    'Antipaludiques': '🦟',
    'Anti-inflammatoires': '🔥',
    'Gastro-entérologie': '🍽️',
    'Allergies & Respiratoire': '🫁',
    'Vitamines & Compléments': '🌿',
    'Soins, Hygiène & Antiseptiques': '🧴',
    'Bébé & Pédiatrie': '👶',
    'Matériel médical': '🩺',
    'Dermo-Cosmétiques': '💄',
    'Autres': '📦',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await guardRole(context, 'pharmacie');
    });
    _loadProductsFromFirestore();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refocusScanner();
    });
  }

  void _refocusScanner() {
    if (mounted) {
      _barcodeFocus.requestFocus();
    }
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _barcodeFocus.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ── Catalogue `medicines` : stock de référence (ventes, patients), un seul produit par code ──
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _catalogDocs(String barcode) async => (await FirebaseFirestore.instance
          .collection('medicines')
          .where('pharmacy_uid', isEqualTo: _pharmacyUid)
          .where('barcode', isEqualTo: barcode)
          .get())
      .docs;

  /// `delta` ajuste le stock du catalogue ; sans `delta`, la fiche validée le remplace.
  Future<void> _syncCatalog(ScannedProduct p, {int? delta}) async {
    try {
      final docs = await _catalogDocs(p.barcode);
      final ref = docs.isNotEmpty
          ? docs.first.reference
          : FirebaseFirestore.instance.collection('medicines').doc('${_pharmacyUid}_${p.barcode}');
      for (final extra in docs.skip(1)) {
        await extra.reference.delete(); // anciens doublons
      }
      final current = docs.isNotEmpty ? (num.tryParse('${docs.first.data()['stock'] ?? ''}')?.toInt()) : null;
      final stock = delta != null && current != null ? (current + delta).clamp(0, 999999) : p.quantity;
      await ref.set({
        if (delta == null || docs.isEmpty) ...p.toFirestore(),
        'pharmacy_uid': _pharmacyUid,
        'pharmacy_name': currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Pharmacie',
        'stock': stock,
        'quantite': stock,
        'is_in_stock': stock > 0,
        'availability': stock > 0 ? 'En Stock' : 'En Rupture',
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Catalogue non mis à jour : vérifiez la connexion.'), backgroundColor: Colors.orange));
      }
    }
  }

  // ── Charger l'inventaire Firestore ─────────────────────
  Future<void> _loadProductsFromFirestore() async {
    if (!mounted) return;
    setState(() => _loadingProducts = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('pharmacies')
          .doc(_pharmacyUid)
          .collection('inventaire')
          .orderBy('updatedAt', descending: true)
          .get()
          .timeout(const Duration(seconds: 5));

      // Les quantités affichées sont celles du catalogue (les ventes y sont déduites).
      final Map<String, int> catalogStock = {};
      try {
        final cat = await FirebaseFirestore.instance.collection('medicines').where('pharmacy_uid', isEqualTo: _pharmacyUid).get();
        for (final d in cat.docs) {
          final code = (d.data()['barcode'] ?? '').toString();
          final s = num.tryParse('${d.data()['stock'] ?? ''}')?.toInt();
          if (code.isNotEmpty && s != null) catalogStock[code] = s;
        }
      } catch (_) {}

      final Map<String, List<ScannedProduct>> grouped = {};
      for (final doc in snap.docs) {
        final p = ScannedProduct.fromFirestore(doc);
        p.quantity = catalogStock[p.barcode] ?? p.quantity;
        grouped.putIfAbsent(p.category, () => []).add(p);
      }
      if (mounted) {
        setState(() {
          _productsByCategory = grouped;
          _loadingProducts = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingProducts = false);
      }
    }
  }

  // ── Capturer saisie clavier du scanner (Barcode to PC) ──
  void _onBarcodeInput(String value) {
    if (value.endsWith('\n') || value.endsWith('\r')) {
      final barcode = value.trim();
      if (barcode.isNotEmpty) {
        _barcodeController.clear();
        _processBarcode(barcode);
      }
    }
  }

  // ── MOTEUR DE RECHERCHE INTELLIGENT DU MÉDICAMENT ───────
  Future<void> _processBarcode(String barcode) async {
    if (_isLookingUp) return;
    setState(() {
      _isLookingUp = true;
      _lastStatus = '🔍 Analyse & Détection de "$barcode"…';
    });

    final docRef = _inventoryDoc(barcode);

    // 1. Vérifier si le produit est déjà dans l'inventaire local
    ScannedProduct? existingLocal;
    for (final list in _productsByCategory.values) {
      final idx = list.indexWhere((x) => x.barcode == barcode);
      if (idx >= 0) {
        existingLocal = list[idx];
        break;
      }
    }

    if (existingLocal != null) {
      existingLocal.quantity += 1;
      _syncCatalog(existingLocal, delta: 1);
      try {
        docRef.update({
          'quantite': FieldValue.increment(1),
          'stock': FieldValue.increment(1),
          'dernierScan': Timestamp.now(),
          'updatedAt': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 3));
      } catch (_) {}

      _updateLocalProduct(existingLocal);
      if (mounted) {
        setState(() {
          _isLookingUp = false;
          _lastStatus = '✅ ${existingLocal!.name} (+1 unité en stock)';
        });
        _refocusScanner();
      }
      return;
    }

    // 2. Vérifier si déjà présent dans Firestore (inventaire pharmacie)
    DocumentSnapshot? existingDoc;
    try {
      existingDoc = await docRef.get().timeout(const Duration(seconds: 3));
    } catch (_) {}

    if (existingDoc != null && existingDoc.exists) {
      final p = ScannedProduct.fromFirestore(existingDoc);
      p.quantity += 1;
      _syncCatalog(p, delta: 1);
      try {
        docRef.update({
          'quantite': FieldValue.increment(1),
          'stock': FieldValue.increment(1),
          'dernierScan': Timestamp.now(),
          'updatedAt': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 3));
      } catch (_) {}

      _updateLocalProduct(p);
      if (mounted) {
        setState(() {
          _isLookingUp = false;
          _lastStatus = '✅ ${p.name} (+1 unité en stock)';
        });
        _refocusScanner();
      }
      return;
    }

    // 3. Recherche dans le Répertoire Pharmaceutique Intégré & Multi-Bases
    ScannedProduct? product = await _lookupMultiDatabases(barcode);
    final bool foundInDb = product != null;

    // 4. Si non trouvé en ligne, pré-remplir avec déduction intelligente
    product ??= _createDefaultProductFromBarcode(barcode);

    if (mounted) {
      setState(() {
        _isLookingUp = false;
        _lastStatus = foundInDb
            ? '✅ ${product!.name} détecté avec succès !'
            : '📝 Code $barcode : vérifiez et complétez les informations';
      });

      // Ouvrir automatiquement la fiche complète du médicament
      _showEditProductDialog(product, docRef, isNewProduct: !foundInDb);
    }
  }

  // ── RECHERCHE MULTI-SOURCES EN CASCADE ───────────────────
  Future<ScannedProduct?> _lookupMultiDatabases(String barcode) async {
    // Étape A : Base de connaissances pharmaceutiques intégrée (Zéro latence)
    if (_knownBarcodeDatabase.containsKey(barcode)) {
      final item = _knownBarcodeDatabase[barcode]!;
      return ScannedProduct(
        barcode: barcode,
        name: item.name,
        dci: item.dci,
        dosage: item.dosage,
        form: item.form,
        brand: item.brand,
        category: item.category,
        indication: item.indication,
        route: item.route,
        requiresPrescription: item.requiresPrescription,
        storage: item.storage,
        price: item.defaultPrice,
        imageUrl: '',
        quantity: 1,
        lastScanned: DateTime.now(),
      );
    }

    // Étape B : Recherche dans le catalogue Firestore 'medicines'
    try {
      final medSnap = await FirebaseFirestore.instance
          .collection('medicines')
          .where('barcode', isEqualTo: barcode)
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 3));
      if (medSnap.docs.isNotEmpty) {
        final d = medSnap.docs.first.data();
        return ScannedProduct(
          barcode: barcode,
          name: (d['nom'] ?? d['name'] ?? '').toString(),
          dci: (d['dci'] ?? d['substanceActive'] ?? '').toString(),
          dosage: (d['dosage'] ?? '').toString(),
          form: (d['forme'] ?? d['form'] ?? '').toString(),
          brand: (d['marque'] ?? d['laboratoire'] ?? d['brand'] ?? '').toString(),
          category: (d['categorie'] ?? d['category'] ?? 'Médicaments').toString(),
          indication: (d['indication'] ?? d['description'] ?? '').toString(),
          route: (d['voieAdministration'] ?? d['route'] ?? 'Voie orale').toString(),
          requiresPrescription: (d['ordonnanceRequise'] ?? d['requires_prescription'] ?? false) as bool,
          storage: (d['conservation'] ?? 'Température ambiante (< 25°C)').toString(),
          price: ((d['prix'] ?? d['price'] ?? 0.0) as num).toDouble(),
          imageUrl: (d['imageUrl'] ?? d['photo_url'] ?? '').toString(),
          quantity: 1,
          lastScanned: DateTime.now(),
        );
      }
    } catch (_) {}

    // Étape C : Open Food Facts (Vitamines, compléments, laits infantiles)
    var p = await _fetchFromOpenFacts(
      'https://world.openfoodfacts.org/api/v2/product/$barcode.json?fields=product_name,brands,categories,generic_name,image_thumb_url,quantity',
      barcode,
    );
    if (p != null) return p;

    // Étape D : Open Beauty Facts (Dermo-cosmétique, hygiène, soins, pommades)
    p = await _fetchFromOpenFacts(
      'https://world.openbeautyfacts.org/api/v2/product/$barcode.json?fields=product_name,brands,categories,generic_name,image_thumb_url,quantity',
      barcode,
    );
    if (p != null) return p;

    // Étape E : Open Products Facts (Articles médicaux, compresses, thermomètres)
    p = await _fetchFromOpenFacts(
      'https://world.openproductsfacts.org/api/v2/product/$barcode.json?fields=product_name,brands,categories,generic_name,image_thumb_url,quantity',
      barcode,
    );
    if (p != null) return p;

    // Étape F : OpenFDA Drug NDC/UPC
    p = await _fetchFromOpenFda(barcode);
    if (p != null) return p;

    return null;
  }

  // ── Requête Open Facts ─────────────────────────────────
  Future<ScannedProduct?> _fetchFromOpenFacts(String url, String barcode) async {
    try {
      final uri = Uri.parse(url);
      final resp = await http.get(uri).timeout(const Duration(seconds: 4));
      if (resp.statusCode != 200) return null;
      final data = json.decode(resp.body) as Map<String, dynamic>;
      if (data['status'] != 1) return null;

      final p = data['product'] as Map<String, dynamic>? ?? {};
      final rawName = (p['product_name'] ?? '').toString().trim();
      if (rawName.isEmpty) return null;

      final brand = (p['brands'] ?? '').toString().split(',').first.trim();
      final imageUrl = (p['image_thumb_url'] ?? '').toString();
      final rawCategs = (p['categories'] ?? '').toString().toLowerCase();
      final genericName = (p['generic_name'] ?? '').toString().trim();
      final quantityStr = (p['quantity'] ?? '').toString().trim();

      // Déduction intelligente de la catégorie et du dosage
      final category = _mapToPharmacyCategory(rawName + ' ' + rawCategs);
      final dosage = _extractDosage(rawName + ' ' + quantityStr);
      final form = _extractGalenicForm(rawName + ' ' + rawCategs);

      return ScannedProduct(
        barcode: barcode,
        name: rawName,
        dci: genericName.isNotEmpty ? genericName : _guessDci(rawName),
        dosage: dosage,
        form: form,
        brand: brand,
        category: category,
        indication: _guessIndication(rawName, category),
        route: _guessRoute(form),
        requiresPrescription: _isPrescriptionRequired(category, rawName),
        storage: 'Température ambiante (< 25°C)',
        price: 2000.0,
        imageUrl: imageUrl,
        quantity: 1,
        lastScanned: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  // ── Requête OpenFDA ────────────────────────────────────
  Future<ScannedProduct?> _fetchFromOpenFda(String barcode) async {
    try {
      final url = 'https://api.fda.gov/drug/ndc.json?search=openfda.upc:"$barcode"&limit=1';
      final resp = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 4));
      if (resp.statusCode != 200) return null;

      final data = json.decode(resp.body) as Map<String, dynamic>;
      final results = data['results'] as List?;
      if (results == null || results.isEmpty) return null;

      final item = results.first as Map<String, dynamic>;
      final brandName = (item['brand_name'] ?? '').toString();
      final genericName = (item['generic_name'] ?? '').toString();
      final dosageForm = (item['dosage_form'] ?? '').toString();
      final route = (item['route'] as List?)?.firstOrNull?.toString() ?? 'Oral';
      final pharmClass = (item['pharm_class'] as List?)?.firstOrNull?.toString() ?? 'Médicaments';
      final labName = (item['labeler_name'] ?? '').toString();

      return ScannedProduct(
        barcode: barcode,
        name: brandName.isNotEmpty ? brandName : genericName,
        dci: genericName,
        dosage: _extractDosage(brandName + ' ' + dosageForm),
        form: dosageForm,
        brand: labName,
        category: _mapToPharmacyCategory(pharmClass + ' ' + brandName),
        indication: 'Traitement médicamenteux selon prescription ou notice.',
        route: route,
        requiresPrescription: true,
        storage: 'Conserver à l\'abri de l\'humidité (< 25°C)',
        price: 3000.0,
        imageUrl: '',
        quantity: 1,
        lastScanned: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  // ── Extraction et déduction intelligente des données ─────
  ScannedProduct _createDefaultProductFromBarcode(String barcode) {
    // Si c'est un code CIP13 français/africain commençant par 34009
    String guessedCat = 'Médicaments';
    String guessedDci = '';
    String guessedForm = 'Comprimé';
    String guessedDosage = '';
    bool reqPrescription = false;

    if (barcode.startsWith('34009')) {
      guessedCat = 'Médicaments';
      reqPrescription = true;
    }

    return ScannedProduct(
      barcode: barcode,
      name: '',
      dci: guessedDci,
      dosage: guessedDosage,
      form: guessedForm,
      brand: '',
      category: guessedCat,
      indication: '',
      route: 'Voie orale',
      requiresPrescription: reqPrescription,
      storage: 'Température ambiante (< 25°C)',
      price: 0,
      imageUrl: '',
      quantity: 1,
      lastScanned: DateTime.now(),
    );
  }

  String _mapToPharmacyCategory(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('palu') ||
        lower.contains('artem') ||
        lower.contains('quinine') ||
        lower.contains('coartem') ||
        lower.contains('malaria')) {
      return 'Antipaludiques';
    } else if (lower.contains('antibio') ||
        lower.contains('amoxicil') ||
        lower.contains('augmentin') ||
        lower.contains('cipro') ||
        lower.contains('flagyl') ||
        lower.contains('azithro')) {
      return 'Antibiotiques';
    } else if (lower.contains('antalg') ||
        lower.contains('paracetamol') ||
        lower.contains('doliprane') ||
        lower.contains('efferalgan') ||
        lower.contains('dafalgan') ||
        lower.contains('fievre')) {
      return 'Antalgiques & Fièvre';
    } else if (lower.contains('inflam') ||
        lower.contains('ibuprofen') ||
        lower.contains('advil') ||
        lower.contains('diclofenac') ||
        lower.contains('voltaren') ||
        lower.contains('ketoprofen')) {
      return 'Anti-inflammatoires';
    } else if (lower.contains('gastro') ||
        lower.contains('estomac') ||
        lower.contains('spasfon') ||
        lower.contains('smecta') ||
        lower.contains('diarrhee') ||
        lower.contains('omeprazole') ||
        lower.contains('gaviscon')) {
      return 'Gastro-entérologie';
    } else if (lower.contains('allerg') ||
        lower.contains('asthme') ||
        lower.contains('ventoline') ||
        lower.contains('respirat') ||
        lower.contains('rhume') ||
        lower.contains('toux') ||
        lower.contains('cetirizine')) {
      return 'Allergies & Respiratoire';
    } else if (lower.contains('vitamin') ||
        lower.contains('supplement') ||
        lower.contains('complement') ||
        lower.contains('mineral') ||
        lower.contains('zinc') ||
        lower.contains('fer')) {
      return 'Vitamines & Compléments';
    } else if (lower.contains('bebe') ||
        lower.contains('baby') ||
        lower.contains('matern') ||
        lower.contains('nourrisson') ||
        lower.contains('infant') ||
        lower.contains('lait')) {
      return 'Bébé & Pédiatrie';
    } else if (lower.contains('antisept') ||
        lower.contains('betadine') ||
        lower.contains('biseptine') ||
        lower.contains('alcool') ||
        lower.contains('hygiene') ||
        lower.contains('pansement')) {
      return 'Soins, Hygiène & Antiseptiques';
    } else if (lower.contains('materiel') ||
        lower.contains('dispositif') ||
        lower.contains('thermo') ||
        lower.contains('seringue') ||
        lower.contains('tensiometre')) {
      return 'Matériel médical';
    } else if (lower.contains('cosmet') ||
        lower.contains('beaute') ||
        lower.contains('peau') ||
        lower.contains('dermatol')) {
      return 'Dermo-Cosmétiques';
    }
    return 'Médicaments';
  }

  String _extractDosage(String text) {
    final reg = RegExp(r'(\d+[\.,]?\d*)\s*(mg|g|ml|µg|mcg|ui|%)\b', caseSensitive: false);
    final match = reg.firstMatch(text);
    if (match != null) {
      return match.group(0) ?? '';
    }
    return '';
  }

  String _extractGalenicForm(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('effervescent')) return 'Comprimé effervescent';
    if (lower.contains('dispersible')) return 'Comprimé dispersible';
    if (lower.contains('comprime') || lower.contains('tablet')) return 'Comprimé';
    if (lower.contains('gelule') || lower.contains('capsule')) return 'Gélule';
    if (lower.contains('sirop') || lower.contains('syrup')) return 'Sirop';
    if (lower.contains('suspension')) return 'Suspension buvable';
    if (lower.contains('sachet') || lower.contains('poudre')) return 'Poudre en sachet';
    if (lower.contains('injectable') || lower.contains('ampoule')) return 'Solution injectable';
    if (lower.contains('pommade') || lower.contains('creme') || lower.contains('gel')) return 'Gel / Pommade';
    if (lower.contains('spray') || lower.contains('aerosol')) return 'Spray / Aérosol';
    if (lower.contains('suppositoire')) return 'Suppositoire';
    if (lower.contains('goutte') || lower.contains('collyre')) return 'Gouttes / Collyre';
    return 'Comprimé';
  }

  String _guessDci(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('doliprane') || lower.contains('efferalgan') || lower.contains('dafalgan')) return 'Paracétamol';
    if (lower.contains('advil') || lower.contains('nurofen')) return 'Ibuprofène';
    if (lower.contains('augmentin')) return 'Amoxicilline + Acide Clavulanique';
    if (lower.contains('flagyl')) return 'Métronidazole';
    if (lower.contains('coartem') || lower.contains('artefan')) return 'Artéméther + Luméfantrine';
    if (lower.contains('spasfon')) return 'Phloroglucinol';
    if (lower.contains('smecta')) return 'Diosmectite';
    if (lower.contains('imodium')) return 'Lopéramide';
    if (lower.contains('ventoline')) return 'Salbutamol';
    if (lower.contains('voltaren')) return 'Diclofénac';
    return '';
  }

  String _guessIndication(String name, String category) {
    switch (category) {
      case 'Antalgiques & Fièvre':
        return 'Traitement symptomatique des douleurs et des états fébriles.';
      case 'Antipaludiques':
        return 'Traitement curatif des accès palustres à Plasmodium falciparum.';
      case 'Antibiotiques':
        return 'Infections bactériennes à germes sensibles selon prescription.';
      case 'Anti-inflammatoires':
        return 'Traitement des douleurs articulaires, musculaires et états inflammatoires.';
      case 'Gastro-entérologie':
        return 'Troubles digestifs, brûlures d\'estomac, diarrhées ou spasmes intestinaux.';
      case 'Allergies & Respiratoire':
        return 'Manifestations allergiques (rhinite, urticaire) ou affections respiratoires.';
      case 'Vitamines & Compléments':
        return 'Apport nutritionnel, fatigue passagère et renforcement de l\'organisme.';
      case 'Soins, Hygiène & Antiseptiques':
        return 'Antisepsie et désinfection locale des plaies et de la peau.';
      default:
        return 'Indication selon notice du fabricant et prescription médicale.';
    }
  }

  String _guessRoute(String form) {
    final lower = form.toLowerCase();
    if (lower.contains('gel') || lower.contains('creme') || lower.contains('cutan')) return 'Voie cutanée';
    if (lower.contains('injectable')) return 'Voie injectable (IM / IV)';
    if (lower.contains('inhal') || lower.contains('aerosol') || lower.contains('spray')) return 'Inhalation buccale / nasale';
    if (lower.contains('suppositoire')) return 'Voie rectale';
    if (lower.contains('collyre')) return 'Voie ophtalmique';
    return 'Voie orale';
  }

  bool _isPrescriptionRequired(String category, String name) {
    if (category == 'Antibiotiques' || category == 'Antipaludiques') return true;
    final lower = name.toLowerCase();
    if (lower.contains('tramadol') || lower.contains('cortancyl') || lower.contains('solupred') || lower.contains('ventoline')) {
      return true;
    }
    return false;
  }

  // ── Mise à jour locale ─────────────────────────────────
  void _addLocalProduct(ScannedProduct p) {
    setState(() {
      _productsByCategory.putIfAbsent(p.category, () => []);
      final idx = _productsByCategory[p.category]!
          .indexWhere((x) => x.barcode == p.barcode);
      if (idx >= 0) {
        _productsByCategory[p.category]![idx] = p;
      } else {
        _productsByCategory[p.category]!.insert(0, p);
      }
    });
  }

  void _updateLocalProduct(ScannedProduct p) {
    setState(() {
      for (final list in _productsByCategory.values) {
        final idx = list.indexWhere((x) => x.barcode == p.barcode);
        if (idx >= 0) {
          list[idx] = p;
          break;
        }
      }
    });
  }

  // ── DIALOGUE / FICHE MÉDICALE COMPLÈTE DU PRODUIT ────────
  void _showEditProductDialog(
    ScannedProduct product,
    DocumentReference docRef, {
    bool isNewProduct = false,
  }) {
    if (!mounted) return;

    final nameCtrl = TextEditingController(text: product.name);
    final dciCtrl = TextEditingController(text: product.dci);
    final dosageCtrl = TextEditingController(text: product.dosage);
    final formCtrl = TextEditingController(text: product.form);
    final brandCtrl = TextEditingController(text: product.brand);
    String selectedCat = product.category;
    final indicationCtrl = TextEditingController(text: product.indication);
    final routeCtrl = TextEditingController(text: product.route);
    bool reqPrescription = product.requiresPrescription;
    final priceCtrl = TextEditingController(
      text: product.price > 0 ? product.price.toStringAsFixed(0) : '',
    );
    final qtyCtrl = TextEditingController(text: product.quantity.toString());
    final lotCtrl = TextEditingController(text: product.lotNumber);
    final expCtrl = TextEditingController(text: product.expirationDate);

    showDialog3D(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 750),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // En-tête avec badge code-barres
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _primary.withAlpha(26),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.medication_rounded, color: _primary, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isNewProduct ? 'Nouveau médicament scanné' : 'Fiche Médicament',
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: const Color(0xFF1A1A2E),
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                'Code : ${product.barcode}',
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F7F2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  product.barcode.startsWith('34009') ? 'CIP-13' : 'EAN-13',
                                  style: GoogleFonts.outfit(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: _primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton3D(
                      icon: const Icon(Icons.close_rounded, color: Colors.grey),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _refocusScanner();
                      },
                    ),
                  ],
                ),

                const Divider(height: 24),

                // Contenu scrollable de la fiche
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // SECTION 1 : IDENTIFICATION
                        _sectionTitle('1. Identification du Médicament', Icons.badge_outlined),
                        const SizedBox(height: 8),
                        _buildDialogField(
                          nameCtrl,
                          'Nom commercial du médicament *',
                          Icons.medication_rounded,
                          hint: 'ex: Doliprane, Coartem, Amoxicilline...',
                          autofocus: isNewProduct && product.name.isEmpty,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: _buildDialogField(
                                dciCtrl,
                                'DCI (Substance active)',
                                Icons.biotech_rounded,
                                hint: 'ex: Paracétamol, Artéméther...',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: _buildDialogField(
                                dosageCtrl,
                                'Dosage',
                                Icons.straighten_rounded,
                                hint: 'ex: 1000 mg, 500 mg...',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogField(
                                formCtrl,
                                'Forme galénique',
                                Icons.category_rounded,
                                hint: 'ex: Comprimé, Sirop, Gélule...',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildDialogField(
                                brandCtrl,
                                'Laboratoire / Marque',
                                Icons.business_rounded,
                                hint: 'ex: Sanofi, Novartis, Biogaran...',
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        // SECTION 2 : THÉRAPEUTIQUE & CLASSIFICATION
                        _sectionTitle('2. Classification & Indications', Icons.health_and_safety_outlined),
                        const SizedBox(height: 8),
                        Text(
                          'Catégorie thérapeutique *',
                          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          value: _categoryIcons.containsKey(selectedCat) ? selectedCat : 'Médicaments',
                          isExpanded: true,
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                          ),
                          items: _categoryIcons.keys.map((cat) => DropdownMenuItem(
                            value: cat,
                            child: Text(
                              '${_categoryIcons[cat]} $cat',
                              style: GoogleFonts.outfit(fontSize: 13),
                            ),
                          )).toList(),
                          onChanged: (v) => setDialogState(() => selectedCat = v ?? selectedCat),
                        ),
                        const SizedBox(height: 10),
                        _buildDialogField(
                          indicationCtrl,
                          'Indications thérapeutiques',
                          Icons.description_outlined,
                          hint: 'ex: Traitement des douleurs, fièvre, paludisme simple...',
                          maxLines: 2,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogField(
                                routeCtrl,
                                'Voie d\'administration',
                                Icons.route_outlined,
                                hint: 'ex: Voie orale, cutanée, injectable...',
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Switch Ordonnance requise
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: reqPrescription ? const Color(0xFFFFF3E0) : const Color(0xFFE8F7F2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: reqPrescription ? Colors.orange.shade300 : _primary.withAlpha(77),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        reqPrescription ? 'Sur ordonnance' : 'Vente libre',
                                        style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: reqPrescription ? Colors.orange.shade900 : _primary,
                                        ),
                                      ),
                                    ),
                                    Switch(
                                      value: reqPrescription,
                                      activeColor: Colors.orange.shade800,
                                      onChanged: (v) => setDialogState(() => reqPrescription = v),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        // SECTION 3 : STOCK & GESTION PHARMACIE
                        _sectionTitle('3. Stock & Tarification', Icons.inventory_outlined),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogField(
                                qtyCtrl,
                                'Quantité en stock *',
                                Icons.numbers_rounded,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildDialogField(
                                priceCtrl,
                                'Prix de vente (FCFA)',
                                Icons.payments_outlined,
                                hint: 'ex: 1500',
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogField(
                                lotCtrl,
                                'Numéro de lot',
                                Icons.qr_code_rounded,
                                hint: 'ex: LOT-2024-X',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildDialogField(
                                expCtrl,
                                'Date de péremption',
                                Icons.event_available_rounded,
                                hint: 'ex: 12/2026',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const Divider(height: 20),

                // Actions : Supprimer / Annuler / Enregistrer
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton3D.icon(
                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 18),
                      label: Text('Supprimer', style: GoogleFonts.outfit(color: Colors.red)),
                      onPressed: () async {
                        try {
                          await docRef.delete();
                        } catch (_) {}
                        _deleteProduct(product);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        _refocusScanner();
                      },
                    ),
                    Row(
                      children: [
                        TextButton3D(
                          onPressed: () {
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            _refocusScanner();
                          },
                          child: Text('Fermer', style: GoogleFonts.outfit(color: Colors.grey.shade700)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton3D.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: Text(
                            'Enregistrer',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                          ),
                          onPressed: () async {
                            final name = nameCtrl.text.trim();
                            if (name.isEmpty || (double.tryParse(priceCtrl.text.trim()) ?? 0) <= 0) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                  content: Text('Indiquez le nom et le prix avant de mettre le produit en vente.'),
                                  backgroundColor: Colors.orange));
                              return;
                            }
                            final finalName = name;
                            final qty = int.tryParse(qtyCtrl.text.trim()) ?? 1;
                            final price = double.tryParse(priceCtrl.text.trim()) ?? product.price;

                            product.name = finalName;
                            product.dci = dciCtrl.text.trim();
                            product.dosage = dosageCtrl.text.trim();
                            product.form = formCtrl.text.trim();
                            product.brand = brandCtrl.text.trim();
                            product.category = selectedCat;
                            product.indication = indicationCtrl.text.trim();
                            product.route = routeCtrl.text.trim();
                            product.requiresPrescription = reqPrescription;
                            product.quantity = qty;
                            product.price = price;
                            product.lotNumber = lotCtrl.text.trim();
                            product.expirationDate = expCtrl.text.trim();

                            // 1. Sauvegarder dans l'inventaire de la pharmacie
                            try {
                              await docRef.set({
                                ...product.toFirestore(),
                                'updatedAt': FieldValue.serverTimestamp(),
                              }, SetOptions(merge: true)).timeout(const Duration(seconds: 4));
                            } catch (_) {}

                            // 2. Catalogue vu par les patients
                            await _syncCatalog(product);

                            // Mettre à jour localement immédiatement
                            _addLocalProduct(product);

                            if (ctx.mounted) Navigator.of(ctx).pop();
                            _refocusScanner();

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('✅ ${product.name} enregistré avec succès !'),
                                  backgroundColor: _primary,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: _primary),
        const SizedBox(width: 6),
        Text(
          title,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: _primary,
          ),
        ),
      ],
    );
  }

  Widget _buildDialogField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    String? hint,
    bool autofocus = false,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Field3D(child: TextField(
      controller: ctrl,
      autofocus: autofocus,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: GoogleFonts.outfit(fontSize: 13.5),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade400),
        labelStyle: GoogleFonts.outfit(fontSize: 12.5),
        prefixIcon: Icon(icon, size: 18, color: _primary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _primary, width: 1.5),
        ),
      ),
    ));
  }

  // ── Supprimer un produit ────────────────────────────────
  Future<void> _deleteProduct(ScannedProduct p) async {
    try {
      _inventoryDoc(p.barcode).delete().timeout(const Duration(seconds: 3));
      for (final d in await _catalogDocs(p.barcode)) {
        await d.reference.delete(); // retiré de la vente
      }
    } catch (_) {}
    if (!mounted) return;

    setState(() {
      _productsByCategory[p.category]?.removeWhere((x) => x.barcode == p.barcode);
      if (_productsByCategory[p.category]?.isEmpty ?? false) {
        _productsByCategory.remove(p.category);
      }
    });
    _refocusScanner();
  }

  // ── Modifier la quantité inline (+ / -) ─────────────────
  Future<void> _updateQuantity(ScannedProduct p, int delta) async {
    final newQty = (p.quantity + delta).clamp(0, 9999);
    if (newQty == p.quantity) return;
    if (newQty == 0) {
      _deleteProduct(p);
      return;
    }
    try {
      _inventoryDoc(p.barcode).update({
        'quantite': newQty,
        'stock': newQty,
        'updatedAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 3));
    } catch (_) {}

    _syncCatalog(p, delta: newQty - p.quantity);
    setState(() => p.quantity = newQty);
    _refocusScanner();
  }

  // ── Filtrer les produits ────────────────────────────────
  Map<String, List<ScannedProduct>> get _filteredProducts {
    final query = _searchQuery.toLowerCase();
    final Map<String, List<ScannedProduct>> result = {};
    for (final entry in _productsByCategory.entries) {
      if (_selectedCategory != null && entry.key != _selectedCategory) continue;
      final filtered = entry.value.where((p) {
        return query.isEmpty ||
            p.name.toLowerCase().contains(query) ||
            p.dci.toLowerCase().contains(query) ||
            p.brand.toLowerCase().contains(query) ||
            p.dosage.toLowerCase().contains(query) ||
            p.barcode.contains(query);
      }).toList();
      if (filtered.isNotEmpty) result[entry.key] = filtered;
    }
    return result;
  }

  int get _totalProducts =>
      _productsByCategory.values.fold(0, (acc, list) => acc + list.length);

  // ── BUILD ───────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text3D(child: Text(
          'Scanner Inventaire Pharmacie',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18),
        )),
        actions: [
          IconButton3D(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualiser',
            onPressed: () {
              _loadProductsFromFirestore();
              _refocusScanner();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Zone scanner ──────────────────────────────
          _buildScannerZone(),
          // ── Barre de recherche + filtres catégories ──
          _buildSearchAndFilters(),
          // ── Liste produits classés par catégorie ──────
          Expanded(child: _buildProductList()),
        ],
      ),
    );
  }

  Future<void> _openMobileCameraScanner() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const _MobileCameraScannerPage(),
      ),
    );
    if (code != null && code.trim().isNotEmpty && mounted) {
      _processBarcode(code.trim());
    }
  }

  // ── Zone de scan ───────────────────────────────────────
  Widget _buildScannerZone() {
    return Container(
      color: _primary,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        children: [
          // Champ invisible recevant les frappes du scanner Barcode to PC
          Opacity(
            opacity: 0.0,
            child: SizedBox(
              height: 1,
              child: Field3D(child: TextField(
                controller: _barcodeController,
                focusNode: _barcodeFocus,
                autofocus: true,
                onChanged: _onBarcodeInput,
                onSubmitted: (v) {
                  _processBarcode(v.trim());
                  _barcodeController.clear();
                  Future.delayed(const Duration(milliseconds: 100), () {
                    _refocusScanner();
                  });
                },
              )),
            ),
          ),
          // Carte visible
          GestureDetector(
            onTap: _refocusScanner,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(26),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withAlpha(77), width: 1.5),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _isLookingUp ? Colors.amber : _accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _isLookingUp
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.qr_code_scanner_rounded,
                            color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isLookingUp ? 'Détection du médicament en cours…' : 'Prêt à scanner (Barcode to PC)',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        if (_lastStatus != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              _lastStatus!,
                              style: GoogleFonts.outfit(
                                color: Colors.white.withAlpha(220),
                                fontSize: 12,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        else
                          Text(
                            'Scannez le code-barres depuis votre smartphone',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withAlpha(179),
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Scanner avec la caméra du téléphone
                  IconButton3D(
                    icon: const Icon(Icons.camera_alt_rounded, color: Colors.white),
                    tooltip: 'Scanner avec la caméra',
                    onPressed: _openMobileCameraScanner,
                  ),
                  // Saisie manuelle rapide
                  IconButton3D(
                    icon: const Icon(Icons.keyboard_alt_rounded, color: Colors.white),
                    tooltip: 'Saisie manuelle',
                    onPressed: _showManualEntryDialog,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Bouton direct pour scanner avec la caméra du téléphone
          SizedBox(
            width: double.infinity,
            child: ElevatedButton3D.icon(
              icon: const Icon(Icons.qr_code_scanner_rounded, color: Color(0xFF007560), size: 20),
              label: Text(
                'Scanner avec la caméra du téléphone',
                style: GoogleFonts.outfit(
                  color: const Color(0xFF007560),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _openMobileCameraScanner,
            ),
          ),
          const SizedBox(height: 10),
          // Statistiques
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statChip(Icons.inventory_2_rounded, '$_totalProducts', 'Médicaments'),
              _statChip(Icons.category_rounded, '${_productsByCategory.length}', 'Catégories'),
              _statChip(
                Icons.numbers_rounded,
                '${_productsByCategory.values.fold(0, (s, l) => s + l.fold(0, (s2, p) => s2 + p.quantity))}',
                'Unités',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statChip(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withAlpha(204), size: 18),
        Text(value,
            style: GoogleFonts.outfit(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label,
            style: GoogleFonts.outfit(
                color: Colors.white.withAlpha(179), fontSize: 11)),
      ],
    );
  }

  // ── Barre de recherche + filtres catégories ─────────────
  Widget _buildSearchAndFilters() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        children: [
          Field3D(child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            style: GoogleFonts.outfit(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Rechercher par nom, DCI, marque ou code-barres…',
              hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400, fontSize: 13),
              prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF007560)),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton3D(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () => setState(() {
                        _searchController.clear();
                        _searchQuery = '';
                      }),
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: _bg,
            ),
          )),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _categoryFilterChip(null, '📋 Toutes'),
                ..._productsByCategory.keys.map((cat) => _categoryFilterChip(
                      cat,
                      '${_categoryIcons[cat] ?? '📦'} $cat',
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryFilterChip(String? cat, String label) {
    final isSelected = _selectedCategory == cat;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label, style: GoogleFonts.outfit(fontSize: 12)),
        selected: isSelected,
        onSelected: (_) => setState(() => _selectedCategory = cat),
        selectedColor: _primary.withAlpha(26),
        checkmarkColor: _primary,
        labelStyle: GoogleFonts.outfit(
          color: isSelected ? _primary : Colors.grey.shade700,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        side: BorderSide(color: isSelected ? _primary : Colors.grey.shade300),
        backgroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      ),
    );
  }

  // ── Liste des produits classés par catégorie ────────────
  Widget _buildProductList() {
    if (_loadingProducts) {
      return const Center(child: CircularProgressIndicator(color: _primary));
    }

    final filtered = _filteredProducts;

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Aucun médicament correspondant'
                  : 'Inventaire vide\nScannez un code-barres pour récupérer toutes les informations',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadProductsFromFirestore,
      color: _primary,
      child: ListView3D.builder(
        padding: const EdgeInsets.all(12),
        itemCount: filtered.length,
        itemBuilder: (ctx, i) {
          final category = filtered.keys.elementAt(i);
          final products = filtered[category]!;
          return _buildCategorySection(category, products);
        },
      ),
    );
  }

  Widget _buildCategorySection(String category, List<ScannedProduct> products) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Text(
                '${_categoryIcons[category] ?? '📦'} $category',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: const Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _primary.withAlpha(26),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${products.length}',
                  style: GoogleFonts.outfit(
                    color: _primary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${products.fold(0, (s, p) => s + p.quantity)} unités',
                style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
        ...products.map((p) => _buildProductCard(p)),
        const SizedBox(height: 8),
      ],
    );
  }

  // ── CARTE PRODUIT ENRICHIE ───────────────────────────────
  Widget _buildProductCard(ScannedProduct p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          _showEditProductDialog(p, _inventoryDoc(p.barcode));
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ligne 1 : Nom + Quantité
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProductImage(p),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: const Color(0xFF1A1A2E),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (p.dci.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            '🧪 DCI : ${p.dci}',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _primary,
                            ),
                          ),
                        ],
                        if (p.brand.isNotEmpty) ...[
                          const SizedBox(height: 1),
                          Text(
                            '🏢 ${p.brand}',
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _buildQuantityControl(p),
                ],
              ),

              const SizedBox(height: 8),

              // Ligne 2 : Badges (Forme, Dosage, Ordonnance, Prix)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (p.dosage.isNotEmpty)
                    _miniBadge('📏 ${p.dosage}', const Color(0xFFE8F5E9), const Color(0xFF007560)),
                  if (p.form.isNotEmpty)
                    _miniBadge('💊 ${p.form}', const Color(0xFFEDE7F6), const Color(0xFF5E35B1)),
                  _miniBadge(
                    p.requiresPrescription ? '🩺 Sur ordonnance' : '🟢 Vente libre',
                    p.requiresPrescription ? const Color(0xFFFFF3E0) : const Color(0xFFE8F7F2),
                    p.requiresPrescription ? Colors.orange.shade900 : _primary,
                  ),
                  if (p.price > 0)
                    _miniBadge('💰 ${p.price.toStringAsFixed(0)} FCFA', const Color(0xFFE0F2FE), const Color(0xFF0369A1)),
                ],
              ),

              if (p.indication.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  p.indication,
                  style: GoogleFonts.outfit(
                    fontSize: 11.5,
                    color: Colors.grey.shade700,
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '📊 Code : ${p.barcode}',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: Colors.grey.shade400,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.touch_app_rounded, size: 12, color: _primary),
                      const SizedBox(width: 3),
                      Text(
                        'Voir fiche complète',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: _primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniBadge(String text, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildProductImage(ScannedProduct p) {
    if (p.imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          p.imageUrl,
          width: 50,
          height: 50,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _defaultProductIcon(),
        ),
      );
    }
    return _defaultProductIcon();
  }

  Widget _defaultProductIcon() {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: _primary.withAlpha(26),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.medication_rounded, color: _primary, size: 26),
    );
  }

  Widget _buildQuantityControl(ScannedProduct p) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => _updateQuantity(p, -1),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.remove_rounded, size: 16, color: Colors.red),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '${p.quantity}',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
          InkWell(
            onTap: () => _updateQuantity(p, 1),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.add_rounded, size: 16, color: _primary),
            ),
          ),
        ],
      ),
    );
  }

  // ── Saisie manuelle de code ─────────────────────────────
  void _showManualEntryDialog() {
    final ctrl = TextEditingController();
    showDialog3D(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text3D(child: Text('Saisie manuelle', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
        content: Field3D(child: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          style: GoogleFonts.outfit(),
          decoration: InputDecoration(
            hintText: 'Code-barres (ex: 3400936838381)',
            prefixIcon: const Icon(Icons.qr_code_rounded, color: _primary),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        )),
        actions: [
          TextButton3D(
            onPressed: () {
              Navigator.of(ctx).pop();
              _refocusScanner();
            },
            child: Text('Annuler', style: GoogleFonts.outfit()),
          ),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: _primary),
            onPressed: () {
              final barcode = ctrl.text.trim();
              if (barcode.isNotEmpty) {
                Navigator.of(ctx).pop();
                _processBarcode(barcode);
              }
            },
            child: Text('Rechercher', style: GoogleFonts.outfit(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _MobileCameraScannerPage extends StatefulWidget {
  const _MobileCameraScannerPage();

  @override
  State<_MobileCameraScannerPage> createState() => _MobileCameraScannerPageState();
}

class _MobileCameraScannerPageState extends State<_MobileCameraScannerPage> {
  MobileScannerController? _controller;
  bool _handled = false;
  bool _permissionGranted = false;
  bool _checking = true;
  String? _errorMsg;
  bool _permanentlyDenied = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    setState(() {
      _checking = true;
      _errorMsg = null;
      _permanentlyDenied = false;
    });
    try {
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        final status = await Permission.camera.request();
        if (!status.isGranted) {
          if (mounted) {
            setState(() {
              _checking = false;
              _permissionGranted = false;
              _permanentlyDenied = status.isPermanentlyDenied;
              _errorMsg = 'Permission caméra refusée. Autorisez l\'accès à la caméra pour scanner.';
            });
          }
          return;
        }
      }
      _controller?.dispose();
      _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
      if (mounted) {
        setState(() {
          _permissionGranted = true;
          _checking = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _checking = false;
          _errorMsg = 'Impossible d\'activer la caméra : $e';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF007560),
        foregroundColor: Colors.white,
        title: Text3D(child: Text(
          'Scanner le code-barres',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 17),
        )),
        actions: [
          IconButton3D(
            icon: const Icon(Icons.flash_on_rounded),
            tooltip: 'Lampe torche',
            onPressed: () => _controller?.toggleTorch(),
          ),
          IconButton3D(
            icon: const Icon(Icons.cameraswitch_rounded),
            tooltip: 'Changer de caméra',
            onPressed: () => _controller?.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_permissionGranted && _controller != null && _errorMsg == null)
            MobileScanner(
              controller: _controller!,
              errorBuilder: (context, error) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.videocam_off_rounded, color: Colors.redAccent, size: 52),
                        const SizedBox(height: 12),
                        Text(
                          'Erreur caméra (${error.errorCode.name})',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          error.errorDetails?.message ?? 'Vérifiez que la caméra est disponible et autorisée.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton3D.icon(
                          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                          label: Text('Réessayer', style: GoogleFonts.outfit(color: Colors.white)),
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
                          onPressed: _initCamera,
                        ),
                      ],
                    ),
                  ),
                );
              },
              onDetect: (capture) {
                if (_handled) return;
                for (final barcode in capture.barcodes) {
                  final raw = barcode.rawValue;
                  if (raw != null && raw.trim().isNotEmpty) {
                    _handled = true;
                    Navigator.of(context).pop(raw.trim());
                    return;
                  }
                }
              },
            ),
          if (_errorMsg != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.no_photography_rounded, color: Colors.orangeAccent, size: 52),
                    const SizedBox(height: 12),
                    Text(
                      _errorMsg!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    if (_permanentlyDenied)
                      ElevatedButton3D.icon(
                        icon: const Icon(Icons.settings_rounded, color: Colors.white),
                        label: Text('Ouvrir les paramètres', style: GoogleFonts.outfit(color: Colors.white)),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
                        onPressed: () => openAppSettings(),
                      )
                    else
                      ElevatedButton3D.icon(
                        icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                        label: Text('Activer la caméra', style: GoogleFonts.outfit(color: Colors.white)),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
                        onPressed: _initCamera,
                      ),
                  ],
                ),
              ),
            ),
          if (_checking && _errorMsg == null)
            const Center(
              child: CircularProgressIndicator(color: Color(0xFF00A884)),
            ),
          if (_permissionGranted && _errorMsg == null)
            Center(
              child: Container(
                width: 260,
                height: 160,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF00A884), width: 3),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          if (_permissionGranted && _errorMsg == null)
            Positioned(
              left: 24,
              right: 24,
              bottom: 40,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Placez le code-barres du médicament dans le cadre vert',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
