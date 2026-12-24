import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/theme_config.dart';

/// Manages table and tile themes, custom gallery photo picking (Android Photo
/// Picker & iOS PHPickerViewController), and local persistence.
class ThemeController extends ChangeNotifier {
  ThemeController._();

  static final ThemeController instance = ThemeController._();

  static const MethodChannel _channel =
      MethodChannel('com.dominopr/customization');

  AppThemeSelection _selection = const AppThemeSelection();
  bool _isPickingPhoto = false;
  String? _lastError;

  AppThemeSelection get selection => _selection;
  bool get isPickingPhoto => _isPickingPhoto;
  String? get lastError => _lastError;

  Future<void> loadSaved() async {
    try {
      final raw = await _channel.invokeMethod<String>('loadPrefs');
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      var loaded = AppThemeSelection.fromJson(decoded);

      // Verify custom photo files still exist on disk.
      if (loaded.hasCustomTablePhoto &&
          !File(loaded.customTablePhotoPath!).existsSync()) {
        loaded = loaded.copyWith(
          clearTablePhoto: true,
          tableThemeId: loaded.tableThemeId == TableThemeId.fotoPropia
              ? TableThemeId.marquesinaClasica
              : loaded.tableThemeId,
        );
      }
      if (loaded.hasCustomTileBackPhoto &&
          !File(loaded.customTileBackPhotoPath!).existsSync()) {
        loaded = loaded.copyWith(clearTileBackPhoto: true);
      }

      _selection = loaded;
      notifyListeners();
    } catch (_) {
      // Safe fallback in headless tests or fresh installs.
    }
  }

  Future<void> _persist() async {
    try {
      await _channel.invokeMethod<void>('savePrefs', {
        'json': jsonEncode(_selection.toJson()),
      });
    } catch (_) {
      // Ignore in test environments.
    }
  }

  void setTableTheme(TableThemeId id) {
    _selection = _selection.copyWith(tableThemeId: id);
    _lastError = null;
    notifyListeners();
    _persist();
  }

  void setTileTheme(TileThemeId id) {
    _selection = _selection.copyWith(tileThemeId: id);
    _lastError = null;
    notifyListeners();
    _persist();
  }

  void setTablePhotoDim(double dim) {
    _selection = _selection.copyWith(tablePhotoDim: dim.clamp(0.0, 0.75));
    notifyListeners();
    _persist();
  }

  /// Opens the native Android / iPhone gallery picker for the table surface photo.
  Future<bool> pickCustomTablePhoto() async {
    return _pickPhoto(target: 'table_bg');
  }

  /// Opens the native Android / iPhone gallery picker for the domino tile back photo.
  Future<bool> pickCustomTileBackPhoto() async {
    return _pickPhoto(target: 'tile_back');
  }

  void clearCustomTablePhoto() {
    _selection = _selection.copyWith(
      clearTablePhoto: true,
      tableThemeId: _selection.tableThemeId == TableThemeId.fotoPropia
          ? TableThemeId.marquesinaClasica
          : _selection.tableThemeId,
    );
    notifyListeners();
    _persist();
  }

  void clearCustomTileBackPhoto() {
    _selection = _selection.copyWith(clearTileBackPhoto: true);
    notifyListeners();
    _persist();
  }

  Future<bool> _pickPhoto({required String target}) async {
    if (_isPickingPhoto) return false;
    _isPickingPhoto = true;
    _lastError = null;
    notifyListeners();

    try {
      final savedPath = await _channel.invokeMethod<String>('pickPhoto', {
        'target': target,
      });
      if (savedPath != null && savedPath.isNotEmpty) {
        // Evict previous cached FileImage so replacing a photo updates immediately.
        if (target == 'table_bg') {
          _selection = _selection.copyWith(
            tableThemeId: TableThemeId.fotoPropia,
            customTablePhotoPath: savedPath,
          );
        } else {
          _selection = _selection.copyWith(
            customTileBackPhotoPath: savedPath,
          );
        }
        await _persist();
        _isPickingPhoto = false;
        notifyListeners();
        return true;
      }
      _isPickingPhoto = false;
      notifyListeners();
      return false;
    } catch (e) {
      _lastError = 'No se pudo abrir la galería: $e';
      _isPickingPhoto = false;
      notifyListeners();
      return false;
    }
  }
}
