import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/post_pulse_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final PostPulseService _api = PostPulseService();
  bool _isProvisioning = false;
  String? _userUuid;

  @override
  void initState() {
    super.initState();
    _checkUserStatus();
  }

  Future<void> _checkUserStatus() async {
    setState(() => _isProvisioning = true);
    // In a real app, externalUserId would come from the app's own auth
    final uuid = await _api.getOrCreateUser('demo_user_123', 'Demo User', 'demo@vibestudio.com');
    if (!mounted) return;
    setState(() {
      _userUuid = uuid;
      _isProvisioning = false;
    });
  }

  Future<void> _connectPlatform(String platform) async {
    const redirectUri = 'vibestudio://callback';
    final url = await _api.getConnectUrl(platform, redirectUri);
    
    if (url != null) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'USER IDENTITY',
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFB066FE),
                  child: Icon(Icons.person, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Demo User', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(_isProvisioning ? 'Provisioning...' : 'ID: ${_userUuid?.substring(0, 8) ?? "..."}...', 
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          const Text(
            'CONNECTIONS',
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12),
          ),
          const SizedBox(height: 10),
          _PlatformTile(
            name: 'TikTok',
            icon: FontAwesomeIcons.tiktok,
            color: Colors.white,
            onConnect: () => _connectPlatform('tiktok'),
          ),
          _PlatformTile(
            name: 'Instagram',
            icon: FontAwesomeIcons.instagram,
            color: Colors.pinkAccent,
            onConnect: () => _connectPlatform('instagram'),
          ),
          _PlatformTile(
            name: 'YouTube',
            icon: FontAwesomeIcons.youtube,
            color: Colors.red,
            onConnect: () => _connectPlatform('youtube'),
          ),
        ],
      ),
    );
  }
}

class _PlatformTile extends StatelessWidget {
  final String name;
  final IconData icon;
  final Color color;
  final VoidCallback onConnect;

  const _PlatformTile({
    required this.name,
    required this.icon,
    required this.color,
    required this.onConnect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing: TextButton(
          onPressed: onConnect,
          child: const Text('CONNECT'),
        ),
      ),
    );
  }
}
