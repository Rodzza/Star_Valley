import 'package:flutter/widgets.dart';

/// Ícones desenhados em grade 12x12, um caractere por pixel. Arte própria, sem sprites de terceiros.
/// Mesmas grades de `src/ui/PixelIcon.tsx`.
enum PixelIconName {
  house, sprout, gift, chest, scroll, calendar, heart, cloud, lock, coin, note, cat, chick, tree, person, pot, hammer, star,
}

const _colors = <String, Color>{
  'k': Color(0xFF3A1D0C), 'w': Color(0xFF8B4A1E), 'W': Color(0xFFC9893F), 'r': Color(0xFFE0574A), 'R': Color(0xFFB53A35),
  'g': Color(0xFF6FCF4F), 'G': Color(0xFF2F7A2A), 'y': Color(0xFFF6B92B), 'Y': Color(0xFFB9801A), 'c': Color(0xFFFFF1D6),
  'b': Color(0xFF5AA9E6), 's': Color(0xFFAAB0B8), 'o': Color(0xFFF29A3A), 'p': Color(0xFFF4C08F),
};

const iconGrids = <PixelIconName, List<String>>{
  PixelIconName.house: [
    '............', '.....kk.....', '....kRRk....', '...kRRRRk...', '..kRRRRRRk..', '.kRRRRRRRRk.',
    'kkkkkkkkkkkk', '.kcccccccck.', '.kcyycwwcck.', '.kcyycwwcck.', '.kccccwwcck.', '.kkkkkkkkkk.',
  ],
  PixelIconName.sprout: [
    '............', '..gg....gg..', '.gGGg..gGGg.', '.gGGggggGGg.', '..gggGGggg..', '....gGGg....',
    '.....GG.....', '.....GG.....', '.....GG.....', '..wwwwwwww..', '.wwwwwwwwww.', '..kkkkkkkk..',
  ],
  PixelIconName.gift: [
    '............', '...rr..rr...', '..r..rr..r..', '...rrrrrr...', 'kkkkkkkkkkkk', 'kRRRRyyRRRRk',
    'kRRRRyyRRRRk', 'kkkkkyykkkkk', 'kRRRRyyRRRRk', 'kRRRRyyRRRRk', 'kRRRRyyRRRRk', 'kkkkkkkkkkkk',
  ],
  PixelIconName.chest: [
    '............', '..kkkkkkkk..', '.kwWWWWWWwk.', 'kwWWWWWWWWwk', 'kkkkkkkkkkkk', 'kWwwwyywwwWk',
    'kwwwwyywwwwk', 'kyyyyyyyyyyk', 'kwwwwyywwwwk', 'kwwwwwwwwwwk', 'kwwwwwwwwwwk', 'kkkkkkkkkkkk',
  ],
  PixelIconName.scroll: [
    '............', '.kkkkkkkkkk.', 'kccccrrcccck', 'kccccrrcccck', 'kccccrrcccck', 'kccccrrcccck',
    'kcccccccccck', 'kccccrrcccck', 'kccccrrcccck', 'kcccccccccck', '.kkkkkkkkkk.', '............',
  ],
  PixelIconName.calendar: [
    '............', '.kkkkkkkkkk.', 'kRRRRRRRRRRk', 'kRRRRRRRRRRk', 'kkkkkkkkkkkk', 'kcccccccccck',
    'kcwwcwwcwwck', 'kcwwcwwcwwck', 'kcccccccccck', 'kcwwcwwcyyck', 'kcwwcwwcyyck', 'kkkkkkkkkkkk',
  ],
  PixelIconName.heart: [
    '............', '..kkk..kkk..', '.kRRRkkRRRk.', 'kRRrRRRRRRRk', 'kRRrRRRRRRRk', 'kRRRRRRRRRRk',
    '.kRRRRRRRRk.', '..kRRRRRRk..', '...kRRRRk...', '....kRRk....', '.....kk.....', '............',
  ],
  PixelIconName.cloud: [
    '............', '............', '....kkkk....', '...kccccck..', '.kkkcccccckk', 'kcccccccccck',
    'kcccccccccck', '.kkkkkkkkkk.', '............', '............', '............', '............',
  ],
  PixelIconName.lock: [
    '............', '....kkkk....', '...ks..sk...', '...ks..sk...', '..kkkkkkkk..', '.kyyyyyyyyk.',
    '.kyyyyyyyyk.', '.kyyykkyyyk.', '.kyyyykyyyk.', '.kyyyyyyyyk.', '..kkkkkkkk..', '............',
  ],
  PixelIconName.coin: [
    '............', '....kkkk....', '..kkyyyykk..', '.kyWWyyyyYk.', '.kyWyyyyyYk.', 'kyyyyyyyyyYk',
    'kyyyyyyyyyYk', 'kyyyyyyyyyYk', 'kyyyyyyyyyYk', '.kyyyyyyyYk.', '..kkYYYYkk..', '............',
  ],
  PixelIconName.note: [
    '............', '.kkkkkkkkkk.', 'kcccccccccck', 'kcwwwwwwwwck', 'kcccccccccck', 'kcwwwwwwccck',
    'kcccccccccck', 'kcwwwwwwwwck', 'kcccccccccck', 'kcwwwwccccck', '.kkkkkkkkkk.', '............',
  ],
  PixelIconName.cat: [
    '............', '.kk......kk.', '.kok....kok.', '.kookkkkook.', '.kooooooook.', '.kokooookok.', '.kooooooook.', '.kooorrooook', '.kooooooook.', '..koooooook.', '...kkkkkk...', '............',
  ],
  PixelIconName.chick: [
    '............', '....kkkk....', '..kkyyyykk..', '.kyyyyyyyyk.', '.kyykyyykyyk', '.kyyyyyyyyyk', 'kyyyyoooyyyk', 'kyyyyyyyyyyk', '.kyyyyyyyyk.', '..kkyyyykk..', '....kkkk....', '............',
  ],
  PixelIconName.tree: [
    '............', '....kkkk....', '..kkggggkk..', '.kggggGgggk.', '.kgggggggGk.', 'kgGgggggggGk', 'kggggGgggggk', '.kgggggggGk.', '..kkggggkk..', '....kwwk....', '....kwwk....', '...kkwwkk...',
  ],
  PixelIconName.person: [
    '............', '...kkkkkk...', '..kyyyyyyk..', '.kkkkkkkkkk.', '..kppppppk..', '..kpkppkpk..', '..kppppppk..', '..kpprrppk..', '...kppppk...', '..kbbbbbbk..', '.kbbbbbbbbk.', '.kkkkkkkkkk.',
  ],
  PixelIconName.pot: [
    '............', '....s..s....', '...s..s.....', '..kkkkkkkk..', 'kkkRRRRRRkkk', 'kssssssssssk', 'kssssssssssk', 'kssssssssssk', '.kssssssssk.', '..kkkkkkkk..', '............', '............',
  ],
  PixelIconName.hammer: [
    '............', '..kkkkkkkk..', '.kssssssssk.', '.kssssssssk.', '..kkkwwkkk..', '....kwwk....', '....kwwk....', '....kwwk....', '....kwwk....', '....kwwk....', '....kwwk....', '....kkkk....',
  ],
  PixelIconName.star: [
    '............', '.....kk.....', '....kyyk....', '...kyyyyk...', 'kkkkyyyykkkk', 'kyyyyyyyyyyk', '.kyyyyyyyyk.', '..kyyyyyyk..', '..kyyyyyyk..', '.kyyykkyyyk.', '.kyyk..kyyk.', '..kk....kk..',
  ],
};

class PixelIcon extends StatelessWidget {
  const PixelIcon(this.name, {super.key, this.size = 32});

  final PixelIconName name;
  final double size;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _PixelPainter(name)));
}

class _PixelPainter extends CustomPainter {
  const _PixelPainter(this.name);

  final PixelIconName name;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 12;
    final paint = Paint()..isAntiAlias = false;
    final grid = iconGrids[name]!;
    for (var y = 0; y < grid.length; y++) {
      final row = grid[y];
      var x = 0;
      while (x < row.length) {
        final ch = row[x];
        var end = x;
        while (end + 1 < row.length && row[end + 1] == ch) {
          end++;
        }
        if (ch != '.') {
          paint.color = _colors[ch]!;
          canvas.drawRect(Rect.fromLTRB(x * cell, y * cell, (end + 1) * cell, (y + 1) * cell), paint);
        }
        x = end + 1;
      }
    }
  }

  @override
  bool shouldRepaint(_PixelPainter old) => old.name != name;
}
