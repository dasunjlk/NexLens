class ChecksumValidator {
  bool validateEAN8(String code) {
    if (code.length != 8 || !_digitsOnly(code)) {
      return false;
    }

    var sum = 0;
    for (var index = 0; index < 7; index++) {
      final digit = int.parse(code[index]);
      sum += digit * (index.isEven ? 3 : 1);
    }

    final checkDigit = (10 - (sum % 10)) % 10;
    return checkDigit == int.parse(code[7]);
  }

  bool validateEAN13(String code) {
    if (code.length != 13 || !_digitsOnly(code)) {
      return false;
    }

    var sum = 0;
    for (var index = 0; index < 12; index++) {
      final digit = int.parse(code[index]);
      sum += digit * (index.isEven ? 1 : 3);
    }

    final checkDigit = (10 - (sum % 10)) % 10;
    return checkDigit == int.parse(code[12]);
  }

  bool validateUPCA(String code) {
    if (code.length != 12 || !_digitsOnly(code)) {
      return false;
    }

    var sum = 0;
    for (var index = 0; index < 11; index++) {
      final digit = int.parse(code[index]);
      sum += digit * (index.isEven ? 3 : 1);
    }

    final checkDigit = (10 - (sum % 10)) % 10;
    return checkDigit == int.parse(code[11]);
  }

  bool validateUPCE(String code) {
    if (code.length != 8 || !_digitsOnly(code)) {
      return false;
    }

    final numberSystem = code[0];
    if (numberSystem != '0' && numberSystem != '1') {
      return false;
    }

    final digits = code.substring(1, 7);
    final expandedData = switch (digits[5]) {
      '0' || '1' || '2' =>
        '$numberSystem${digits.substring(0, 2)}${digits[5]}0000${digits.substring(2, 5)}',
      '3' =>
        '$numberSystem${digits.substring(0, 3)}00000${digits.substring(3, 5)}',
      '4' => '$numberSystem${digits.substring(0, 4)}00000${digits[5]}',
      _ => '$numberSystem${digits.substring(0, 5)}0000${digits[5]}',
    };

    return validateUPCA('$expandedData${code[7]}');
  }

  bool validateISBN13(String code) {
    if (!code.startsWith('978') && !code.startsWith('979')) {
      return false;
    }
    return validateEAN13(code);
  }

  bool validateISBN10(String code) {
    if (code.length != 10) {
      return false;
    }

    for (var index = 0; index < 9; index++) {
      if (!_isDigit(code[index])) {
        return false;
      }
    }

    final last = code[9].toUpperCase();
    if (!_isDigit(last) && last != 'X') {
      return false;
    }

    var sum = 0;
    for (var index = 0; index < 9; index++) {
      sum += int.parse(code[index]) * (10 - index);
    }
    sum += last == 'X' ? 10 : int.parse(last);

    return sum % 11 == 0;
  }

  bool validate(String code) {
    if (code.length == 8) {
      return validateEAN8(code) || validateUPCE(code);
    }
    if (code.length == 13) {
      if (code.startsWith('978') || code.startsWith('979')) {
        return validateISBN13(code);
      }
      return validateEAN13(code);
    }
    if (code.length == 12) {
      return validateUPCA(code);
    }
    if (code.length == 10) {
      return validateISBN10(code);
    }
    return false;
  }

  bool validateRetail(String code, String format) => switch (format) {
    'ean13' => validateEAN13(code),
    'ean8' => validateEAN8(code),
    'upca' => validateUPCA(code),
    'upce' => validateUPCE(code),
    _ => false,
  };

  bool _digitsOnly(String code) {
    return code.isNotEmpty &&
        code.codeUnits.every((unit) => unit >= 48 && unit <= 57);
  }

  bool _isDigit(String character) {
    return character.length == 1 &&
        character.codeUnitAt(0) >= 48 &&
        character.codeUnitAt(0) <= 57;
  }
}
