import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Bounded LRU cache preventing unbounded heap growth over long clinical sessions.
class BoundedLruCache<K, V> {
  BoundedLruCache({this.maxEntries = 32});

  final int maxEntries;
  final LinkedHashMap<K, V> _store = LinkedHashMap<K, V>();

  V? get(K key) {
    final value = _store.remove(key);
    if (value != null) {
      _store[key] = value;
    }
    return value;
  }

  void put(K key, V value) {
    _store.remove(key);
    _store[key] = value;
    while (_store.length > maxEntries) {
      _store.remove(_store.keys.first);
    }
  }

  void clear() => _store.clear();

  int get length => _store.length;
}

/// Centralized memory & GC hygiene manager.
///
/// - Bounds Flutter's global [ImageCache] to prevent OOM spikes on mid-range Android devices.
/// - Listens to [WidgetsBindingObserver.didHaveMemoryPressure] and background lifecycle
///   transitions to proactively release transient buffers and trigger cleanup hooks so
///   the Dart VM garbage collector can reclaim unreachable allocations smoothly.
class MemoryManager with WidgetsBindingObserver {
  MemoryManager._();

  static final MemoryManager instance = MemoryManager._();

  final Set<VoidCallback> _cleanupHooks = <VoidCallback>{};
  bool _initialized = false;

  /// Bounded cache for generated PDF file paths / transient previews.
  final BoundedLruCache<String, String> exportedReportPaths =
      BoundedLruCache<String, String>(maxEntries: 16);

  void initialize() {
    if (_initialized) return;
    _initialized = true;

    // Cap decoded image cache memory footprint (32 MB / 60 entries)
    final imageCache = PaintingBinding.instance.imageCache;
    imageCache.maximumSize = 60;
    imageCache.maximumSizeBytes = 32 << 20;

    WidgetsBinding.instance.addObserver(this);
  }

  void registerCleanupHook(VoidCallback hook) {
    _cleanupHooks.add(hook);
  }

  void unregisterCleanupHook(VoidCallback hook) {
    _cleanupHooks.remove(hook);
  }

  /// Releases transient caches and invokes registered feature cleanup hooks.
  void trimMemory({bool aggressive = false}) {
    final imageCache = PaintingBinding.instance.imageCache;
    imageCache.clearLiveImages();
    if (aggressive) {
      imageCache.clear();
      exportedReportPaths.clear();
    }
    for (final hook in List<VoidCallback>.from(_cleanupHooks)) {
      hook();
    }
    if (kDebugMode) {
      debugPrint(
        '[MemoryManager] Trimmed caches (aggressive=$aggressive, '
        'imageCacheBytes=${imageCache.currentSizeBytes})',
      );
    }
  }

  @override
  void didHaveMemoryPressure() {
    trimMemory(aggressive: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      trimMemory(aggressive: false);
    }
  }

  void dispose() {
    if (!_initialized) return;
    WidgetsBinding.instance.removeObserver(this);
    _cleanupHooks.clear();
    exportedReportPaths.clear();
    _initialized = false;
  }
}
