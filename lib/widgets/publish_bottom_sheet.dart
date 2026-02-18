import 'package:flutter/material.dart';
import '../models/video_item.dart';
import '../services/post_pulse_service.dart';

class PublishBottomSheet extends StatefulWidget {
  final VideoItem video;

  const PublishBottomSheet({super.key, required this.video});

  @override
  State<PublishBottomSheet> createState() => _PublishBottomSheetState();
}

class _PublishBottomSheetState extends State<PublishBottomSheet> {
  final PostPulseService _api = PostPulseService();
  List<dynamic> _accounts = [];
  bool _isLoading = true;
  String? _selectedAccountId;
  bool _isPublishing = false;
  String _statusMessage = '';
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final accounts = await _api.getAccounts();
    setState(() {
      _accounts = accounts;
      _isLoading = false;
    });
  }

  Future<void> _handlePublish() async {
    if (_selectedAccountId == null) return;

    setState(() {
      _isPublishing = true;
      _statusMessage = 'Initializing import...';
      _progress = 0;
    });

    try {
      // 1. Start media import
      final importResult = await _api.importMedia(
        widget.video.videoUrl,
        'video_${widget.video.id}.mp4',
      );

      if (importResult == null || importResult['id'] == null) {
        throw Exception('Failed to start media import');
      }

      final int importId = importResult['id'];
      String s3Key = '';
      bool isReady = false;

      // 2. Poll for status
      while (!isReady) {
        await Future.delayed(const Duration(seconds: 1));
        final status = await _api.getImportStatus(importId);
        
        if (status == null) continue;

        final String state = status['state'] ?? 'UNKNOWN';
        final int bytes = status['bytesDownloaded'] ?? 0;
        final int total = status['totalBytes'] ?? 0;

        if (mounted) {
          setState(() {
            _statusMessage = 'Status: $state';
            if (total > 0) {
              _progress = bytes / total;
            }
          });
        }

        if (state == 'READY') {
          s3Key = status['s3Key'];
          isReady = true;
        } else if (state.startsWith('FAILED')) {
          throw Exception('Import failed: ${status['errorMessage'] ?? 'Unknown error'}');
        }
      }

      // 3. Schedule the post
      setState(() => _statusMessage = 'Scheduling post...');
      
      final selectedAccount = _accounts.firstWhere((acc) => acc['id'].toString() == _selectedAccountId);
      final platform = selectedAccount['platform'];

      Map<String, dynamic> platformSettings = {'type': platform};
      if (platform == 'INSTAGRAM') {
        platformSettings['publicationType'] = 'REELS';
      } else if (platform == 'TIK_TOK') {
        platformSettings['title'] = widget.video.title;
        platformSettings['privacyLevel'] = 'PUBLIC_TO_EVERYONE';
        platformSettings['hasUsageConfirmation'] = true;
      } else if (platform == 'YOUTUBE') {
        platformSettings['title'] = widget.video.title;
        platformSettings['privacyStatus'] = 'PUBLIC';
      }

      final schedulePayload = {
        'scheduledTime': DateTime.now().toUtc().toIso8601String().split('.')[0], // YYYY-MM-DDTHH:mm:ss
        'isDraft': false,
        'publications': [
          {
            'socialMediaAccountId': int.parse(_selectedAccountId!),
            'platformSettings': platformSettings,
            'posts': [
              {
                'content': widget.video.title,
                'attachmentPaths': [s3Key],
              }
            ]
          }
        ]
      };

      final success = await _api.schedulePost(schedulePayload);

      if (success && mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully published "${widget.video.title}"!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception('Failed to schedule post');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isPublishing = false;
          _statusMessage = '';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A24),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: (widget.video.thumbnailUrl.isNotEmpty)
                  ? Image.network(widget.video.thumbnailUrl, height: 60, width: 60, fit: BoxFit.cover)
                  : Container(
                      height: 60,
                      width: 60,
                      color: Colors.black,
                      alignment: Alignment.center,
                      child: const Icon(Icons.video_library, color: Colors.white24, size: 40),
                    ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('PUBLISH VIDEO', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
                    Text(widget.video.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text('SELECT ACCOUNT', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (_isLoading)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else if (_accounts.isEmpty)
            _buildEmptyState()
          else
            _buildAccountList(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: (_selectedAccountId == null || _isPublishing) ? null : _handlePublish,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB066FE),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _isPublishing 
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        height: 20, 
                        width: 20, 
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _statusMessage, 
                        style: const TextStyle(fontSize: 10, color: Colors.white70)
                      ),
                      if (_progress > 0 && _progress < 1)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: _progress,
                              minHeight: 2,
                              backgroundColor: Colors.white24,
                              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                        ),
                    ],
                  )
                : const Text('PUBLISH NOW', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildAccountList() {
    return Column(
      children: _accounts.map((acc) {
        final isSelected = _selectedAccountId == acc['id']?.toString();
        return GestureDetector(
          onTap: () => setState(() => _selectedAccountId = acc['id']?.toString()),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFB066FE).withOpacity(0.1) : Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isSelected ? const Color(0xFFB066FE) : Colors.transparent),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundImage: (acc['accountAvatarUrl'] != null && acc['accountAvatarUrl'].toString().trim().isNotEmpty)
                      ? NetworkImage(acc['accountAvatarUrl'])
                      : null,
                  radius: 18,
                  backgroundColor: Colors.white.withOpacity(0.1),
                  child: (acc['accountAvatarUrl'] == null || acc['accountAvatarUrl'].toString().trim().isEmpty)
                      ? const Icon(Icons.person, size: 18, color: Colors.white70)
                      : null,
                ),
                const SizedBox(width: 12),
                Text(acc['accountUsername'] ?? acc['accountDisplayName'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(width: 8),
                if (acc['platform'] != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      acc['platform'].toString().toUpperCase(),
                      style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey),
                    ),
                  ),
                const Spacer(),
                if (isSelected) const Icon(Icons.check_circle, color: Color(0xFFB066FE)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(20),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(Icons.link_off, color: Colors.grey, size: 40),
          SizedBox(height: 8),
          Text('No accounts connected', style: TextStyle(color: Colors.grey)),
          Text('Go to Settings to add one', style: TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }
}
