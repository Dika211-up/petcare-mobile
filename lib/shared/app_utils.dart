/// Koleksi utilitas bersama yang dipakai di seluruh aplikasi PetCare.
/// Sentralisasi konstanta dan fungsi helper yang sebelumnya tersebar/duplikat.
library;

/// Nama-nama bulan dalam Bahasa Indonesia.
const List<String> kBulanId = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Format tanggal ISO (misal '2026-05-25') menjadi format Indonesia
/// (misal '25 Mei 2026'). Mengembalikan string asli jika parsing gagal.
String formatTanggalId(String dateStr) {
  try {
    final d = DateTime.parse(dateStr);
    return '${d.day} ${kBulanId[d.month - 1]} ${d.year}';
  } catch (_) {
    return dateStr;
  }
}

/// Format DateTime menjadi format Indonesia singkat (misal 'Mei 2026').
String formatBulanTahunId(DateTime date) {
  return '${kBulanId[date.month - 1]} ${date.year}';
}
