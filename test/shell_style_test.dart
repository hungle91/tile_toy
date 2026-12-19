import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/features/shell/shell_style.dart';

void main() {
  // Expected values are the table in docs/design/design-system.md, 5.1.
  test('rim, well and highlight follow the shell rule', () {
    int rgb(Color color) => color.toARGB32() & 0xFFFFFF;

    expect(rgb(ShellStyle.yellow.rim), 0xCBA53B);
    expect(rgb(ShellStyle.yellow.well), 0xA88931);
    expect(rgb(ShellStyle.yellow.highlight), 0xFBE19A);
    expect(rgb(ShellStyle.stripes.rim), 0x5996C6);
    expect(rgb(ShellStyle.transparent.rim), 0xBAC5C6);
    expect(rgb(ShellStyle.transparent.well), 0x848B8C);
  });
}
