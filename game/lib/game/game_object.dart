import 'dart:ui';

class GameObject {
  GameObject({
    this.tileX = 0,
    this.tileY = 0,
    this.tileWidth = 1,
    this.tileHeight = 1,
  });

  double tileX;
  double tileY;
  double tileWidth;
  double tileHeight;

  Rect rectFor(Offset origin, double tileSize) {
    return Rect.fromLTWH(
      origin.dx + tileX * tileSize,
      origin.dy + tileY * tileSize,
      tileWidth * tileSize,
      tileHeight * tileSize,
    );
  }
}

class CardSwipeBorder extends GameObject {
  CardSwipeBorder({
    double tileX = 0,
    double tileY = 0,
  }) : super(
          tileX: tileX,
          tileY: tileY,
          tileWidth: 8,
          tileHeight: 10,
        );
}
