class ChecksumValidator {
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
