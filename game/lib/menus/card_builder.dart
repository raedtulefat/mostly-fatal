import 'dart:math' show Random;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mostly_fatal/menus/card_layers.dart';
import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

const _defaultTypeKey = 'cardBuilder.defaultType';
const _framesGroup = 'Flags and Borders';
String _menuKey(String group) => 'cardBuilder.show${group}Menu';

const _cardTypes = {
  'Monsters': Icon(Icons.pest_control_outlined),
  'Weapons': Icon(Icons.hardware_outlined),
  'Health': Image(
    image: AssetImage(heartFlagAsset),
    width: 20,
    height: 20,
    color: _accent,
    excludeFromSemantics: true,
  ),
};
const _groups = {
  'Backgrounds': Icon(Icons.landscape_outlined),
  _framesGroup: Icon(Icons.flag_outlined),
  'Assets': Icon(Icons.category_outlined),
  'Overlays': Icon(Icons.layers_outlined),
  ..._cardTypes,
};
const _accent = Color(0xffffce80);
const _heading = TextStyle(
  fontSize: 17,
  fontWeight: FontWeight.bold,
  color: menuTextLight,
);

String _name(String path) =>
    cardDetails[path]?.title ??
    path
        .split('/')
        .last
        .split('.')
        .first
        .split(RegExp('[-_ ]+'))
        .where((word) => word.isNotEmpty)
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');

class CardBuilderTab extends StatefulWidget {
  const CardBuilderTab({super.key});

  @override
  State<CardBuilderTab> createState() => _CardBuilderTabState();
}

class _CardBuilderTabState extends State<CardBuilderTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String _defaultType = 'Health';
  final _expanded = <String>{};
  final _framePicker = GlobalKey();
  final _showMenu = {'Assets': false, 'Overlays': false};
  String _background = enemyBackground;
  String? _chosenFrame;
  bool _matchBackground = true;
  String? get _frame =>
      _matchBackground ? defaultFrames[_background] : _chosenFrame;
  String? _entity;
  CardDetails _details = monsterDetails.values.first;
  CardTypeFlag? get _typeFlag =>
      _frame == monsterFrame && _matchBackground && _entity == null
      ? null
      : frameFlags[_frame];

  // Keep Primary's optional lettering independent of the finished panels.
  final _cardOverlays = CardOverlay.values.toSet();
  final _primaryOverlays = {CardOverlay.type, CardOverlay.power};
  Set<CardOverlay> get _overlays =>
      _background == primaryBackground ? _primaryOverlays : _cardOverlays;
  final _openOverlays = <CardOverlay>{};
  final _fonts = {...defaultCardFonts};
  final _sizes = {...defaultCardSizes};

  Future<void> _loadOptions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.get(_defaultTypeKey);
      if (saved is String && _cardTypes.containsKey(saved)) {
        _defaultType = saved;
      }
      _showMenu.updateAll((group, fallback) {
        final visible = prefs.get(_menuKey(group));
        return visible is bool ? visible : fallback;
      });
    } catch (error) {
      debugPrint('Unable to load Card Builder preferences: $error');
    }
    _expanded.add(_defaultType);
  }

  Future<void> _saveOption(
    Future<bool> Function(SharedPreferences) save,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (await save(prefs)) return;
    } catch (error) {
      debugPrint('Unable to save Card Builder preference: $error');
    }
    if (mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text("Couldn't save this Card Builder setting."),
        ),
      );
    }
  }

  void _toggle(CardOverlay part) => setState(() {
    if (!_overlays.remove(part)) _overlays.add(part);
  });

  void _toggleGroup(String group) {
    setState(() {
      if (!_expanded.remove(group)) _expanded.add(group);
    });
    if (group != _framesGroup || !_expanded.contains(group)) return;
    // A phone's safe area can leave just the labels below the gallery edge.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final picker = _framePicker.currentContext;
      if (picker == null) return;
      Scrollable.of(picker).position.ensureVisible(
        picker.findRenderObject()!,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: MediaQuery.disableAnimationsOf(picker)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  bool _available(CardOverlay part) => switch (part) {
    CardOverlay.type => _typeFlag != null,
    CardOverlay.power => _frame != null,
    _ => true,
  };

  void _selectArtwork(String? path) {
    _entity = path;
    // Toggling the illustration off keeps its caption and power for review.
    if (path == null) return;
    _details = cardDetails[path] ?? CardDetails(_name(path), '', '', 0);
    _background = backgroundForAsset(path);
    _matchBackground = true;
  }

  void _choose(String group, String path) => setState(() {
    if (group == 'Backgrounds') {
      _background = path;
      if (path == primaryBackground) _matchBackground = true;
    } else if (group == _framesGroup) {
      _chosenFrame = path == _frame ? null : path;
      _matchBackground = false;
    } else {
      _selectArtwork(path == _entity ? null : path);
    }
  });

  late final _catalog = AssetManifest.loadFromAssetBundle(rootBundle)
      .then((manifest) async {
        await _loadOptions();
        final paths =
            manifest
                .listAssets()
                .where(
                  (key) =>
                      key.startsWith('assets/cards/') &&
                      key.toLowerCase().endsWith('.png'),
                )
                .toList()
              ..sort((a, b) {
                final leftPower = cardDetails[a]?.power;
                final rightPower = cardDetails[b]?.power;
                if (leftPower == null && rightPower != null) return 1;
                if (leftPower != null && rightPower == null) return -1;
                if (leftPower != null && rightPower != null) {
                  final byPower = leftPower.compareTo(rightPower);
                  if (byPower != 0) return byPower;
                }
                return a.compareTo(b);
              });
        final catalog = {
          for (final group in _groups.keys)
            group: switch (group) {
              'Backgrounds' => defaultFrames.keys.toList(),
              _framesGroup => frameFlags.keys.toList(),
              _ =>
                paths
                    .where(
                      (key) => key.startsWith(
                        _cardTypes.containsKey(group)
                            ? 'assets/cards/assets/${group.toLowerCase()}/'
                            : 'assets/cards/${group.toLowerCase()}/',
                      ),
                    )
                    .toList(),
            },
        };
        final choices = catalog[_defaultType]!
            .where(cardDetails.containsKey)
            .toList();
        if (choices.isNotEmpty) {
          _selectArtwork(choices[Random().nextInt(choices.length)]);
        }
        return catalog;
      });

  Widget _options({required bool compact}) => Material(
    color: Colors.transparent,
    textStyle: TextStyle(
      fontSize: compact ? 11 : 12,
      color: Colors.white70,
      letterSpacing: 0,
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: compact ? 8 : 24,
      children: [
        for (final entry in _showMenu.entries)
          Flexible(
            flex: entry.key == 'Assets' ? 10 : 11,
            child: _menuToggle(entry.key, entry.value),
          ),
        Flexible(flex: 14, child: _typeSelector()),
      ],
    ),
  );

  Widget _typeSelector() => Theme(
    data: Theme.of(context).copyWith(
      highlightColor: menuFillMid,
      listTileTheme: const ListTileThemeData(iconColor: _accent),
    ),
    child: PopupMenuButton<String>(
      tooltip: 'Default open type',
      color: menuFillDark,
      initialValue: _defaultType,
      onSelected: (type) {
        setState(() {
          _defaultType = type;
          _expanded
            ..removeAll(_cardTypes.keys)
            ..add(type);
        });
        _saveOption((prefs) => prefs.setString(_defaultTypeKey, type));
      },
      itemBuilder: (context) => [
        for (final type in _cardTypes.keys)
          CheckedPopupMenuItem(
            value: type,
            checked: type == _defaultType,
            child: Text(
              type,
              style: TextStyle(
                color: type == _defaultType ? _accent : menuTextLight,
              ),
            ),
          ),
      ],
      child: SizedBox(
        height: 48,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                'Open $_defaultType first',
                textAlign: TextAlign.center,
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 18, color: Colors.white70),
          ],
        ),
      ),
    ),
  );

  Widget _menuToggle(String group, bool shown) => Semantics(
    checked: shown,
    child: InkWell(
      key: ValueKey('visible-${group.toLowerCase()}'),
      onTap: () {
        setState(() => _showMenu[group] = !shown);
        _saveOption((prefs) => prefs.setBool(_menuKey(group), !shown));
      },
      child: SizedBox(
        height: 48,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              shown ? Icons.check_box_outlined : Icons.check_box_outline_blank,
              size: 16,
              color: shown ? _accent : Colors.white54,
            ),
            const SizedBox(width: 4),
            Flexible(child: Text('$group menu')),
          ],
        ),
      ),
    ),
  );

  Widget _sizeControl(CardOverlay part) {
    final (min, max) = switch (part) {
      CardOverlay.title => (40.0, 160.0),
      CardOverlay.flavour => (24.0, 96.0),
      CardOverlay.power => (50.0, 180.0),
      CardOverlay.type => (40.0, 148.0),
    };
    final value = _sizes[part]!;
    void update(double size) => setState(() {
      _overlays.add(part);
      _sizes[part] = (size * 10).round() / 10;
    });
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Row(
        children: [
          const Text('Size', style: TextStyle(color: menuTextLight)),
          Expanded(
            child: Semantics(
              label: '${part.label} size',
              child: Slider(
                key: ValueKey('size-${part.name}'),
                value: value,
                min: min,
                max: max,
                semanticFormatterCallback: (v) => v.toStringAsFixed(1),
                onChanged: update,
              ),
            ),
          ),
          SizedBox(
            width: 46,
            child: Text(
              value.toStringAsFixed(1),
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: _accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Tooltip(
            message: 'Reset ${part.label.toLowerCase()} size',
            child: PixelBorderButton(
              label: 'Reset ${part.label.toLowerCase()} size',
              icon: Icons.restore,
              padding: const EdgeInsets.all(12),
              onPressed: () => update(defaultCardSizes[part]!),
            ),
          ),
        ],
      ),
    );
  }

  Widget _overlayPanel(CardOverlay part) {
    final expanded = _openOverlays.contains(part);
    final isType = part == CardOverlay.type;
    final flag = _typeFlag;
    final available = _available(part);
    final enabled = available && _overlays.contains(part);
    final font = _fonts[part];
    final face = isType ? flag?.label : font;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: const EdgeInsets.only(right: 12),
          leading: Checkbox(
            key: ValueKey('visible-${part.name}'),
            semanticLabel: 'Show ${part.label}',
            activeColor: _accent,
            checkColor: menuTextDark,
            side: const BorderSide(color: Colors.white54, width: 1.5),
            value: enabled,
            onChanged: available ? (_) => _toggle(part) : null,
          ),
          title: Text(
            part.label,
            style: TextStyle(
              color: enabled ? _accent : menuTextLight,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            available
                ? '$face · ${_sizes[part]!.toStringAsFixed(1)}'
                : _frame == null
                ? 'Choose a set in Flags and Borders'
                : 'Select a monster to show the skull',
            style: const TextStyle(color: Colors.white70),
          ),
          trailing: Icon(
            expanded ? Icons.expand_less : Icons.expand_more,
            color: Colors.white70,
          ),
          onTap: () => setState(() {
            if (!_openOverlays.remove(part)) _openOverlays.add(part);
          }),
        ),
        if (expanded && available) _sizeControl(part),
        if (expanded && available)
          if (isType && flag != null)
            _LayerChoice(
              label: flag.label,
              value: '',
              image: flag.asset,
              selected: enabled,
              onTap: () => _toggle(part),
            )
          else ...[
            for (final entry in fontsFor(part).entries)
              ListTile(
                key: ValueKey('${part.name}-${entry.key}'),
                dense: true,
                selected: font == entry.key,
                subtitle: part == CardOverlay.title
                    ? Text(
                        entry.key,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      )
                    : null,
                title: Text(
                  part == CardOverlay.title ? _details.title : entry.key,
                  style: TextStyle(
                    fontFamily: entry.key,
                    fontWeight: entry.value,
                    fontSize: 18,
                    color: font == entry.key ? _accent : menuTextLight,
                  ),
                ),
                leading: Icon(
                  font == entry.key
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 18,
                  color: font == entry.key ? _accent : Colors.white54,
                ),
                trailing: part == CardOverlay.power
                    ? Text(
                        '${_details.power}',
                        style: TextStyle(
                          color: menuTextLight,
                          fontFamily: entry.key,
                          fontWeight: entry.value,
                          fontSize: 22,
                        ),
                      )
                    : null,
                onTap: () => setState(() {
                  _fonts[part] = entry.key;
                  _overlays.add(part);
                }),
              ),
          ],
        const Divider(height: 1, color: menuFillMid),
      ],
    );
  }

  Widget _choices(String group, List<String> paths) => LayoutBuilder(
    builder: (context, size) {
      // Keep the four backdrops together, or in two pairs on narrow phones.
      final columns = switch (group) {
        'Backgrounds' => size.maxWidth >= 296 ? 4 : 2,
        _framesGroup => 3,
        _ => (size.maxWidth / 124).ceil().clamp(1, paths.length),
      };
      final tileWidth = (size.maxWidth - (columns - 1) * 8) / columns;
      return GridView.count(
        key: group == _framesGroup ? _framePicker : null,
        crossAxisCount: columns,
        mainAxisExtent: switch (group) {
          'Backgrounds' => (1.5 * tileWidth + 18).clamp(120, 196),
          _framesGroup => 122,
          _ => tileWidth / .58,
        },
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 10),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (final path in paths)
            _Thumbnail(
              path: path,
              selected:
                  path == _background || path == _frame || path == _entity,
              onTap: () => _choose(group, path),
            ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder(
      future: _catalog,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Center(
            child: Text('Unable to load the gallery.', style: _heading),
          );
        final catalog = snapshot.data;
        if (catalog == null)
          return const Center(child: CircularProgressIndicator());
        final preview = Column(
          children: [
            const Text('Card Building', style: _heading),
            const SizedBox(height: 8),
            Expanded(
              child: LayeredCard(
                background: _background,
                frame: _frame,
                entity: _entity,
                overlays: _overlays.where(_available).toSet(),
                details: _details,
                fonts: _fonts,
                sizes: _sizes,
              ),
            ),
          ],
        );
        final gallery = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Gallery', style: _heading),
            const SizedBox(height: 8),
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final group in catalog.entries.where(
                        (group) => _showMenu[group.key] ?? true,
                      )) ...[
                        if (group.key == _cardTypes.keys.first)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Text('Card gallery', style: _heading),
                          ),
                        Material(
                          color: menuFillDark,
                          borderRadius: BorderRadius.circular(6),
                          child: InkWell(
                            onTap: () => _toggleGroup(group.key),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Row(
                                children: [
                                  IconTheme(
                                    data: const IconThemeData(
                                      color: _accent,
                                      size: 20,
                                    ),
                                    child: _groups[group.key]!,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      group.key,
                                      style: const TextStyle(
                                        color: menuTextLight,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 32,
                                    child: Text(
                                      '${group.key == 'Overlays' ? CardOverlay.values.length : group.value.length}',
                                      textAlign: TextAlign.end,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    _expanded.contains(group.key)
                                        ? Icons.expand_less
                                        : Icons.expand_more,
                                    color: Colors.white70,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (_expanded.contains(group.key))
                          if (group.key == 'Overlays')
                            for (final part in CardOverlay.values)
                              _overlayPanel(part)
                          else if (group.key == 'Assets')
                            for (final kind in _cardTypes.keys)
                              _LayerChoice(
                                label: kind,
                                value:
                                    group.value
                                        .where(
                                          (path) => path.contains(
                                            '/${kind.toLowerCase()}/',
                                          ),
                                        )
                                        .isEmpty
                                    ? 'No assets yet'
                                    : '',
                                selected: false,
                                onTap: null,
                                children: [
                                  for (final path in group.value.where(
                                    (path) => path.contains(
                                      '/${kind.toLowerCase()}/',
                                    ),
                                  ))
                                    _LayerChoice(
                                      key: ValueKey('asset-choice-$path'),
                                      label: _name(path),
                                      value: '',
                                      image: path,
                                      selected: _entity == path,
                                      onTap: () => _choose(group.key, path),
                                    ),
                                ],
                              )
                          else if (group.value.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                'No ${group.key.toLowerCase()} cards yet.',
                                style: const TextStyle(color: Colors.white70),
                              ),
                            )
                          else
                            _choices(group.key, group.value),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
        return LayoutBuilder(
          builder: (context, size) {
            final wide = size.maxWidth >= 540 || size.maxHeight < 300;
            final builder = Column(
              children: [
                _options(compact: size.maxWidth < 380),
                Expanded(
                  child: Flex(
                    direction: wide ? Axis.horizontal : Axis.vertical,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: wide ? 5 : 1, child: preview),
                      const SizedBox(width: 16, height: 14),
                      Expanded(flex: wide ? 6 : 1, child: gallery),
                    ],
                  ),
                ),
              ],
            );
            // Leave space for both headings and an actual card when the
            // tab strip takes up most of a short landscape screen.
            if (size.maxHeight < 220) {
              return SingleChildScrollView(
                child: SizedBox(height: 320, child: builder),
              );
            }
            return builder;
          },
        );
      },
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.path,
    required this.selected,
    required this.onTap,
  });
  final String path;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final flag = frameFlags[path];
    final art = CardArtImage(path, cacheWidth: 240, excludeFromSemantics: true);
    return Semantics(
      key: ValueKey('choice-$path'),
      selected: selected,
      button: true,
      child: Material(
        color: selected ? const Color(0xff382d20) : menuFillDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: selected ? _accent : menuFillMid, width: 2),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (flag == null)
                        art
                      else
                        Center(
                          child: AspectRatio(
                            aspectRatio: 2 / 3,
                            child: CustomPaint(
                              painter: const _TransparencyGrid(),
                              child: art,
                            ),
                          ),
                        ),
                      if (selected &&
                          (flag != null || defaultFrames.containsKey(path)))
                        const Positioned(
                          bottom: 2,
                          right: 2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: menuFillDark,
                            ),
                            child: Icon(
                              Icons.check_circle,
                              size: 18,
                              color: _accent,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    path.contains('/backgrounds/')
                        ? path.split('/').last.split('.').first
                        : flag?.category ?? _name(path),
                    style: TextStyle(
                      color: selected ? _accent : menuTextLight,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Only the picker shows this backing. The actual frame is transparent.
class _TransparencyGrid extends CustomPainter {
  const _TransparencyGrid();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    final cell = size.width / 8;
    for (var y = 0; y < 12; y++) {
      for (var x = 0; x < 8; x++) {
        paint.color = (x + y).isEven
            ? const Color(0xff726f6a)
            : const Color(0xff615f5d);
        canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_TransparencyGrid oldDelegate) => false;
}

class _LayerChoice extends StatelessWidget {
  const _LayerChoice({
    super.key,
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
    this.image,
    this.children = const [],
  });
  final String label, value;
  final bool selected;
  final VoidCallback? onTap;
  final String? image;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          dense: true,
          onTap: onTap,
          leading: image == null
              ? null
              : SizedBox(
                  width: 42,
                  child: CardArtImage(image!, cacheWidth: 120),
                ),
          title: Text(
            label,
            style: TextStyle(
              color: selected ? _accent : menuTextLight,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: value.isEmpty
              ? null
              : Text(value, style: const TextStyle(color: Colors.white70)),
          trailing: onTap == null
              ? null
              : Icon(
                  selected ? Icons.check_box : Icons.check_box_outline_blank,
                  color: selected ? _accent : Colors.white54,
                ),
        ),
        ...children,
      ],
    );
  }
}
