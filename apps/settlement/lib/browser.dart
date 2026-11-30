import 'dart:js_interop';

@JS('settlementPlatform.load')
external JSString _load();
@JS('settlementPlatform.save')
external void _save(JSString text);
@JS('settlementPlatform.saveAsync')
external JSPromise<JSBoolean> _saveAsync(JSString text);
Future<bool> saveLocalAsync(String text) async =>
    (await _saveAsync(text.toJS).toDart).toDart;
@JS('settlementPlatform.backupLegacy')
external void _backupLegacy(JSString text);
@JS('settlementPlatform.backupLiving')
external void _backupLiving(JSString text);
void backupLiving(String text) => _backupLiving(text.toJS);

@JS('settlementPlatform.backupIncidents')
external void _backupIncidents(JSString text);
void backupIncidents(String text) => _backupIncidents(text.toJS);

@JS('settlementPlatform.backupStories')
external void _backupStories(JSString text);
void backupStories(String text) => _backupStories(text.toJS);

@JS('settlementPlatform.backupRegion')
external void _backupRegion(JSString text);
void backupRegion(String text) => _backupRegion(text.toJS);

@JS('settlementPlatform.backupDiscoveries')
external void _backupDiscoveries(JSString text);
void backupDiscoveries(String text) => _backupDiscoveries(text.toJS);

@JS('settlementPlatform.exportFile')
external void _export(JSString text);
@JS('settlementPlatform.importFile')
external JSPromise<JSString> _import();
@JS('settlementPlatform.sound')
external void _sound(JSString kind);
@JS('settlementPlatform.mute')
external void _mute(JSBoolean value);
@JS('settlementPlatform.hideLoading')
external void hideLoading();
@JS('settlementPlatform.showLoading')
external void showLoading();
@JS('settlementPlatform.loadingProgress')
external void loadingProgress(double value);
@JS('settlementPlatform.watchActivity')
external void _watchActivity(JSFunction callback);
@JS('settlementPlatform.unwatchActivity')
external void unwatchActivity();
void watchActivity(void Function(bool) callback) =>
    _watchActivity(((JSBoolean active) => callback(active.toDart)).toJS);

String loadLocal() => _load().toDart;
void backupLegacy(String text) => _backupLegacy(text.toJS);
void saveLocal(String text) => _save(text.toJS);
void exportFile(String text) => _export(text.toJS);
Future<String> importFile() async => (await _import().toDart).toDart;
void sound(String kind) => _sound(kind.toJS);
void mute(bool value) => _mute(value.toJS);

@JS('settlementPlatform.reportMetrics')
external void _reportMetrics(JSString text);
void reportMetrics(String text) => _reportMetrics(text.toJS);

@JS('settlementPlatform.registerDebug')
external void _registerDebug(JSFunction read, JSFunction command);
@JS('settlementPlatform.unregisterDebug')
external void unregisterDebug();
void registerDebug(String Function() read, String Function(String) command) =>
    _registerDebug(
      (() => read().toJS).toJS,
      ((JSString text) => command(text.toDart).toJS).toJS,
    );
