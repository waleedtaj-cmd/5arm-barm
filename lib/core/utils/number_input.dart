/// Normalize numeric input for English keyboards.
/// Trims whitespace and removes thousands separators.
String normalizeNumber(String value) {
  return value.trim().replaceAll(',', '');
}
