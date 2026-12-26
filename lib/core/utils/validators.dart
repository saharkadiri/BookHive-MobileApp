import 'package:flutter/services.dart';

final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _username = RegExp(r'^[a-z0-9_.]{3,30}$');

bool isValidEmail(String? value) => _email.hasMatch(value?.trim() ?? '');

bool isStrongPassword(String? value) =>
    value != null && value.length >= 8 && value.contains(RegExp(r'\d'));

bool isValidUsername(String? value) =>
    _username.hasMatch(value?.trim().toLowerCase() ?? '');

bool isValidPageCount(int? pages) =>
    pages != null && pages > 0 && pages <= 20000;

final _phone = RegExp(r'^(?:0|\+213|00213)(?:[567]\d{8}|[234]\d{7})$');
final _phoneSpacing = RegExp(r'[\s.\-]');

bool isValidPhone(String? value) =>
    _phone.hasMatch((value ?? '').replaceAll(_phoneSpacing, ''));

class PhoneInputFormatter extends TextInputFormatter {
  const PhoneInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length < oldValue.text.length) return newValue;
    final text = _fitted(newValue.text);
    if (text == newValue.text) return newValue;
    final cursor = newValue.selection.end.clamp(0, newValue.text.length);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: _fitted(newValue.text.substring(0, cursor)).length,
      ),
    );
  }

  static String _fitted(String text) {
    final kept = StringBuffer();
    var number = '';
    for (final char in text.split('')) {
      if (_phoneSpacing.hasMatch(char)) {
        if (number.isNotEmpty && number.length < _longest(number)) {
          kept.write(char);
        }
      } else if (char == '+' ? number.isEmpty : _digit.hasMatch(char)) {
        if (number.length >= _longest(number)) break;
        number += char;
        kept.write(char);
      }
    }
    return kept.toString();
  }

  static final _digit = RegExp(r'^\d$');

  static int _longest(String number) {
    final prefix = ['+213', '00213', '0'].firstWhere(
      number.startsWith,
      orElse: () => '',
    );
    if (prefix.isEmpty) return number.startsWith('+') ? 13 : 10;
    if (number.length == prefix.length) return prefix.length + 9;
    if (prefix == '0' && number.startsWith('00')) return 14;
    final isLandline = '234'.contains(number[prefix.length]);
    return prefix.length + (isLandline ? 8 : 9);
  }
}
