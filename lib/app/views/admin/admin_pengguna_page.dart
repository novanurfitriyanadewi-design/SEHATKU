
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminPenggunaPage extends StatefulWidget {
  const AdminPenggunaPage({super.key});

  @override
  State<AdminPenggunaPage> createState() => _AdminPenggunaPageState();
}

class _AdminPenggunaPageState extends State<AdminPenggunaPage> {
  final TextEditingController searchController = TextEditingController();

  String selectedFilter = 'Semua';

  static const Color primary = Color(0xFF2454C5);
  static const Color background = Color(0xFFF4F7FC);
  static const Color darkText = Color(0xFF263348);
  static const Color greyText = Color(0xFF8490A3);

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ---------------- DATA PENGGUNA ----------------

  String getName(Map<String, dynamic> data) {
    return (data['nama'] ??
        data['name'] ??
        data['displayName'] ??
        'Tanpa Nama')
        .toString();
  }

  String getEmail(Map<String, dynamic> data) {
    return (data['email'] ?? '-').toString();
  }

  String getPhoto(Map<String, dynamic> data) {
    return (data['photoUrl'] ??
        data['fotoURL'] ??
        data['photoURL'] ??
        data['foto'] ??
        '')
        .toString();
  }

  String getStatus(Map<String, dynamic> data) {
    final value = (data['status'] ?? 'active')
        .toString()
        .toLowerCase()
        .trim();

    if (value == 'active' || value == 'aktif') {
      return 'Aktif';
    }

    if (value == 'inactive' || value == 'nonaktif') {
      return 'Nonaktif';
    }

    if (value == 'suspended' ||
        value == 'ditangguhkan') {
      return 'Ditangguhkan';
    }

    return 'Nonaktif';
  }

  DateTime? getCreatedDate(Map<String, dynamic> data) {
    final date = data['createdAt'] ?? data['created_at'];

    if (date is Timestamp) {
      return date.toDate();
    }

    if (date is DateTime) {
      return date;
    }

    return null;
  }

  String getDate(Map<String, dynamic> data) {
    final date = getCreatedDate(data);

    if (date == null) return '-';

    const months = [
      'Januari', 'Februari', 'Maret', 'April',
      'Mei', 'Juni', 'Juli', 'Agustus',
      'September', 'Oktober', 'November', 'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // ---------------- STATUS ----------------

  Color statusColor(String status) {
    switch (status) {
      case 'Aktif':
        return const Color(0xFF159B72);
      case 'Nonaktif':
        return const Color(0xFF7B8494);
      case 'Ditangguhkan':
        return const Color(0xFFE05260);
      default:
        return greyText;
    }
  }

  Widget statusBadge(String status) {
    final color = statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            status,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- FILTER ----------------

  Widget buildFilter(String label, int count) {
    final selected = selectedFilter == label;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = label;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected ? primary : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected
                ? primary
                : const Color(0xFFE5EAF2),
          ),
          boxShadow: selected
              ? [
            BoxShadow(
              color: primary.withOpacity(0.15),
              blurRadius: 9,
              offset: const Offset(0, 3),
            ),
          ]
              : [],
        ),
        child: Text(
          '$label ($count)',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : darkText,
          ),
        ),
      ),
    );
  }

  // ---------------- KARTU PENGGUNA ----------------

  Widget buildUserCard(
      Map<String, dynamic> data,
      ) {
    final name = getName(data);
    final email = getEmail(data);
    final photo = getPhoto(data);
    final status = getStatus(data);

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFEBEFF5),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF253858).withOpacity(0.045),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Foto profil
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF0FF),
              borderRadius: BorderRadius.circular(17),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: photo.isNotEmpty
                  ? Image.network(
                photo,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return _avatarInitial(name);
                },
              )
                  : _avatarInitial(name),
            ),
          ),

          const SizedBox(width: 15),

          // Informasi pengguna
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: darkText,
                  ),
                ),

                const SizedBox(height: 5),

                Row(
                  children: [
                    const Icon(
                      Icons.email_outlined,
                      size: 14,
                      color: greyText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: greyText,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 7),

                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: greyText,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Terdaftar: ${getDate(data)}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: greyText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          statusBadge(status),
        ],
      ),
    );
  }

  Widget _avatarInitial(String name) {
    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          color: primary,
        ),
      ),
    );
  }

  // ---------------- SEARCH ----------------

  Widget buildSearchBar() {
    return Container(
      height: 49,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE5EAF2),
        ),
      ),
      child: TextField(
        controller: searchController,
        onChanged: (_) => setState(() {}),
        style: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          color: darkText,
        ),
        decoration: InputDecoration(
          hintText: 'Cari nama atau email pengguna...',
          hintStyle: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: const Color(0xFFA0A9B8),
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: primary,
            size: 21,
          ),
          suffixIcon: searchController.text.isNotEmpty
              ? IconButton(
            onPressed: () {
              searchController.clear();
              setState(() {});
            },
            icon: const Icon(
              Icons.close_rounded,
              size: 19,
              color: greyText,
            ),
          )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 14,
          ),
        ),
      ),
    );
  }

  // ---------------- EMPTY STATE ----------------

  Widget emptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(21),
            decoration: const BoxDecoration(
              color: Color(0xFFEAF0FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.people_outline_rounded,
              size: 42,
              color: primary,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            'Pengguna tidak ditemukan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Coba gunakan kata kunci atau filter lainnya.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: greyText,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- BUILD ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      body: SafeArea(
        child: StreamBuilder<
            QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .where('role', isEqualTo: 'user')
              .snapshots(),

          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Terjadi kesalahan: ${snapshot.error}',
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(
                  color: primary,
                ),
              );
            }

            final users = snapshot.data!.docs;

            final activeCount = users
                .where((e) => getStatus(e.data()) == 'Aktif')
                .length;

            final inactiveCount = users
                .where((e) => getStatus(e.data()) == 'Nonaktif')
                .length;

            final suspendedCount = users
                .where((e) =>
            getStatus(e.data()) == 'Ditangguhkan')
                .length;

            final keyword =
            searchController.text.toLowerCase().trim();

            final filteredUsers = users.where((doc) {
              final data = doc.data();

              final name = getName(data).toLowerCase();
              final email = getEmail(data).toLowerCase();
              final status = getStatus(data);

              final matchesSearch =
                  name.contains(keyword) ||
                      email.contains(keyword);

              final matchesFilter =
                  selectedFilter == 'Semua' ||
                      status == selectedFilter;

              return matchesSearch && matchesFilter;
            }).toList();

            filteredUsers.sort((a, b) {
              final aDate = getCreatedDate(a.data());
              final bDate = getCreatedDate(b.data());

              return (bDate ?? DateTime(2000))
                  .compareTo(aDate ?? DateTime(2000));
            });

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    24, 24, 24, 15,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Manajemen Pengguna',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    color: darkText,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Pantau dan kelola seluruh pengguna aplikasi SehatKu.',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    color: greyText,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF0FF),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.people_alt_rounded,
                                  color: primary,
                                  size: 19,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  '${users.length} Pengguna',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      // Search
                      buildSearchBar(),

                      const SizedBox(height: 17),

                      // Filter title
                      Text(
                        'Filter Status',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: darkText,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Filter chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            buildFilter('Semua', users.length),
                            const SizedBox(width: 8),
                            buildFilter('Aktif', activeCount),
                            const SizedBox(width: 8),
                            buildFilter('Nonaktif', inactiveCount),
                            const SizedBox(width: 8),
                            buildFilter(
                              'Ditangguhkan',
                              suspendedCount,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Garis pemisah
                const Divider(
                  height: 1,
                  color: Color(0xFFE7ECF4),
                ),

                // Daftar pengguna
                Expanded(
                  child: filteredUsers.isEmpty
                      ? emptyState()
                      : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      24, 18, 24, 25,
                    ),
                    itemCount: filteredUsers.length,
                    itemBuilder: (context, index) {
                      return buildUserCard(
                        filteredUsers[index].data(),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),

      // Navbar dikelola oleh AdminHomePage.
    );
  }
}
