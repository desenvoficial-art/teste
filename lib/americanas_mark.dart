import 'package:flutter/material.dart';

const List<String> _markPathData = [
  r'''M34.953 0.278412H0V7.21997H34.953V0.278412Z''',
  r'''M21.9351 26.7612C21.6166 27.0359 21.2455 27.243 20.8444 27.3699C20.3814 27.519 19.9099 27.6404 19.4325 27.7335C18.9336 27.8265 18.4094 27.9111 17.8598 27.9702C17.3102 28.0294 16.7607 28.1224 16.1688 28.2154C15.6518 28.3162 15.1409 28.446 14.6385 28.6044C14.1718 28.7488 13.732 28.9687 13.3364 29.2554C12.9718 29.5358 12.6743 29.894 12.4655 30.3038C12.2239 30.8008 12.1078 31.3495 12.1273 31.9018C12.1117 32.4375 12.2278 32.9688 12.4655 33.4491C12.6797 33.8568 12.9976 34.201 13.3871 34.4468C13.804 34.7019 14.2662 34.8742 14.7484 34.9541C15.2751 35.0537 15.8103 35.1019 16.3464 35.0978C17.4395 35.1621 18.5295 34.9283 19.5001 34.4214C20.1964 34.0379 20.7795 33.4781 21.1911 32.798C21.5337 32.208 21.7551 31.5555 21.8421 30.8788C21.9165 30.3661 21.9589 29.8494 21.969 29.3315L21.9351 26.7612ZM6.03127 21.6882C6.06673 20.2626 6.48429 18.8727 7.24033 17.6636C7.93957 16.622 8.86797 15.7544 9.95439 15.1271C11.1049 14.4596 12.3598 13.9909 13.6661 13.7405C15.0306 13.4707 16.4182 13.3348 17.8091 13.3346C19.0903 13.3347 20.37 13.4223 21.6392 13.5967C22.8532 13.742 24.037 14.0757 25.148 14.586C26.1853 15.0827 27.0852 15.8258 27.7691 16.7505C28.4919 17.8301 28.8477 19.1138 28.7837 20.4115V33.4491C28.7937 34.5378 28.8699 35.6248 29.012 36.7043C29.0714 37.5193 29.3049 38.3122 29.6968 39.0294H22.7045C22.5795 38.6406 22.4751 38.2455 22.3917 37.8457C22.3135 37.4346 22.257 37.0198 22.2226 36.6028C21.1682 37.7111 19.8463 38.5293 18.384 38.9786C16.9078 39.4339 15.3716 39.6648 13.8268 39.6635C12.6847 39.6719 11.5468 39.5239 10.4448 39.2238C9.45784 38.957 8.53478 38.4941 7.73073 37.8626C6.9508 37.2409 6.32808 36.4444 5.9129 35.5375C5.44782 34.4723 5.22544 33.3171 5.26186 32.1555C5.21305 30.9411 5.4719 29.7342 6.01436 28.6466C6.47232 27.7657 7.13662 27.0085 7.95055 26.4399C8.77844 25.8751 9.69615 25.4548 10.6646 25.197C11.6785 24.9267 12.7057 24.7094 13.7422 24.546C14.7822 24.3853 15.7968 24.25 16.8029 24.157C17.6998 24.0763 18.5898 23.9323 19.4663 23.7258C20.1345 23.5804 20.7633 23.292 21.3095 22.8803C21.5391 22.6816 21.7169 22.43 21.8274 22.1471C21.9379 21.8642 21.9778 21.5587 21.9436 21.257C21.9703 20.6469 21.8454 20.0398 21.58 19.4899C21.3525 19.0686 21.0169 18.7155 20.6077 18.4668C20.1831 18.2248 19.7146 18.0696 19.2295 18.0103C18.67 17.9245 18.1046 17.8821 17.5385 17.8834C16.4069 17.8101 15.2822 18.1068 14.3341 18.7289C13.9152 19.09 13.5779 19.5361 13.3446 20.0376C13.1114 20.539 12.9875 21.0844 12.9813 21.6374L6.03127 21.6882Z''',
  r'''M34.953 45.7801H0V52.7217H34.953V45.7801Z''',
];

class AmericanasMark extends StatelessWidget {
  final double width;

  const AmericanasMark({super.key, required this.width});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width * 53 / 35,
      child: CustomPaint(painter: _AmericanasMarkPainter()),
    );
  }
}

class _AmericanasMarkPainter extends CustomPainter {
  static final List<Path> _paths = _markPathData.map(_parseSvgPath).toList();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 35, size.height / 53);
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    for (final path in _paths) {
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Path _parseSvgPath(String data) {
  final path = Path();
  final tokens = RegExp(
    r'[A-Za-z]|-?\d*\.?\d+(?:[eE][-+]?\d+)?',
  ).allMatches(data).map((match) => match.group(0)!).toList();
  var index = 0;
  String? command;
  var currentX = 0.0;
  var currentY = 0.0;
  var startX = 0.0;
  var startY = 0.0;

  double nextNumber() => double.parse(tokens[index++]);
  bool isCommand(String token) => RegExp(r'^[A-Za-z]$').hasMatch(token);

  while (index < tokens.length) {
    if (isCommand(tokens[index])) {
      command = tokens[index++];
    }
    switch (command) {
      case 'M':
        currentX = nextNumber();
        currentY = nextNumber();
        startX = currentX;
        startY = currentY;
        path.moveTo(currentX, currentY);
        command = 'L';
      case 'L':
        currentX = nextNumber();
        currentY = nextNumber();
        path.lineTo(currentX, currentY);
      case 'H':
        currentX = nextNumber();
        path.lineTo(currentX, currentY);
      case 'V':
        currentY = nextNumber();
        path.lineTo(currentX, currentY);
      case 'C':
        final x1 = nextNumber();
        final y1 = nextNumber();
        final x2 = nextNumber();
        final y2 = nextNumber();
        currentX = nextNumber();
        currentY = nextNumber();
        path.cubicTo(x1, y1, x2, y2, currentX, currentY);
      case 'Z':
        path.close();
        currentX = startX;
        currentY = startY;
      default:
        index++;
    }
  }
  return path;
}
