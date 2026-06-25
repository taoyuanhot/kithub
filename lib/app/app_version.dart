class AppVersion {
  static const name = '1.0.1';
  static const build = '2';
  static const label = 'v$name+$build';

  static Map<String, String> toMap() {
    return {'version': name, 'build': build, 'label': label};
  }
}
