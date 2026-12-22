class DHIS2IDs {
  DHIS2IDs._();

  // Program
  static const String program = 'rDlK50Tc8rt';

  // Program Stages
  static const String travelHistoryStage = 'as8achp5xJ6';
  static const String healthDeclarationStage = 'Sn3kSLdUY36';

  // Tracked Entity Type (Client)
  static const String trackedEntityType = 'MCPQUTHX1Ze';

  // Organisation Unit GROUP that marks Ports of Entry.
  // Discovered from the server: "All PoEs Mainland". The web portal's
  // port-of-entry UIDs (e.g. Bukoba Airport `ViiD9s4vwmO`, Mwanza Airport
  // `FYKDsKg1ePs`) are members of this group.
  static const String portOfEntryGroup = 'a5KqFilguxP';

  // Offline fallback map of Port of Entry display name → org-unit UID.
  //
  // Mirrors the current members of [portOfEntryGroup] on the server so the
  // booking form works fully offline and startup does not need to download the
  // whole organisation-unit tree. Refresh from the server group when it changes.
  static const Map<String, String> portOfEntryUids = {
    'Arusha Airport': 'j7EZnVuXl3C',
    'Bagamoyo Sea Port': 'WQ4l6sziwWH',
    'Bukoba Airport': 'ViiD9s4vwmO',
    'Bukoba Lake port': 'nqKR1Lum1jL',
    'Dar es Salaam Julius Nyerere International Airport(JNIA)': 'K2vzLZeTssW',
    'Dar es salaam Sea Port': 'NfUDYou2cXU',
    'Dodoma Airport': 'bRyC9c6ZQ2W',
    'Holili OSBP': 'uCACuMjwev7',
    'Horohoro OSBP': 'SmrQwwo2tKQ',
    'Ikola Lake Port': 'TI1WoEK5UKS',
    'Iringa Airport': 'w7EwzM9kNpJ',
    'Isaka Dryport': 'Q79MDA2Ao0M',
    'Isongole': 'UG2PWdIAAl2',
    'Kabanga osbp': 'N1LeuqwB1I6',
    'Kabwe Lake Port': 'hFQZb9j6VEC',
    'Kagunga Lake Port': 'bKu88YZYxkk',
    'Karema Lake Port': 'mAN6DpWdDzs',
    'Kasanga Lake Port': 'iMlRfOiH8Wa',
    'Kasesya': 'YkbUBPdAutm',
    'Kasumulu OSBP': 'z4w4qig5Lf2',
    'Kemondo Bay Port': 'Q9RLyDiZQOE',
    'Kibirizi Lake Port': 'rHAwXw03m75',
    'Kigoma Airport': 'FZdnvtnwHRu',
    'Kigoma Lake Port': 'esP2al6HDCE',
    'Kilambo Border': 'TPFqMavqCQA',
    'Kilimanjaro International Airport': 'sXvhJ1kCNq9',
    'Kirando Lake Port': 'QuSTxyplYcd',
    'Kyaka Border': 'VTZgDCydGOk',
    'Mabamba': 'Sqi48W3i8LP',
    'Manyovu Poe': 'RpY7TVTydd1',
    'Mbamba-bay Lake Port': 'pGGJnHZTg8h',
    'Mkenda': 'Y0OhXBWRX0Q',
    'Mkunya': 'jnGeRNzI9v3',
    'Mpanda Airport': 'QRQUDhXYOHz',
    'Mtambaswala Poe': 'LcjTdhelgmg',
    'Mtwara Airport': 'JF7U96sSPRr',
    'Mtwara Seaport': 'vf8WURKd0Ul',
    'Murongo Border': 'rUkLLjfm9iQ',
    'Murusagamba Border': 'a2ek5dziKS5',
    'Musoma Airport': 'PZbeZ4QawFl',
    'Mutukula OSBP': 'yde3XPpIM7z',
    'Mwanza Airport': 'FYKDsKg1ePs',
    'Mwanza Lake Port': 'hlaLdVTw3b2',
    'Namanga OSBP': 'exgyANQ79k4',
    'Pangani Sea Port': 'tPi7PuDXcXy',
    'Rusumo OSBP': 'uNrs1qqtl6Y',
    'SGR Pugu Station': 'LHlN1xvh4Ub',
    'SGR- Dar es Salaam': 't0PHWrYph6o',
    'SGR- Dodoma': 'bEvkZxa0zTz',
    'SGR- Morogoro': 'bnf7pxmRt21',
    'Sirari OSBP': 'Bwfb8cAzOse',
    'Songea Airport': 'pWnyFMB9XHB',
    'Songwe Airport': 'qqaSmshegip',
    'Tabora Airport': 'sXQh3Afal5Q',
    'Tanga Airport': 'OqbZ738L3k9',
    'Tanga Seaport': 'ubnLmxinqvr',
    'Tarakea Border': 'bJcCRrj4PN5',
    'Tunduma Border': 'a8bZsNdpkv1',
    'Wampembe Lake Port': 'RdkPc0Je45p',
  };

  // Passport / Identifier attribute
  static const String passportNumberAttr = 'zxdIGVIuhWU';

  // ATTRIBUTE IDs (person-level, on TrackedEntityInstance)
  // personal_details
  static const String firstNameAttr = 'rLh3jEH2vNa';
  static const String middleNameAttr = 'qvKJ87n7bz5';
  static const String surnameAttr = 'ENRjVGxVL6l';

  // nationality_gender_details
  static const String genderAttr = 'oindugucx72';
  static const String dateOfBirthAttr = 'NI0QRzJvQ0k';
  static const String nationalityAttr = 'GqZ0ajzb0SF';

  // arrival_details
  static const String vesselNameAttr = 'VO6yOcpsgvc';
  static const String seatNumberAttr = 'BlCTwevCKFD';

  // visit_purpose_details
  static const String visitingPurposeAttr = 'zyC7l0mhZte';
  // TODO(C6): map to booking when otherVisitingPurpose field is added to Booking entity
  static const String otherVisitingPurposeAttr = 'qiB2CZOGnq0';
  static const String durationOfStayTzAttr = 'xecQx9mtG7K';

  // physical_contact_in_tanzania
  static const String physicalAddressAttr = 'uqd4TLieMyV';
  static const String hotelNameAttr = 'Pnc4KE1NbiV';

  // contact_in_tanzania
  static const String phoneNumberAttr = 'gNkLFyRTjpw';
  static const String emailAttr = 'P14fDzABGbR';

  // travel_history
  static const String countryJourneyStartedAttr = 'c0lAgxOeymb';

  // departure_details
  static const String countriesVisitedCountAttr = 'lHMYu9Te83R';

  // DATA ELEMENT IDs — Travel History stage (as8achp5xJ6), repeatable (countries_visited)
  static const String countryVisitedDE = 'w4GGpmEEUHc';
  static const String provinceDE = 'J3bf9ppqRr9';
  static const String dateOfVisitCountryDE = 'S1aglLTHAHs';
  static const String numberDaysCountryVisitDE = 'NEgmzir4zs7';

  // DATA ELEMENT IDs — Health & Declaration stage (Sn3kSLdUY36)
  // health_conditions (17 symptom fields)
  static const String symptmFeverDE = 'EWZcuvPOrJF';
  static const String sympMusclePainDE = 'Ya67RKSChtf';
  static const String sympSwollenGlandsDE = 'ChHn5nykxXI';
  static const String sympVomitingDE = 'qcRlAy9MStY';
  static const String sympDifficultBreathingDE = 'fyzp8BpsPMl';
  static const String sympSkinRashDE = 'SeKu9WMNh16';
  static const String sympJaundiceDE = 'JawhrWlrehx';
  static const String sympBodyWeaknessDE = 'yOScHb5cBN3';
  static const String sympHeadacheDE = 'cYI3B3KwLX5';
  static const String sympLossAppetiteDE = 'piVmaq1hr2k';
  static const String sympChestPainDE = 'HahhmzRvwu8';
  static const String sympDiarrheaDE = 'IrFWIj5ks2p';
  static const String sympUnusualBleedingDE = 'tEeXlLZAx9W';
  static const String sympFluDE = 'diAKanXKJG3';
  static const String sympDifficultSwallowingDE = 'qZMQ7x3S2CZ';
  static const String sympChillsDE = 'rhgMIm9UX2Z';
  static const String sympParalysisDE = 'nBJPMl3Aqsb';

  // other_health_conditions
  static const String otherSymptomsDE = 'wzsQWMhoKwM';

  // exposure
  static const String exposureVisitedOutbreakAreaDE = 'Ss5EUSnztys';
  static const String exposureCareForSickDE = 'oi4fkL6lZd3';
  static const String exposureParticipateBurialDE = 'ya8XBTYJvRR';

  // declaration
  static const String declareTsfDE = 'hkbXrBQuVil';

  // All Tracked Entity Attribute IDs used in AfyaMsafiri
  static const List<String> trackedEntityAttributes = [
    firstNameAttr,
    middleNameAttr,
    surnameAttr,
    genderAttr,
    dateOfBirthAttr,
    nationalityAttr,
    vesselNameAttr,
    seatNumberAttr,
    visitingPurposeAttr,
    otherVisitingPurposeAttr,
    durationOfStayTzAttr,
    physicalAddressAttr,
    hotelNameAttr,
    phoneNumberAttr,
    emailAttr,
    countryJourneyStartedAttr,
    countriesVisitedCountAttr,
  ];

  // All Data Element IDs used in AfyaMsafiri
  static const List<String> dataElements = [
    countryVisitedDE,
    provinceDE,
    dateOfVisitCountryDE,
    numberDaysCountryVisitDE,
    symptmFeverDE,
    sympMusclePainDE,
    sympSwollenGlandsDE,
    sympVomitingDE,
    sympDifficultBreathingDE,
    sympSkinRashDE,
    sympJaundiceDE,
    sympBodyWeaknessDE,
    sympHeadacheDE,
    sympLossAppetiteDE,
    sympChestPainDE,
    sympDiarrheaDE,
    sympUnusualBleedingDE,
    sympFluDE,
    sympDifficultSwallowingDE,
    sympChillsDE,
    sympParalysisDE,
    otherSymptomsDE,
    exposureVisitedOutbreakAreaDE,
    exposureCareForSickDE,
    exposureParticipateBurialDE,
    declareTsfDE,
  ];
}
