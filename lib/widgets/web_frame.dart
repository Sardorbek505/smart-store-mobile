import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Ширина, после которой веб-версия перестаёт растягиваться.
const _phoneWidth = 430.0;

/// На широком экране компьютера показываем приложение колонкой размером с телефон.
class WebFrame extends StatelessWidget {
  const WebFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= _phoneWidth) return child;
    return ColoredBox(
      color: C.ink,
      child: Center(
        child: SizedBox(
          width: _phoneWidth,
          child: MediaQuery(
            data: media.copyWith(size: Size(_phoneWidth, media.size.height)),
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}
