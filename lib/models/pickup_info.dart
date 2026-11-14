class PickupInfo {
  const PickupInfo({this.address, this.hours, this.notes, this.contact});
  final String? address, hours, notes, contact;
  factory PickupInfo.fromJson(Map<String, dynamic> json) {
    String? text(String key) {
      final value = json[key];
      if (value == null) return null;
      if (value is! String) {
        throw const FormatException('Info pengambilan tidak valid.');
      }
      return value.trim().isEmpty ? null : value.trim();
    }

    return PickupInfo(
        address: text('pickup_address'),
        hours: text('operating_hours'),
        notes: text('pickup_notes'),
        contact: text('admin_contact'));
  }
  bool get isEmpty =>
      address == null && hours == null && notes == null && contact == null;
}
