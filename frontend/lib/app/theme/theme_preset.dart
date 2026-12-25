enum ThemePreset {
  basicBlue,
  basicPurple,
  basicGray,
  basicRose,
  basicOrange,
  basicGreen,
  basicCyan,
  professionalBlue,
  professionalBlack,
  custom;

  static ThemePreset fromStored(String? value) => switch (value) {
    'classic' || 'basicBlue' => basicBlue,
    'iris' || 'basicPurple' => basicPurple,
    'grayTones' || 'basicGray' => basicGray,
    'crimsonRose' || 'basicRose' => basicRose,
    'autumn' || 'basicOrange' => basicOrange,
    'spring' || 'basicGreen' => basicGreen,
    'summer' || 'basicCyan' => basicCyan,
    'telegramLight' || 'telegramDark' || 'professionalBlue' =>
      professionalBlue,
    'oledLight' || 'oledDark' || 'professionalBlack' => professionalBlack,
    'custom' => custom,
    _ => basicBlue,
  };
}
