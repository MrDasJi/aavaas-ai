import '../models/house_models.dart';

class PromptParseResult {
  const PromptParseResult(this.tags);
  final List<String> tags;
}

PromptParseResult applyPromptToBrief(String rawText, HouseBrief brief) {
  final text = rawText.toLowerCase().trim();
  if (text.isEmpty) return const PromptParseResult([]);
  final tags = <String>[];

  // Custom dimensions including small plots like 12x18, 15x30, 21x30!
  final dimRe = RegExp(r'(\d{1,3}(?:\.\d+)?)\s*(?:m|ft|feet)?\s*[x×*by]+\s*(\d{1,3}(?:\.\d+)?)\s*(m|ft|feet)?');
  final dim = dimRe.firstMatch(text);
  if (dim != null) {
    var w = double.tryParse(dim.group(1)!) ?? brief.width;
    var l = double.tryParse(dim.group(2)!) ?? brief.length;
    if (dim.group(0)!.contains(RegExp(r'\bm\b')) && w < 30 && l < 40) {
      w *= 3.28084;
      l *= 3.28084;
    }
    if (w >= 10 && w <= 120 && l >= 12 && l <= 150) {
      brief.width = w.roundToDouble();
      brief.length = l.roundToDouble();
      tags.add('${brief.width.toInt()}×${brief.length.toInt()} ft');
    }
  } else {
    final areaM = RegExp(r'(\d{3,5})\s*(?:sq\s*\.?\s*ft|sqft)').firstMatch(text);
    final gajM = RegExp(r'(\d{2,4})\s*(?:gaj|sqyd)').firstMatch(text);
    if (areaM != null || gajM != null) {
      final sqft = areaM != null ? int.parse(areaM.group(1)!) : int.parse(gajM!.group(1)!) * 9;
      if (sqft >= 150 && sqft <= 10000) {
        brief.width = (sqft / 30).clamp(12, 60).roundToDouble();
        brief.length = (sqft / brief.width).clamp(15, 120).roundToDouble();
        tags.add('${brief.width.toInt()}×${brief.length.toInt()} ft');
      }
    }
  }

  // Facing direction
  if (RegExp(r'north[\s-]*east|\bne\b|ishaan|ईशान').hasMatch(text)) { brief.facing = 'NE'; tags.add('NE'); }
  else if (RegExp(r'north[\s-]*west|\bnw\b|vayu|वायव्य').hasMatch(text)) { brief.facing = 'NW'; tags.add('NW'); }
  else if (RegExp(r'south[\s-]*east|\bse\b|agni|आग्नेय').hasMatch(text)) { brief.facing = 'SE'; tags.add('SE'); }
  else if (RegExp(r'south[\s-]*west|\bsw\b|nairuti|नैऋत्य').hasMatch(text)) { brief.facing = 'SW'; tags.add('SW'); }
  else if (RegExp(r'\beast\b|poorv|purv|पूर्व').hasMatch(text)) { brief.facing = 'E'; tags.add('East'); }
  else if (RegExp(r'\bwest\b|pashchim|पश्चिम').hasMatch(text)) { brief.facing = 'W'; tags.add('West'); }
  else if (RegExp(r'\bnorth\b|uttar|उत्तर').hasMatch(text)) { brief.facing = 'N'; tags.add('North'); }
  else if (RegExp(r'\bsouth\b|dakshin|दक्षिण').hasMatch(text)) { brief.facing = 'S'; tags.add('South'); }

  // BHK
  final bhkM = RegExp(r'(\d)\s*bhk').firstMatch(text);
  if (bhkM != null) {
    brief.bhk = int.parse(bhkM.group(1)!).clamp(1, 5);
    tags.add('${brief.bhk}BHK');
  }

  // Floors
  if (RegExp(r'g\s*\+\s*3|4\s*floor').hasMatch(text)) { brief.floors = 4; tags.add('G+3'); }
  else if (RegExp(r'g\s*\+\s*2|triplex|3\s*floor').hasMatch(text)) { brief.floors = 3; tags.add('G+2'); }
  else if (RegExp(r'g\s*\+\s*1|duplex|2\s*floor|1st\s*floor|first\s*floor|double').hasMatch(text)) { brief.floors = 2; tags.add('G+1'); }
  else if (RegExp(r'single|ground\s*only|1\s*floor').hasMatch(text)) { brief.floors = 1; tags.add('G'); }

  // Shop / OTS / Separate WC / Drawing / Store / Utility
  if (RegExp(r'shop|dukan|storefront|commercial|दुकान').hasMatch(text)) { brief.extras['shop'] = true; tags.add('Shop'); }
  if (RegExp(r'no\s*shop').hasMatch(text)) { brief.extras['shop'] = false; tags.add('No Shop'); }
  if (RegExp(r'\bots\b|shaft|open\s*to\s*sky|lightwell').hasMatch(text)) { brief.extras['ots'] = true; tags.add('OTS'); }
  if (RegExp(r'separate\s*(?:wc|toilet|bath|washroom)|alag').hasMatch(text)) { brief.washroomMode = 'separate'; tags.add('Sep WC'); }
  else if (RegExp(r'combined\s*(?:wc|toilet|bath|washroom)|attach').hasMatch(text)) { brief.washroomMode = 'combined'; tags.add('Comb WC'); }
  if (RegExp(r'drawing|baithak|parlour').hasMatch(text)) { brief.drawingHallMode = 'separate'; brief.extras['drawing'] = true; tags.add('Drawing'); }
  if (RegExp(r'open\s*kitchen|modular').hasMatch(text)) { brief.kitchenStyle = 'open'; tags.add('Open Kitchen'); }
  if (RegExp(r'parallel\s*kitchen').hasMatch(text)) { brief.kitchenStyle = 'parallel'; tags.add('Parallel Kitchen'); }
  if (RegExp(r'bike').hasMatch(text)) { brief.extras['bikeParking'] = true; tags.add('Bike'); }
  if (RegExp(r'car\s*parking|garage|\bparking\b|पार्किंग').hasMatch(text)) { brief.extras['parking'] = true; tags.add('Parking'); }
  if (RegExp(r'pooja|puja|mandir|पूजा|देवघर').hasMatch(text)) { brief.extras['pooja'] = true; tags.add('Pooja'); }
  if (RegExp(r'garden|lawn|बगीचा').hasMatch(text)) { brief.extras['garden'] = true; tags.add('Garden'); }
  if (RegExp(r'courtyard|angan|आंगन').hasMatch(text)) { brief.extras['courtyard'] = true; tags.add('Courtyard'); }
  if (RegExp(r'balcony|sit[\s-]*out|बालकनी').hasMatch(text)) { brief.extras['balcony'] = true; tags.add('Balcony'); }
  if (RegExp(r'study|office|wfh').hasMatch(text)) { brief.extras['study'] = true; tags.add('Study'); }
  if (RegExp(r'lift|elevator').hasMatch(text)) { brief.extras['lift'] = true; tags.add('Lift'); }
  if (RegExp(r'solar').hasMatch(text)) { brief.extras['solar'] = true; tags.add('Solar'); }
  if (RegExp(r'store\s*room').hasMatch(text)) { brief.extras['store'] = true; tags.add('Store'); }

  // Brick / wall width
  if (RegExp(r'9\s*(?:inch|")|230\s*mm').hasMatch(text)) { brief.outerWallIn = 9.0; tags.add('9" Wall'); }
  else if (RegExp(r'4\.5\s*(?:inch|")|115\s*mm|4\s*inch').hasMatch(text)) { brief.outerWallIn = 4.5; tags.add('4.5" Wall'); }
  if (RegExp(r'\baac\b|block').hasMatch(text)) { brief.masonry = 'aac'; brief.brickPreset = 'aac_150'; tags.add('AAC'); }
  else if (RegExp(r'fly\s*ash').hasMatch(text)) { brief.masonry = 'brick'; brief.brickPreset = 'fly_ash'; tags.add('Fly Ash'); }
  else if (RegExp(r'red\s*brick|lal\s*eent|brick').hasMatch(text)) { brief.masonry = 'brick'; brief.brickPreset = 'red_std'; tags.add('Red Brick'); }

  // Finish grade
  if (RegExp(r'luxury|italian|marble|mansion').hasMatch(text)) { brief.quality = 'luxury'; tags.add('Luxury'); }
  else if (RegExp(r'premium|high[\s-]*end').hasMatch(text)) { brief.quality = 'premium'; tags.add('Premium'); }
  else if (RegExp(r'budget|basic|simple|economy|rental|middle').hasMatch(text)) { brief.quality = 'basic'; tags.add('Basic'); }

  // Style
  if (RegExp(r'tropical|kerala|sloped').hasMatch(text)) { brief.style = 'tropical'; tags.add('Tropical'); }
  else if (RegExp(r'classic|royal|colonial').hasMatch(text)) { brief.style = 'neoclassical'; tags.add('Neo-Classical'); }
  else if (RegExp(r'contemp|villa').hasMatch(text)) { brief.style = 'contemporary'; tags.add('Contemporary'); }
  else if (RegExp(r'minimal|modern').hasMatch(text)) { brief.style = 'modern'; tags.add('Modern'); }

  // Cities
  const aliases = {
    'mumbai': 'mumbai', 'bombay': 'mumbai', 'delhi': 'delhi', 'noida': 'delhi', 'ncr': 'delhi',
    'bengaluru': 'bengaluru', 'bangalore': 'bengaluru', 'pune': 'pune', 'hyderabad': 'hyderabad',
    'chennai': 'chennai', 'kolkata': 'kolkata', 'ahmedabad': 'ahmedabad', 'jaipur': 'jaipur',
    'kochi': 'kochi', 'lucknow': 'lucknow', 'indore': 'indore', 'patna': 'patna',
  };
  for (final e in aliases.entries) {
    if (text.contains(e.key)) {
      brief.city = e.value;
      tags.add(e.key);
      break;
    }
  }

  return PromptParseResult(tags);
}
