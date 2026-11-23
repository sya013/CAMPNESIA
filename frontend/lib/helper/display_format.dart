String rupiah(num amount) =>
    'Rp${amount.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

String apiMonth(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';
String apiDate(DateTime date) =>
    '${apiMonth(date)}-${date.day.toString().padLeft(2, '0')}';

String shortDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des'
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String dateRange(DateTime start, DateTime end) {
  if (start.year == end.year && start.month == end.month) {
    return start.day == end.day
        ? shortDate(start)
        : '${start.day}–${shortDate(end)}';
  }
  return '${shortDate(start)}–${shortDate(end)}';
}

String wibTime(DateTime value) {
  final date = value.toUtc().add(const Duration(hours: 7));
  return '${date.hour.toString().padLeft(2, '0')}.${date.minute.toString().padLeft(2, '0')} WIB';
}

String wibDateTime(DateTime value) {
  final date = value.toUtc().add(const Duration(hours: 7));
  return '${shortDate(date)}, ${wibTime(value)}';
}

String paymentCountdown(DateTime deadline, DateTime now) {
  final seconds = deadline.difference(now).inSeconds;
  if (seconds <= 0) return 'Tenggat telah lewat. Perbarui status pesanan.';
  final hours = seconds ~/ 3600;
  return hours > 0 ? 'Sisa $hours jam' : 'Sisa kurang dari 1 jam';
}
