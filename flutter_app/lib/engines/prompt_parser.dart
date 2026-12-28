import '../models/house_models.dart';

class PromptParseResult {
  const PromptParseResult(this.tags);
  final List<String> tags;
}

PromptParseResult applyPromptToBrief(String rawText, HouseBrief brief) {
  final text = rawText.toLowerCase().trim();
  if (text.isEmpty) return const PromptParseResult([]);
  final tags = <String>[];

  // Dimensions like 30x45 / 40 by 60 / 30*50
  final dimRe = RegExp(r'(\d{2,3}(?:\.\d+)?)\s*(?:m|ft|feet)?\s*[x×*]+\s*(\d{2,3}(?:\.\d+)?)\s*(m|ft|feet)?');
  final dim = dimRe.firstMatch(text);
  if (dim != null) {
    var w = double.tryParse(dim.group(1)!) ?? 30;
    var l = double.tryParse(dim.group(2)!) ?? 45;
    if (dim.group(0)!.contains(RegExp(r'\bm\b')) && w < 30 && l < 40) {
      w *= 3.28084;
      l *= 3.28084;
    }
    if (w >= 15 && w <= 120 && l >= 20 && l <= 150) {
      brief.width = w.roundToDouble();
      brief.length = l.roundToDouble();
      tags.add('${brief.width.toInt()}×${brief.length.toInt()} ft');
    }
  } else {
    final areaM = RegExp(r'(\d{3,5})\s*(?:sq\s*\.?\s*ft|sqft)').firstMatch(text);
    final gajM = RegExp(r'(\d{2,4})\s*(?:gaj|sqyd)').firstMatch(text);
    if (areaM != null || gajM != null) {
      final sqft = areaM != null ? int.parse(areaM.group(1)!) : int.parse(gajM!.group(1)!) * 9;
      if (sqft >= 400 && sqft <= 10000) {
        final w = (sqft * 0.67);
        final rw = w > 0 ? (w < 324 ? 18 : (w).round()) : 30;
        final calcW = rw > 120 ? 30 : rw;
        brief.width = (sqft / ((sqft / 30).clamp(24, 90))).clamp(18, 90).roundToDouble();
        brief.length = (sqft / brief.width).clamp(24, 140).roundToDouble();
        tags.add('${calcW}sf → ${brief.width.toInt()}×${brief.length.toInt()}');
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
  else if (RegExp(r'g\s*\+\s*1|duplex|2\s*floor|double').hasMatch(text)) { brief.floors = 2; tags.add('G+1'); }
  else if (RegExp(r'single|ground\s*only|1\s*floor').hasMatch(text)) { brief.floors = 1; tags.add('G'); }

  // Amenities
  if (RegExp(r'parking|garage|car|पार्किंग').hasMatch(text)) { brief.extras['parking'] = true; tags.add('Parking'); }
  if (RegExp(r'pooja|puja|mandir|पूजा|देवघर').hasMatch(text)) { brief.extras['pooja'] = true; tags.add('Pooja'); }
  if (RegExp(r'garden|lawn|बगीचा').hasMatch(text)) { brief.extras['garden'] = true; tags.add('Garden'); }
  if (RegExp(r'courtyard|angan|आंगन').hasMatch(text)) { brief.extras['courtyard'] = true; tags.add('Courtyard'); }
  if (RegExp(r'balcony|sit[\s-]*out|बालकनी').hasMatch(text)) { brief.extras['balcony'] = true; tags.add('Balcony'); }
  if (RegExp(r'study|office|wfh').hasMatch(text)) { brief.extras['study'] = true; tags.add('Study'); }
  if (RegExp(r'lift|elevator').hasMatch(text)) { brief.extras['lift'] = true; tags.add('Lift'); }
  if (RegExp(r'solar').hasMatch(text)) { brief.extras['solar'] = true; tags.add('Solar'); }

  // Finish grade
  if (RegExp(r'luxury|italian|marble|mansion').hasMatch(text)) { brief.quality = 'luxury'; tags.add('Luxury'); }
  else if (RegExp(r'premium|high[\s-]*end').hasMatch(text)) { brief.quality = 'premium'; tags.add('Premium'); }
  else if (RegExp(r'budget|basic|simple|economy|rental').hasMatch(text)) { brief.quality = 'basic'; tags.add('Basic'); }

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
