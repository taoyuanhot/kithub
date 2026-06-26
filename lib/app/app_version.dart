class AppVersion {
  static const name = '1.0.2';
  static const build = '3';
  static const label = 'v$name+$build';

  static Map<String, String> toMap() {
    return {'version': name, 'build': build, 'label': label};
  }
}
