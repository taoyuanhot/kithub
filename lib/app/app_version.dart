class AppVersion {
  static const name = '1.0.4';
  static const build = '5';
  static const label = 'v$name+$build';

  static Map<String, String> toMap() {
    return {'version': name, 'build': build, 'label': label};
  }
}
