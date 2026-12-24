import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';

/// Where on the map the learner is looking: the middle of the view, and how close.
class MapCamera extends ChangeNotifier {
  Offset center = Offset.zero;
  double zoom = 1;
  Size view = Size.zero;

  Offset toScreen(Offset p) => (p - center) * zoom + view.center(Offset.zero);
  Offset toMap(Offset p) => (p - view.center(Offset.zero)) / zoom + center;

  void _set(Offset c, double z) {
    if (c == center && z == zoom) return;
    center = c;
    zoom = z;
    notifyListeners();
  }
}

typedef MapSpot = (Offset center, double zoom);

/// A surface to drag, pinch and zoom, with buttons that do the same.
class MapView extends StatefulWidget {
  const MapView({
    super.key,
    required this.bounds,
    required this.start,
    required this.builder,
    this.maxZoom = 1.6,
    this.minZoom,
    this.onTap,
    this.bottomLeft,
    this.camera,
    this.buttons = true,
  });

  /// The part of the plane that has something on it.
  final Rect bounds;

  /// Where to look first. Asked again when the view changes its size.
  final MapSpot Function(Size view) start;
  final double maxZoom;

  /// The default shows everything at once.
  final double? minZoom;
  final Widget Function(BuildContext context, MapCamera camera) builder;

  /// A tap that no widget on the map took, in map coordinates.
  final void Function(Offset at, double zoom)? onTap;
  final Widget? bottomLeft;
  final MapCamera? camera;

  /// False for a map that is only looked at.
  final bool buttons;

  @override
  State<MapView> createState() => MapViewState();
}

class MapViewState extends State<MapView> with SingleTickerProviderStateMixin {
  late final MapCamera camera = widget.camera ?? MapCamera();
  late final AnimationController _move = AnimationController(vsync: this)
    ..addListener(_step);
  MapSpot _from = (Offset.zero, 1), _to = (Offset.zero, 1);
  double _zoomAtStart = 1;
  late Offset _grabbed;

  double get _fit => math.min(
    camera.view.width / widget.bounds.width,
    camera.view.height / widget.bounds.height,
  );
  double get _least => math.min(widget.minZoom ?? _fit, widget.maxZoom);

  @override
  void dispose() {
    _move.dispose();
    if (widget.camera == null) camera.dispose();
    super.dispose();
  }

  /// Keeps the map in view. A side that is smaller than the view is centred.
  MapSpot _hold(MapSpot spot) {
    final z = spot.$2.clamp(_least, widget.maxZoom);
    double axis(double v, double lo, double hi, double half) =>
        hi - lo <= half * 2 ? (lo + hi) / 2 : v.clamp(lo + half, hi - half);
    final b = widget.bounds;
    final half = camera.view / 2 / z;
    return (
      Offset(
        axis(spot.$1.dx, b.left, b.right, half.width),
        axis(spot.$1.dy, b.top, b.bottom, half.height),
      ),
      z,
    );
  }

  void _step() {
    final t = Curves.easeOutCubic.transform(_move.value);
    camera._set(
      Offset.lerp(_from.$1, _to.$1, t)!,
      _from.$2 * math.pow(_to.$2 / _from.$2, t),
    );
  }

  void goTo(Offset center, double zoom, {bool animate = true}) {
    final to = _hold((center, zoom));
    if (!animate || MediaQuery.disableAnimationsOf(context)) {
      _move.stop();
      camera._set(to.$1, to.$2);
      return;
    }
    _from = (camera.center, camera.zoom);
    _to = to;
    _move.duration = const Duration(milliseconds: 420);
    _move.forward(from: 0);
  }

  void _zoomBy(double factor) => goTo(camera.center, camera.zoom * factor);

  void _onStart(ScaleStartDetails d) {
    _move.stop();
    _zoomAtStart = camera.zoom;
    _grabbed = camera.toMap(d.localFocalPoint);
  }

  void _onUpdate(ScaleUpdateDetails d) {
    final z = (_zoomAtStart * d.scale).clamp(_least, widget.maxZoom);
    final spot = _hold((
      _grabbed - (d.localFocalPoint - camera.view.center(Offset.zero)) / z,
      z,
    ));
    camera._set(spot.$1, spot.$2);
  }

  /// Lets the map run on a little after a flick, as any list does.
  void _onEnd(ScaleEndDetails d) {
    final speed = d.velocity.pixelsPerSecond;
    if (speed.distance < 80 || d.pointerCount > 0) return;
    goTo(camera.center - speed * 0.22 / camera.zoom, camera.zoom);
  }

  void _onWheel(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (_) {
      final z = (camera.zoom * math.exp(-e.scrollDelta.dy * 0.0025)).clamp(
        _least,
        widget.maxZoom,
      );
      final under = camera.toMap(e.localPosition);
      final spot = _hold((
        under - (e.localPosition - camera.view.center(Offset.zero)) / z,
        z,
      ));
      _move.stop();
      camera._set(spot.$1, spot.$2);
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      if (size != camera.view) {
        camera.view = size;
        final spot = _hold(widget.start(size));
        camera
          ..center = spot.$1
          ..zoom = spot.$2;
      } else {
        final spot = _hold((camera.center, camera.zoom));
        camera
          ..center = spot.$1
          ..zoom = spot.$2;
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            onPointerSignal: _onWheel,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: widget.onTap == null
                  ? null
                  : (d) => widget.onTap!(
                      camera.toMap(d.localPosition),
                      camera.zoom,
                    ),
              onScaleStart: _onStart,
              onScaleUpdate: _onUpdate,
              onScaleEnd: _onEnd,
              child: ClipRect(child: widget.builder(context, camera)),
            ),
          ),
          if (widget.buttons)
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      heightFactor: 1,
                      child: widget.bottomLeft,
                    ),
                  ),
                  const SizedBox(width: 12),
                  _Zoom(
                    camera: camera,
                    least: () => _least,
                    most: widget.maxZoom,
                    onZoom: _zoomBy,
                    onAll: () => goTo(widget.bounds.center, _least),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _Zoom extends StatelessWidget {
  const _Zoom({
    required this.camera,
    required this.least,
    required this.most,
    required this.onZoom,
    required this.onAll,
  });

  final MapCamera camera;
  final double Function() least;
  final double most;
  final void Function(double factor) onZoom;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: AppLook.of(context).round(12),
        side: BorderSide(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListenableBuilder(
        listenable: camera,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Zoom in',
              onPressed: camera.zoom < most * 0.999 ? () => onZoom(1.6) : null,
              icon: const Icon(Icons.add),
            ),
            IconButton(
              tooltip: 'Zoom out',
              onPressed: camera.zoom > least() * 1.001
                  ? () => onZoom(1 / 1.6)
                  : null,
              icon: const Icon(Icons.remove),
            ),
            IconButton(
              tooltip: 'Show all of it',
              onPressed: onAll,
              icon: const Icon(Icons.fit_screen_outlined),
            ),
          ],
        ),
      ),
    );
  }
}
