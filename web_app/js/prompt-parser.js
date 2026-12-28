// ==========================================================================
// Aavaas AI by ARD Corp — Natural Language Requirement Parser
// Parses English & Hinglish home briefs into structured plot requirements.
// ==========================================================================

export function parseBriefPrompt(rawText, currentBrief) {
  const text = (rawText || '').toLowerCase().trim();
  if (!text) return { patch: {}, parsedTags: [] };

  const patch = {};
  const parsedTags = [];

  // 1. Dimensions: "30x45", "30 x 50", "40 by 60", "30*40", "10m x 15m"
  const dimMatch = text.match(/(\d{2,3}(?:\.\d+)?)\s*(?:m|meter|metre|ft|feet)?\s*[x×*by]+\s*(\d{2,3}(?:\.\d+)?)\s*(m|meter|metre|ft|feet)?/i);
  if (dimMatch) {
    let w = parseFloat(dimMatch[1]);
    let l = parseFloat(dimMatch[2]);
    const isMeters = /\b(m|meter|metre)\b/.test(dimMatch[0]) && w < 30 && l < 40;
    if (isMeters) {
      w = Math.round(w * 3.28084);
      l = Math.round(l * 3.28084);
    }
    if (w >= 15 && w <= 120 && l >= 20 && l <= 150) {
      patch.width = Math.round(w);
      patch.length = Math.round(l);
      parsedTags.push(`${patch.width}×${patch.length} ft`);
    }
  } else {
    // Area in sq ft: "1200 sqft" / "1500 sq ft" / "100 gaj"
    const areaMatch = text.match(/(\d{3,5})\s*(?:sq\s*\.?\s*ft|sqft|sft)/i);
    const gajMatch = text.match(/(\d{2,4})\s*(?:gaj|sq\s*\.?\s*yd|sqyd)/i);
    if (areaMatch || gajMatch) {
      const sqft = areaMatch ? parseInt(areaMatch[1], 10) : parseInt(gajMatch[1], 10) * 9;
      if (sqft >= 400 && sqft <= 10000) {
        const w = Math.max(18, Math.round(Math.sqrt(sqft * 0.67)));
        const l = Math.max(25, Math.round(sqft / w));
        patch.width = w;
        patch.length = l;
        parsedTags.push(`~${sqft} sq ft (${w}×${l})`);
      }
    }
  }

  // 2. Facing direction (English + Hinglish)
  if (/north[\s-]*east|\bne\b|ishaan|ईशान/.test(text)) { patch.facing = 'NE'; parsedTags.push('NE facing'); }
  else if (/north[\s-]*west|\bnw\b|vayu|वायव्य/.test(text)) { patch.facing = 'NW'; parsedTags.push('NW facing'); }
  else if (/south[\s-]*east|\bse\b|agni|आग्नेय/.test(text)) { patch.facing = 'SE'; parsedTags.push('SE facing'); }
  else if (/south[\s-]*west|\bsw\b|nairuti|नैऋत्य/.test(text)) { patch.facing = 'SW'; parsedTags.push('SW facing'); }
  else if (/\beast\b|poorv|purv|पूर्व/.test(text)) { patch.facing = 'E'; parsedTags.push('East facing'); }
  else if (/\bwest\b|pashchim|पश्चिम/.test(text)) { patch.facing = 'W'; parsedTags.push('West facing'); }
  else if (/\bnorth\b|uttar|उत्तर/.test(text)) { patch.facing = 'N'; parsedTags.push('North facing'); }
  else if (/\bsouth\b|dakshin|दक्षिण/.test(text)) { patch.facing = 'S'; parsedTags.push('South facing'); }

  // 3. BHK
  const bhkMatch = text.match(/(\d)\s*bhk/i);
  if (bhkMatch) {
    const b = Math.min(5, Math.max(1, parseInt(bhkMatch[1], 10)));
    patch.bhk = b;
    parsedTags.push(`${b}BHK`);
  }

  // 4. Floors
  if (/g\s*\+\s*3|4\s*floor|four\s*floor|four\s*stor/.test(text)) { patch.floors = 4; parsedTags.push('G+3'); }
  else if (/g\s*\+\s*2|triplex|3\s*floor|three\s*floor/.test(text)) { patch.floors = 3; parsedTags.push('G+2'); }
  else if (/g\s*\+\s*1|duplex|2\s*floor|two\s*floor|double\s*stor|दो\s*मंजिल/.test(text)) { patch.floors = 2; parsedTags.push('G+1 Duplex'); }
  else if (/single\s*floor|ground\s*only|1\s*floor|\bg\s*only\b/.test(text)) { patch.floors = 1; parsedTags.push('Ground'); }

  // 5. Amenities
  const extras = { ...(currentBrief?.extras || {}) };
  if (/parking|garage|car\s*porch|पार्किंग/.test(text)) { extras.parking = true; parsedTags.push('Parking'); }
  if (/no\s*parking/.test(text)) { extras.parking = false; }
  if (/pooja|puja|mandir|prayer|temple|पूजा|देवघर/.test(text)) { extras.pooja = true; parsedTags.push('Pooja Room'); }
  if (/garden|lawn|greenery|बगीचा/.test(text)) { extras.garden = true; parsedTags.push('Garden'); }
  if (/courtyard|angan|aangan|open\s*to\s*sky|आंगन|अंगण/.test(text)) { extras.courtyard = true; parsedTags.push('Courtyard'); }
  if (/balcony|sit[\s-]*out|veranda|बालकनी/.test(text)) { extras.balcony = true; parsedTags.push('Balcony'); }
  if (/study|office|wfh|library|स्टडी/.test(text)) { extras.study = true; parsedTags.push('Study'); }
  if (/lift|elevator|लिफ्ट/.test(text)) { extras.lift = true; parsedTags.push('Lift'); }
  if (/solar|सोलर/.test(text)) { extras.solar = true; parsedTags.push('Solar'); }
  patch.extras = extras;

  // 6. Finish Grade
  if (/luxury|italian|marble|mansion|ultra/.test(text)) { patch.quality = 'luxury'; parsedTags.push('Luxury'); }
  else if (/premium|modern\s*villa|high[\s-]*end/.test(text)) { patch.quality = 'premium'; parsedTags.push('Premium'); }
  else if (/budget|economy|basic|simple|rental|cheap|low\s*cost/.test(text)) { patch.quality = 'basic'; parsedTags.push('Basic'); }
  else if (/standard/.test(text)) { patch.quality = 'standard'; parsedTags.push('Standard'); }

  // 7. Architectural Style
  if (/tropical|kerala|sloped|traditional|courtyard\s*house/.test(text)) { patch.style = 'tropical'; parsedTags.push('Tropical'); }
  else if (/neo[\s-]*classic|classic|royal|colonial|palace/.test(text)) { patch.style = 'neoclassical'; parsedTags.push('Neo-Classical'); }
  else if (/contemp|villa/.test(text)) { patch.style = 'contemporary'; parsedTags.push('Contemporary'); }
  else if (/minimal|modern/.test(text)) { patch.style = 'modern'; parsedTags.push('Modern'); }

  // 8. City detection
  const cityAliases = [
    ['mumbai', /mumbai|bombay|thane|navi\s*mumbai/],
    ['delhi', /delhi|ncr|noida|gurgaon|gurugram|ghaziabad|faridabad/],
    ['bengaluru', /bengaluru|bangalore|blr/],
    ['pune', /pune/],
    ['hyderabad', /hyderabad|hyd/],
    ['chennai', /chennai|madras/],
    ['kolkata', /kolkata|calcutta/],
    ['ahmedabad', /ahmedabad|gandhinagar/],
    ['jaipur', /jaipur/],
    ['kochi', /kochi|cochin|ernakulam/],
    ['lucknow', /lucknow/],
    ['indore', /indore/],
    ['patna', /patna/]
  ];
  for (const [id, re] of cityAliases) {
    if (re.test(text)) {
      patch.city = id;
      parsedTags.push(id.charAt(0).toUpperCase() + id.slice(1));
      break;
    }
  }

  return { patch, parsedTags };
}
