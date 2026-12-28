import '../models/house_models.dart';

// ==========================================================================
// Aavaas AI v2.0 PRO by ARD Corp — 100 Curated Middle-Class House Designs
// 50 unique designs for 15×30 ft (450 sq ft / 50 gaj)
// 50 unique designs for 21×30 ft (630 sq ft / 70 gaj)
// ==========================================================================

List<CatalogTemplate> buildCatalog100() {
  final list = <CatalogTemplate>[];

  const facings = ['E', 'N', 'W', 'S', 'NE', 'NW', 'SE', 'SW'];
  const styles = ['modern', 'contemporary', 'tropical', 'neoclassical'];
  const washModes = ['combined', 'separate', 'both'];
  const kitchenStyles = ['lshape', 'open', 'standard', 'parallel'];
  const variants = ['balanced', 'vastu', 'space'];
  const grades = ['basic', 'standard', 'premium', 'standard', 'basic'];

  // ── 50 Unique 15 × 30 ft Designs (50 Gaj — India's #1 Compact Urban Plot) ──
  const names15x30 = [
    'Smart Starter 1BHK', 'Duplex Bike Porch', 'Front Shop + Home', 'Compact Pooja Suite', 'Twin-Vent OTS Home',
    'Rental Ground + First', 'Separate WC Family', 'East Sun Duplex', 'Corner Glass Front', 'Budget Brick Classic',
    'Modular Open Kitchen', 'Senior Ground Living', 'Study + WFH Compact', 'Vastu Pure 2BHK', 'Narrow Modern Villa',
    'Shop + 1st Floor Flat', 'Double OTS Airflow', 'Courtyard Lightwell', 'Neo-Classic 50 Gaj', 'AAC Thermal Duplex',
    'Student Rental G+2', 'Minimal Balcony Loft', 'Kids Bunk 2BHK G+1', 'Combined Bath Saver', 'Commercial Shutter + Office',
    'North Kubera Entry', 'West Sunset Veranda', 'South Vastu Remedy', 'Kitchen Front View', 'Back-OTS Quiet Bed',
    'Bike + EV Charge Bay', 'Twin Stair Income G+2', 'Solar Ready 50 Gaj', 'Wood Trim Tropical', 'Parallel Kitchen Smart',
    'Drawing Hall Separate', 'Attached Bath Master', 'Zero-Setback Space Max', 'Compact Stair Corner', 'Terrace Garden G+1',
    '2-Shop Mini Arcade', 'Lift-Ready Senior G+2', 'Store Room Practical', 'Cross-Ventilation 1BHK', 'Premium Marble 50 Gaj',
    'Utility Wash Zone', 'Agni Kitchen East', 'Ishanya Pooja Duplex', 'Affordable PMAY Spec', 'Signature ARD 15×30',
  ];

  for (var i = 0; i < 50; i++) {
    final idx = i + 1;
    final facing = facings[i % facings.length];
    final hasShop = [2, 15, 24, 40].contains(i);
    final floors = i % 5 == 0 ? 1 : (i % 7 == 0 ? 3 : 2);
    final bhk = floors == 1 ? (i % 3 == 0 ? 1 : 2) : (floors >= 3 ? 3 : 2);
    final wm = i == 23 ? 'combined' : (i == 6 ? 'separate' : washModes[i % washModes.length]);
    final hasOts = i % 2 == 0 || i == 4 || i == 16 || i == 29;
    final hasPooja = i % 3 != 1;
    final hasDrawing = i == 35 || i % 6 == 2;
    final hasParking = !hasShop && i % 3 != 2;
    final style = styles[i % styles.length];
    final ks = kitchenStyles[i % kitchenStyles.length];
    final vr = variants[i % variants.length];
    final q = grades[i % grades.length];
    final stairSide = i % 2 == 0 ? 'left' : 'right';
    final wallIn = i % 3 == 0 ? 4.5 : 9.0;
    final masonry = i % 4 == 0 ? 'aac' : 'brick';

    final tags = <String>['15×30', '${bhk}BHK', floors == 1 ? 'G' : 'G+${floors - 1}', facing];
    if (hasShop) tags.add('Shop');
    if (wm == 'separate') tags.add('Sep WC');
    if (wm == 'combined') tags.add('Comb WC');
    if (hasOts) tags.add('OTS');
    if (hasParking) tags.add('Bike');
    if (hasPooja) tags.add('Pooja');

    list.add(CatalogTemplate(
      id: 'c15_$idx',
      code: 'A-${idx.toString().padLeft(2, '0')}',
      name: names15x30[i],
      sizeTag: '15x30',
      summary: '$bhk BHK · ${floors == 1 ? "Ground" : "G+${floors - 1}"} · $facing Facing · ${wm == "separate" ? "Separate Toilet/Bath" : (wm == "both" ? "Attached + Common" : "Combined WC")}${hasShop ? " · Front Shop" : ""}${hasOts ? " · OTS Shaft" : ""}',
      tags: tags,
      variantId: vr,
      briefBuilder: () => HouseBrief(
        width: 15,
        length: 30,
        facing: facing,
        bhk: bhk,
        floors: floors,
        quality: q,
        masonry: masonry,
        setbackPreset: i % 4 == 0 ? 'standard' : 'compact',
        style: style,
        washroomMode: wm,
        kitchenStyle: ks,
        drawingHallMode: hasDrawing ? 'separate' : 'combined',
        outerWallIn: wallIn,
        innerWallIn: 4.5,
        stairSide: stairSide,
        mainEntrancePos: i % 3 == 0 ? 'right' : (i % 3 == 1 ? 'center' : 'left'),
        catalogId: 'c15_$idx',
        extras: {
          'parking': false,
          'bikeParking': hasParking,
          'pooja': hasPooja,
          'garden': i % 8 == 0,
          'courtyard': i == 17,
          'ots': hasOts,
          'balcony': floors > 1,
          'study': i == 12 || i == 30,
          'shop': hasShop,
          'drawing': hasDrawing,
          'store': i == 42,
          'utility': i == 45,
          'lift': i == 41,
          'solar': i == 32 || i == 49,
          'rainwater': true,
          'terraceGarden': i == 39,
        },
      ),
    ));
  }

  // ── 50 Unique 21 × 30 ft Designs (630 sq ft / 70 Gaj — #1 Middle-Class Family Plot) ──
  const names21x30 = [
    'Classic 2BHK East', 'Family Duplex G+1', 'Shop + 2BHK Rental', 'Car Porch + Pooja', 'Twin-OTS Bright 3BHK',
    'Drawing + Hall Grand', 'Separate Toilet/Bath', 'Vastu 97 Corner Villa', 'Open Modular Island', 'Neo-Classic 70 Gaj',
    'Joint Family G+2', 'Budget 2BHK Ground', 'Front Lawn + Sitout', 'Commercial Shop + Flat', 'Double Balcony Duplex',
    'Agni SE Kitchen Ideal', 'Ishanya Pooja Sanctuary', 'Courtyard Breezy 70 Gaj', 'WFH Office + 2BHK', 'AAC Eco Thermal Home',
    'Two-Floor Income Plan', 'Hatchback Car + Bike', 'Separate Dining & Hall', 'Kids + Parents Suite', 'Store + Utility Kitchen',
    'Parallel Kitchen Chef', 'North Kubera Entry G+1', 'West Facing Sun-Screen', 'South Facing Vastu Fix', 'Lift-Ready Senior G+2',
    'Terrace Lounge Duplex', 'Rooftop Solar 3kW Villa', 'Attached 2-Bath 3BHK', 'Combined WC Value Plan', 'Twin-Stair Rental G+3',
    '2-Bay Shop + Residence', 'Tropical Sloped Roof', 'Contemporary Fin Facade', 'Modern Glass Balcony', 'Premium Italian 70 Gaj',
    'Rainwater Sump Ready', 'Deep Footing Zone-IV', 'Smart Ventilation OTS', 'Guest Room + Common WC', 'Cross-Air Rear Setback',
    'Compact Car + Garden', 'Wide Drawing Hall 2BHK', 'Middle-Class Dream G+1', 'Corner Plot Dual Door', 'Signature ARD 21×30',
  ];

  for (var i = 0; i < 50; i++) {
    final idx = i + 51;
    final facing = facings[i % facings.length];
    final hasShop = [2, 13, 35].contains(i);
    final floors = i % 6 == 0 ? 1 : (i % 8 == 0 ? 3 : (i == 34 ? 4 : 2));
    final bhk = floors == 1 ? 2 : (i % 3 == 0 ? 3 : 2);
    final wm = i == 33 ? 'combined' : (i == 6 ? 'separate' : washModes[(i + 1) % washModes.length]);
    final hasOts = i % 2 == 0 || i == 4 || i == 42;
    final hasPooja = i % 4 != 3;
    final hasDrawing = i == 5 || i == 22 || i == 46 || i % 5 == 0;
    final hasParking = !hasShop && i % 2 == 0;
    final style = styles[(i + 1) % styles.length];
    final ks = kitchenStyles[(i + 2) % kitchenStyles.length];
    final vr = variants[(i + 1) % variants.length];
    final q = grades[(i + 1) % grades.length];
    final stairSide = i % 2 == 0 ? 'left' : 'right';
    final wallIn = i % 4 == 0 ? 8.0 : 9.0;
    final masonry = i % 3 == 0 ? 'aac' : 'brick';

    final tags = <String>['21×30', '${bhk}BHK', floors == 1 ? 'G' : 'G+${floors - 1}', facing];
    if (hasShop) tags.add('Shop');
    if (wm == 'separate') tags.add('Sep WC');
    if (wm == 'combined') tags.add('Comb WC');
    if (hasOts) tags.add('OTS');
    if (hasParking) tags.add('Car');
    if (hasPooja) tags.add('Pooja');

    list.add(CatalogTemplate(
      id: 'c21_$idx',
      code: 'B-${(i + 1).toString().padLeft(2, '0')}',
      name: names21x30[i],
      sizeTag: '21x30',
      summary: '$bhk BHK · ${floors == 1 ? "Ground" : "G+${floors - 1}"} · $facing Facing · ${wm == "separate" ? "Separate WC + Bath" : (wm == "both" ? "Attached + Common" : "Combined Bath/WC")}${hasShop ? " · Front Shop" : ""}${hasOts ? " · OTS" : ""}',
      tags: tags,
      variantId: vr,
      briefBuilder: () => HouseBrief(
        width: 21,
        length: 30,
        facing: facing,
        bhk: bhk,
        floors: floors,
        quality: q,
        masonry: masonry,
        setbackPreset: i % 5 == 0 ? 'standard' : 'compact',
        style: style,
        washroomMode: wm,
        kitchenStyle: ks,
        drawingHallMode: hasDrawing ? 'separate' : 'combined',
        outerWallIn: wallIn,
        innerWallIn: 4.5,
        seismicZone: i == 41 ? 'IV' : 'III',
        footingDepthFt: i == 41 ? 6.5 : 5.0,
        stairSide: stairSide,
        mainEntrancePos: i % 3 == 0 ? 'center' : (i % 3 == 1 ? 'right' : 'left'),
        catalogId: 'c21_$idx',
        extras: {
          'parking': hasParking,
          'bikeParking': true,
          'pooja': hasPooja,
          'garden': i == 12 || i == 45,
          'courtyard': i == 17,
          'ots': hasOts,
          'balcony': floors > 1,
          'study': i == 18,
          'shop': hasShop,
          'drawing': hasDrawing,
          'store': i == 24,
          'utility': i == 24,
          'lift': i == 29,
          'solar': i == 31 || i == 49,
          'rainwater': true,
          'terraceGarden': i == 30,
        },
      ),
    ));
  }

  return list;
}
