/// ISO 3166-1 alpha-2 country codes.
///
/// The mediator API expects option-set **codes** for journey-origin fields
/// (`countryJourneyStarted` and the `c0lAgxOeymb` attribute) — e.g. `KE`, not
/// `Kenya`. The web portal sends codes, so the mobile client must too.
///
/// Keys are the display names returned by
/// `BookingDhis2DataSource.getCountries()`, plus common aliases.
const Map<String, String> kCountryCodes = {
  'Afghanistan': 'AF',
  'Albania': 'AL',
  'Algeria': 'DZ',
  'Angola': 'AO',
  'Argentina': 'AR',
  'Australia': 'AU',
  'Austria': 'AT',
  'Bangladesh': 'BD',
  'Belgium': 'BE',
  'Benin': 'BJ',
  'Bolivia': 'BO',
  'Botswana': 'BW',
  'Brazil': 'BR',
  'Burkina Faso': 'BF',
  'Burundi': 'BI',
  'Cambodia': 'KH',
  'Cameroon': 'CM',
  'Canada': 'CA',
  'Central African Republic': 'CF',
  'Chad': 'TD',
  'Chile': 'CL',
  'China': 'CN',
  'Colombia': 'CO',
  'Congo': 'CG',
  'Costa Rica': 'CR',
  'Croatia': 'HR',
  'Cuba': 'CU',
  'Cyprus': 'CY',
  'Czech Republic': 'CZ',
  'Czechia': 'CZ',
  'DR Congo': 'CD',
  'Democratic Republic of the Congo': 'CD',
  'Denmark': 'DK',
  'Djibouti': 'DJ',
  'Ecuador': 'EC',
  'Egypt': 'EG',
  'El Salvador': 'SV',
  'Equatorial Guinea': 'GQ',
  'Eritrea': 'ER',
  'Estonia': 'EE',
  'Ethiopia': 'ET',
  'Finland': 'FI',
  'France': 'FR',
  'Gabon': 'GA',
  'Gambia': 'GM',
  'Germany': 'DE',
  'Ghana': 'GH',
  'Greece': 'GR',
  'Guatemala': 'GT',
  'Guinea': 'GN',
  'Guinea-Bissau': 'GW',
  'Haiti': 'HT',
  'Honduras': 'HN',
  'Hungary': 'HU',
  'India': 'IN',
  'Indonesia': 'ID',
  'Iran': 'IR',
  'Iraq': 'IQ',
  'Ireland': 'IE',
  'Israel': 'IL',
  'Italy': 'IT',
  'Ivory Coast': 'CI',
  'Jamaica': 'JM',
  'Japan': 'JP',
  'Jordan': 'JO',
  'Kazakhstan': 'KZ',
  'Kenya': 'KE',
  'Kuwait': 'KW',
  'Lebanon': 'LB',
  'Lesotho': 'LS',
  'Liberia': 'LR',
  'Libya': 'LY',
  'Madagascar': 'MG',
  'Malawi': 'MW',
  'Malaysia': 'MY',
  'Mali': 'ML',
  'Mauritania': 'MR',
  'Mauritius': 'MU',
  'Mexico': 'MX',
  'Morocco': 'MA',
  'Mozambique': 'MZ',
  'Myanmar': 'MM',
  'Namibia': 'NA',
  'Nepal': 'NP',
  'Netherlands': 'NL',
  'New Zealand': 'NZ',
  'Nicaragua': 'NI',
  'Niger': 'NE',
  'Nigeria': 'NG',
  'North Korea': 'KP',
  'Norway': 'NO',
  'Oman': 'OM',
  'Pakistan': 'PK',
  'Palestine': 'PS',
  'Panama': 'PA',
  'Papua New Guinea': 'PG',
  'Paraguay': 'PY',
  'Peru': 'PE',
  'Philippines': 'PH',
  'Poland': 'PL',
  'Portugal': 'PT',
  'Qatar': 'QA',
  'Romania': 'RO',
  'Russia': 'RU',
  'Rwanda': 'RW',
  'Saudi Arabia': 'SA',
  'Senegal': 'SN',
  'Serbia': 'RS',
  'Sierra Leone': 'SL',
  'Singapore': 'SG',
  'Somalia': 'SO',
  'South Africa': 'ZA',
  'South Korea': 'KR',
  'South Sudan': 'SS',
  'Spain': 'ES',
  'Sri Lanka': 'LK',
  'Sudan': 'SD',
  'Sweden': 'SE',
  'Switzerland': 'CH',
  'Syria': 'SY',
  'Tanzania': 'TZ',
  'United Republic of Tanzania': 'TZ',
  'Taiwan': 'TW',
  'Thailand': 'TH',
  'Togo': 'TG',
  'Tunisia': 'TN',
  'Turkey': 'TR',
  'Turkey (Turkiye)': 'TR',
  'UAE': 'AE',
  'United Arab Emirates': 'AE',
  'Uganda': 'UG',
  'Ukraine': 'UA',
  'United Kingdom': 'GB',
  'United States': 'US',
  'United States of America': 'US',
  'Uruguay': 'UY',
  'Uzbekistan': 'UZ',
  'Venezuela': 'VE',
  'Vietnam': 'VN',
  'Yemen': 'YE',
  'Zambia': 'ZM',
  'Zimbabwe': 'ZW',
};

/// Resolves a country display name (or an already-formed code) to its
/// ISO 3166-1 alpha-2 code.
///
/// - Passes through values that are already 2-letter codes (case-insensitive),
///   normalised to upper case.
/// - Falls back to the trimmed input when the name is unknown, so an unmapped
///   value is never silently dropped.
String toCountryCode(String country) {
  final trimmed = country.trim();
  if (trimmed.isEmpty) return '';

  final asCode = trimmed.toUpperCase();
  if (asCode.length == 2 && RegExp(r'^[A-Z]{2}$').hasMatch(asCode)) {
    return asCode;
  }

  return kCountryCodes[trimmed] ??
      kCountryCodes[trimmed.toLowerCase()] ??
      _caseInsensitiveLookup(trimmed) ??
      trimmed;
}

String? _caseInsensitiveLookup(String name) {
  final lower = name.toLowerCase();
  for (final entry in kCountryCodes.entries) {
    if (entry.key.toLowerCase() == lower) return entry.value;
  }
  return null;
}
