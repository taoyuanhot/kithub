class AppVersion {
  static const name = '1.0.5';
  static const build = '6';
  static const label = 'v$name+$build';

  static Map<String, String> toMap() {
    return {'version': name, 'build': build, 'label': label};
  }
}
