import 'package:first_app/auth.dart';
import 'package:first_app/services/profilepictureservice.dart';
import 'package:first_app/theme/theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:io';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final Auth _auth = Auth();
  final ProfilePictureService _profilePictureService = ProfilePictureService();
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  bool _isEditing = false;
  bool _isUploading = false;
  final TextEditingController _displayNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _loadUserData() {
    _displayNameController.text = _currentUser?.displayName ?? '';
    _emailController.text = _currentUser?.email ?? '';
  }

  Future<void> _updateProfile() async {
    try {
      await _auth.updateUserProfile(
        displayName: _displayNameController.text.trim(),
      );
      setState(() => _isEditing = false);
      _showSuccessSnackBar('Profile updated successfully');
    } catch (e) {
      _showErrorSnackBar('Failed to update profile: $e');
    }
  }

  Future<void> _handleProfilePictureAction(String action) async {
    try {
      File? imageFile;

      switch (action) {
        case 'gallery':
          imageFile = await _profilePictureService.pickImageFromGallery();
        case 'camera':
          imageFile = await _profilePictureService.takePhotoWithCamera();
        case 'delete':
          await _showDeleteConfirmation();
          return;
      }

      if (imageFile != null) {
        setState(() => _isUploading = true);
        await _profilePictureService.uploadProfilePicture(imageFile);
        setState(() => _isUploading = false);
        _showSuccessSnackBar('Profile picture updated successfully');
      }
    } catch (e) {
      setState(() => _isUploading = false);
      _showErrorSnackBar('Failed to update profile picture: $e');
    }
  }

  Future<void> _showDeleteConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Profile Picture'),
        content: const Text(
          'Are you sure you want to remove your profile picture?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        setState(() => _isUploading = true);
        await _profilePictureService.deleteProfilePicture();
        setState(() => _isUploading = false);
        _showSuccessSnackBar('Profile picture removed successfully');
      } catch (e) {
        setState(() => _isUploading = false);
        _showErrorSnackBar('Failed to remove profile picture: $e');
      }
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _auth.signOut();
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Column(
      children: [
        _buildProfilePicture(),
        const SizedBox(height: 16),
        _buildUserName(),
        const SizedBox(height: 8),
        _buildUserEmail(),
        const SizedBox(height: 16),
        _buildEditButton(),
      ],
    );
  }

  Widget _buildProfilePicture() {
    return Stack(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.midnightBlue, width: 3),
            gradient: LinearGradient(
              colors: [AppTheme.midnightBlue, AppTheme.accentBlue],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: _isUploading
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.transparent,
                  backgroundImage: _currentUser?.photoURL != null
                      ? CachedNetworkImageProvider(_currentUser!.photoURL!)
                      : null,
                  child: _currentUser?.photoURL == null
                      ? const Icon(Icons.person, size: 50, color: Colors.white)
                      : null,
                ),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.midnightBlue,
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.surface,
                width: 3,
              ),
            ),
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
              onSelected: (value) => _handleProfilePictureAction(value),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'gallery',
                  child: Text('Choose from Gallery'),
                ),
                const PopupMenuItem(value: 'camera', child: Text('Take Photo')),
                if (_currentUser?.photoURL != null)
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Remove Photo'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUserName() {
    if (_isEditing) {
      return SizedBox(
        width: 200,
        child: TextField(
          controller: _displayNameController,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          decoration: const InputDecoration(
            border: InputBorder.none,
            hintText: 'Display Name',
          ),
        ),
      );
    }

    return Text(
      _currentUser?.displayName ?? 'Unknown User',
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: AppTheme.darkText,
      ),
    );
  }

  Widget _buildUserEmail() {
    return Text(
      _currentUser?.email ?? 'No email',
      style: TextStyle(
        fontSize: 16,
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
      ),
    );
  }

  Widget _buildEditButton() {
    if (_isEditing) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ElevatedButton(
            onPressed: _updateProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.midnightBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: () {
              setState(() {
                _isEditing = false;
                _loadUserData();
              });
            },
            child: const Text('Cancel'),
          ),
        ],
      );
    }

    return OutlinedButton(
      onPressed: () => setState(() => _isEditing = true),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: AppTheme.midnightBlue),
      ),
      child: Text(
        'Edit Profile',
        style: TextStyle(color: AppTheme.midnightBlue),
      ),
    );
  }

  Widget _buildSettingsSection() {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const ListTile(
              leading: Icon(Icons.settings),
              title: Text(
                'App Settings',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.dark_mode),
              title: const Text('Dark Mode'),
              trailing: Switch(
                value: themeProvider.isDarkMode,
                onChanged: (value) {
                  themeProvider.setThemeMode(
                    value ? ThemeMode.dark : ThemeMode.light,
                  );
                },
                activeThumbColor: AppTheme.midnightBlue,
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.notifications),
              title: const Text('Push Notifications'),
              trailing: Switch(
                value: true,
                onChanged: (value) {
                  // TODO: Implement notification settings
                },
                activeThumbColor: AppTheme.midnightBlue,
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.security),
              title: const Text('Privacy Settings'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // TODO: Implement privacy settings
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileInfo() {
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildInfoItem(
              icon: Icons.person,
              title: 'User ID',
              value: _currentUser?.uid ?? 'Unknown',
            ),
            const Divider(),
            _buildInfoItem(
              icon: Icons.email,
              title: 'Email Verified',
              value: _currentUser?.emailVerified == true ? 'Yes' : 'No',
            ),
            const Divider(),
            _buildInfoItem(
              icon: Icons.calendar_today,
              title: 'Account Created',
              value: _currentUser?.metadata.creationTime != null
                  ? '${_currentUser!.metadata.creationTime!.difference(DateTime.now()).inDays.abs()} days ago'
                  : 'Unknown',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.midnightBlue),
      title: Text(title),
      subtitle: Text(value),
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildSignOutButton() {
    return Container(
      margin: const EdgeInsets.all(16),
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _signOut,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Text('Sign Out'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Profile & Settings'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 32),
            _buildSettingsSection(),
            const SizedBox(height: 16),
            _buildProfileInfo(),
            const SizedBox(height: 32),
            _buildSignOutButton(),
          ],
        ),
      ),
    );
  }
}
