String asciiDigits(String input) => input.replaceAllMapped(
  RegExp(r'[۰-۹٠-٩]'),
  (match) => (match[0]!.codeUnitAt(0) & 0x0f).toString(),
);

String normalizeIranianPhone(String input) {
  final digits = asciiDigits(input).replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('0098') && digits.length == 14) {
    return '+98${digits.substring(4)}';
  }
  if (digits.startsWith('98') && digits.length == 12) {
    return '+$digits';
  }
  if (digits.startsWith('0') && digits.length == 11) {
    return '+98${digits.substring(1)}';
  }
  if (digits.length == 10 && digits.startsWith('9')) return '+98$digits';
  return input.trim();
}

bool isValidIranianPhone(String input) =>
    RegExp(r'^\+989\d{9}$').hasMatch(normalizeIranianPhone(input));

bool isValidIranianNationalId(String input) {
  final value = asciiDigits(input).replaceAll(RegExp(r'\D'), '');
  return value.length == 10;
}

String maskNationalId(String value) {
  final digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 4) return '••••••••••';
  return '••••••${digits.substring(digits.length - 4)}';
}
