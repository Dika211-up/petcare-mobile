import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';
import 'package:petcare_mobile_app/shared/custom_button.dart';
import 'package:petcare_mobile_app/shared/providers/provider_hewan.dart';

class ManagePetsScreen extends StatefulWidget {
  final bool autoOpenAddForm;

  const ManagePetsScreen({super.key, this.autoOpenAddForm = false});

  @override
  State<ManagePetsScreen> createState() => _ManagePetsScreenState();
}

class _ManagePetsScreenState extends State<ManagePetsScreen> {
  int? _expandedIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProviderHewan>().ambilDaftarHewan();
    });
    if (widget.autoOpenAddForm) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showAddPetBottomSheet();
      });
    }
  }

  void _showAddPetBottomSheet() {
    final formKey = GlobalKey<FormState>();
    String name = '';
    String type = '🐱';
    String breed = '';
    String age = '';
    String gender = 'Jantan';
    String weight = '';
    String allergies = 'Tidak ada';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sbCtx, setFormState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4.5,
                          decoration: BoxDecoration(
                            color: AppColors.divider,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Daftarkan Hewan Baru',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Name Input
                      const Text(
                        'Nama Peliharaan',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        decoration: InputDecoration(
                          hintText: 'Masukkan nama hewan',
                          prefixIcon: const Icon(
                            Icons.pets_rounded,
                            color: AppColors.primaryPurple,
                            size: 20,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Nama harus diisi'
                            : null,
                        onSaved: (v) => name = v!.trim(),
                      ),
                      const SizedBox(height: 16),

                      // Pet Type Switcher
                      const Text(
                        'Tipe Hewan',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildTypeSelection(
                            setFormState,
                            '🐱',
                            'Kucing',
                            type,
                            (t) => type = t,
                          ),
                          const SizedBox(width: 8),
                          _buildTypeSelection(
                            setFormState,
                            '🐶',
                            'Anjing',
                            type,
                            (t) => type = t,
                          ),
                          const SizedBox(width: 8),
                          _buildTypeSelection(
                            setFormState,
                            '🐰',
                            'Kelinci',
                            type,
                            (t) => type = t,
                          ),
                          const SizedBox(width: 8),
                          _buildTypeSelection(
                            setFormState,
                            '🐦',
                            'Burung',
                            type,
                            (t) => type = t,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Breed Input & Age Input
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Ras / Breed',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  decoration: InputDecoration(
                                    hintText: 'Persia, dll',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                  ),
                                  validator: (v) =>
                                      v == null || v.trim().isEmpty
                                      ? 'Harus diisi'
                                      : null,
                                  onSaved: (v) => breed = v!.trim(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Umur Hewan',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  decoration: InputDecoration(
                                    hintText: '2 tahun / 6 bln',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                  ),
                                  validator: (v) =>
                                      v == null || v.trim().isEmpty
                                      ? 'Harus diisi'
                                      : null,
                                  onSaved: (v) => age = v!.trim(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Gender & Weight Input
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Jenis Kelamin',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildGenderSelector(
                                        setFormState,
                                        'Jantan',
                                        gender,
                                        (g) => gender = g,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: _buildGenderSelector(
                                        setFormState,
                                        'Betina',
                                        gender,
                                        (g) => gender = g,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Berat Badan',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  decoration: InputDecoration(
                                    hintText: '4.5 kg',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                  ),
                                  onSaved: (v) => weight =
                                      (v != null && v.trim().isNotEmpty)
                                      ? '${v.trim()} kg'
                                      : 'Unknown',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Allergies
                      const Text(
                        'Catatan Alergi / Medis',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        decoration: InputDecoration(
                          hintText: 'Seafood, obat tertentu, dll (opsional)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        onSaved: (v) =>
                            allergies = (v != null && v.trim().isNotEmpty)
                            ? v.trim()
                            : 'Tidak ada',
                      ),
                      const SizedBox(height: 24),

                      Row(
                        children: [
                          Expanded(
                            child: CustomButton(
                              child: const Text('Simpan Peliharaan'),
                              onPressed: () async {
                                if (formKey.currentState!.validate()) {
                                  formKey.currentState!.save();

                                  Navigator.pop(ctx); // Close sheet

                                  final success = await context
                                      .read<ProviderHewan>()
                                      .tambahHewan(
                                        nama: name,
                                        emoji: type,
                                        ras: breed,
                                        umur: age,
                                        jenisKelamin: gender,
                                        berat: weight,
                                        alergi: allergies,
                                      );

                                  if (!mounted) return;

                                  if (success) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '🎉 $name berhasil didaftarkan!',
                                        ),
                                        backgroundColor: AppColors.success,
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text(
                                          'Gagal menyimpan peliharaan.',
                                        ),
                                        backgroundColor: AppColors.coralRed,
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTypeSelection(
    StateSetter setFormState,
    String emoji,
    String label,
    String currentType,
    Function(String) onSelect,
  ) {
    final active = emoji == currentType;
    IconData icon = Icons.pets_rounded;
    if (emoji == '🐦') icon = Icons.flutter_dash_rounded;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setFormState(() {
            onSelect(emoji);
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primaryUltraLight
                : AppColors.backgroundLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? AppColors.primaryPurple : Colors.transparent,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 22,
                color: active
                    ? AppColors.primaryPurple
                    : AppColors.textSecondary,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: active
                      ? AppColors.primaryPurple
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGenderSelector(
    StateSetter setFormState,
    String label,
    String currentGender,
    Function(String) onSelect,
  ) {
    final active = label == currentGender;
    return GestureDetector(
      onTap: () {
        setFormState(() {
          onSelect(label);
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryPurple : AppColors.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? AppColors.primaryPurple : AppColors.divider,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : AppColors.textSecondary,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmation(HewanPeliharaan pet) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: AppColors.coralRed,
              size: 22,
            ),
            SizedBox(width: 8),
            Text(
              'Hapus Peliharaan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus data peliharaan ${pet.nama}? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx); // Close dialog

              final success = await context.read<ProviderHewan>().hapusHewan(
                pet.id,
              );

              if (!mounted) return;

              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Data ${pet.nama} berhasil dihapus.'),
                    backgroundColor: AppColors.coralRed,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
                setState(() {
                  _expandedIndex = null;
                });
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      context.read<ProviderHewan>().deleteError ??
                          'Gagal menghapus peliharaan.',
                    ),
                    backgroundColor: AppColors.coralRed,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }
            },
            child: const Text(
              'Hapus',
              style: TextStyle(
                color: AppColors.coralRed,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petProvider = context.watch<ProviderHewan>();
    final pets = petProvider.daftarHewan;
    final isLoading = petProvider.isLoading;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Hewan Peliharaan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.primaryPurple,
                ),
              ),
            )
          : pets.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
              itemCount: pets.length,
              itemBuilder: (ctx, index) {
                final pet = pets[index];
                final isExpanded = _expandedIndex == index;
                return AnimatedFadeIn(
                  delay: Duration(milliseconds: index * 100),
                  child: _buildPetCard(pet, index, isExpanded),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddPetBottomSheet,
        backgroundColor: AppColors.primaryPurple,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Tambah Hewan',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.pets_rounded, size: 56, color: AppColors.textMuted),
          SizedBox(height: 12),
          Text(
            'Belum ada peliharaan terdaftar',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              fontSize: 15,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Ketuk tombol di bawah untuk menambahkan',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildPetCard(HewanPeliharaan pet, int index, bool isExpanded) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.cardShadow,
        border: Border.all(
          color: isExpanded
              ? AppColors.primaryPurple.withValues(alpha: 0.3)
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: isExpanded,
          onExpansionChanged: (expanded) {
            setState(() {
              _expandedIndex = expanded ? index : null;
            });
          },
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: index.isEven
                  ? AppColors.primaryGradient
                  : AppColors.cardGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Icon(
                pet.emoji == '🐦'
                    ? Icons.flutter_dash_rounded
                    : Icons.pets_rounded,
                size: 24,
                color: Colors.white,
              ),
            ),
          ),
          title: Text(
            pet.nama,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Text(
            '${pet.ras} • ${pet.umur}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          trailing: Icon(
            isExpanded
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded,
            color: isExpanded ? AppColors.primaryPurple : AppColors.textMuted,
            size: 24,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(color: AppColors.divider, height: 20),

                  // Health metrics block
                  const Text(
                    'Informasi Kesehatan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _buildMetricTile(
                        'Gender',
                        pet.jenisKelamin,
                        Icons.wc_rounded,
                      ),
                      const SizedBox(width: 8),
                      _buildMetricTile('Berat', pet.berat, Icons.scale_rounded),
                      const SizedBox(width: 8),
                      _buildMetricTile(
                        'Alergi',
                        pet.alergi,
                        Icons.warning_amber_rounded,
                        iconColor: AppColors.coralRed,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Actions row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      GestureDetector(
                        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text(
                              'Fitur ubah profil hewan disimulasikan.',
                            ),
                            backgroundColor: AppColors.primaryPurple,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryUltraLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.edit_rounded,
                                color: AppColors.primaryPurple,
                                size: 14,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Edit Data',
                                style: TextStyle(
                                  color: AppColors.primaryPurple,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _showDeleteConfirmation(pet),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.coralRed.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.coralRed,
                                size: 14,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Hapus',
                                style: TextStyle(
                                  color: AppColors.coralRed,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile(
    String label,
    String value,
    IconData icon, {
    Color? iconColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.backgroundLight.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: iconColor ?? AppColors.primaryPurple,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
