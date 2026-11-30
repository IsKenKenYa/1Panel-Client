enum AppTextScale {
  system(1.0, 'system'),
  large(1.15, 'large'),
  extraLarge(1.3, 'extraLarge');

  const AppTextScale(this.factor, this.storageValue);

  final double factor;
  final String storageValue;

  static AppTextScale fromStorage(String? value) {
    return AppTextScale.values.firstWhere(
      (scale) => scale.storageValue == value,
      orElse: () => AppTextScale.system,
    );
  }
}
