import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/location_service.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

enum _AlertState { idle, countdown, sending, confirmed, error }

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  _AlertState _alertState = _AlertState.idle;
  int _countdown = 10;
  Timer? _countdownTimer;
  String _statusMessage = '';

  String? _selectedIncidentType;
  String? _incidentDescription;

  // Animations
  late AnimationController _ringCtrl;
  late Animation<double> _ringAnim;

  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    _ringAnim = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _ringCtrl, curve: Curves.linear),
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _ringCtrl.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _onSosPressed() {
    if (_alertState != _AlertState.idle) return;
    _showIncidentSelection();
  }

  void _showIncidentSelection() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2C353F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return _IncidentSelectionSheet(
          onSelect: (type, description) {
            Navigator.pop(context);
            setState(() {
              _selectedIncidentType = type;
              _incidentDescription = description;
            });
            _startCountdown();
          },
        );
      },
    );
  }

  void _startCountdown() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(AssetSource('sounds/alert_beep.mp3'));
    } catch (_) {}

    setState(() {
      _alertState = _AlertState.countdown;
      _countdown = 10;
    });

    _ringCtrl.forward(from: 0);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown <= 1) {
        timer.cancel();
        _sendAlert();
      } else {
        setState(() => _countdown--);
      }
    });
  }

  void _cancelAlert() async {
    _countdownTimer?.cancel();
    _ringCtrl.stop();
    _ringCtrl.reset();

    try {
      await _audioPlayer.stop();
      await _audioPlayer.setReleaseMode(ReleaseMode.release);
      await _audioPlayer.play(AssetSource('sounds/cancel_beep.mp3'));
    } catch (_) {}

    setState(() {
      _alertState = _AlertState.idle;
      _countdown = 10;
      _statusMessage = '';
      _selectedIncidentType = null;
      _incidentDescription = null;
    });
  }

  Future<void> _sendAlert() async {
    setState(() => _alertState = _AlertState.sending);

    final position = await LocationService.getCurrentLocation();
    if (position == null) {
      try { await _audioPlayer.stop(); } catch (_) {}
      setState(() {
        _alertState = _AlertState.error;
        _statusMessage =
            'Could not get GPS location. Please enable location services.';
      });
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted) setState(() => _alertState = _AlertState.idle);
      });
      return;
    }

    try {
      final result = await ApiService.sendAlert(
        latitude: position.latitude,
        longitude: position.longitude,
        type: _selectedIncidentType,
        description: _incidentDescription,
      );

      try { await _audioPlayer.stop(); } catch (_) {}

      if (result['success'] == true) {
        final station = result['assignedStation'];
        setState(() {
          _alertState = _AlertState.confirmed;
          _statusMessage =
              '${station['name']} has been alerted\n${station['distanceKm']} km away';
        });
        Future.delayed(const Duration(seconds: 8), () {
          if (mounted) setState(() => _alertState = _AlertState.idle);
        });
      } else {
        setState(() {
          _alertState = _AlertState.error;
          _statusMessage = result['message'] ?? 'Failed to send alert';
        });
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted) setState(() => _alertState = _AlertState.idle);
        });
      }
    } catch (e) {
      try { await _audioPlayer.stop(); } catch (_) {}
      setState(() {
        _alertState = _AlertState.error;
        _statusMessage = 'Network error. Please check your connection.';
      });
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted) setState(() => _alertState = _AlertState.idle);
      });
    }
  }

  Future<void> _signOut() async {
    await AuthService.signOut();
    if (mounted) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF2A0808), // Dark red
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.local_fire_department, color: Color(0xFFF07167), size: 24),
            SizedBox(width: 8),
            Text(
              'Fire Alert',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white70),
            onPressed: _signOut,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0000), Color(0xFF2D0000), Color(0xFF0D0D0D)],
          ),
        ),
        child: Stack(
        children: [
          // Main content
          Column(
            children: [
              const SizedBox(height: 30),
              // Headers
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Are you in an Emergency\nsituation?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "Don't worry! Kerala Fire & Rescue with you",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 40),

              // Dynamic center content based on state
              Expanded(
                child: Center(
                  child: _buildCenterContent(),
                ),
              ),

              // Bottom Options
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildBottomOption(Icons.info_outline, 'How to use', () {}),
                    _buildBottomOption(Icons.settings_outlined, 'Terms of use', () {}),
                    _buildBottomOption(Icons.person_outline, 'Profile', () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
                    }),
                  ],
                ),
              ),
              // Leave space for the floating SOS button
              const SizedBox(height: 50),
            ],
          ),

          // SOS Button positioned at the bottom center
          Align(
            alignment: Alignment.bottomCenter,
            child: _buildSosButton(),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildCenterContent() {
    if (_alertState == _AlertState.countdown) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Swipe to cancel bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: _SwipeCancelBar(onCancel: _cancelAlert),
          ),
          const SizedBox(height: 40),
          // 10 Sec Ring
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedBuilder(
                  animation: _ringAnim,
                  builder: (context, child) {
                    return CircularProgressIndicator(
                      value: _ringAnim.value,
                      strokeWidth: 6,
                      color: const Color(0xFFF07167),
                      backgroundColor: Colors.white10,
                    );
                  },
                ),
                Center(
                  child: Text(
                    '$_countdown Sec',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (_alertState == _AlertState.sending) {
      return const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Color(0xFFF07167)),
          SizedBox(height: 20),
          Text('Sending Alert...',
              style: TextStyle(color: Colors.white70, fontSize: 16)),
        ],
      );
    } else if (_alertState == _AlertState.confirmed) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, color: Colors.greenAccent, size: 60),
          const SizedBox(height: 16),
          const Text('Alert Confirmed!',
              style: TextStyle(
                  color: Colors.greenAccent,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(_statusMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 16)),
        ],
      );
    } else if (_alertState == _AlertState.error) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFF07167), size: 60),
          const SizedBox(height: 16),
          Text(_statusMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFF07167), fontSize: 16)),
        ],
      );
    }

    // Idle
    return const SizedBox.shrink();
  }

  Widget _buildBottomOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white54, size: 24),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildSosButton() {
    return GestureDetector(
      onTap: _onSosPressed,
      child: Container(
        width: 110,
        height: 110,
        margin:
            const EdgeInsets.only(bottom: 20), // slight offset from bottom edge
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: const Color(0xFFD32F2F), width: 14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 15,
              spreadRadius: 2,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: Text(
            'SOS',
            style: TextStyle(
              color: const Color(0xFF8B0000), // Dark red text
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Swipe-to-Cancel Bar Widget
// ─────────────────────────────────────────────
class _SwipeCancelBar extends StatefulWidget {
  final VoidCallback onCancel;
  const _SwipeCancelBar({required this.onCancel});

  @override
  State<_SwipeCancelBar> createState() => _SwipeCancelBarState();
}

class _SwipeCancelBarState extends State<_SwipeCancelBar> {
  double _dragOffset = 0;
  static const double _threshold = 220; // roughly width minus button

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: const Color(0xFF4A545C), // Grey background for the track
        borderRadius: BorderRadius.circular(32),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxDrag = constraints.maxWidth - 64; // width minus button size
          return Stack(
            children: [
              // Center Text
              const Center(
                child: Text(
                  'Swipe to cancel SOS',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              // Draggable Button
              Positioned(
                left: _dragOffset,
                top: 4,
                bottom: 4,
                child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      _dragOffset += details.delta.dx;
                      if (_dragOffset < 0) _dragOffset = 0;
                      if (_dragOffset > maxDrag) _dragOffset = maxDrag;
                    });
                  },
                  onHorizontalDragEnd: (details) {
                    if (_dragOffset > maxDrag * 0.8) {
                      // Trigger cancel
                      setState(() => _dragOffset = maxDrag);
                      widget.onCancel();
                    } else {
                      // Snap back
                      setState(() => _dragOffset = 0);
                    }
                  },
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF07167), // Salmon red
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_forward,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Incident Selection Bottom Sheet
// ─────────────────────────────────────────────
class _IncidentSelectionSheet extends StatefulWidget {
  final Function(String type, String? description) onSelect;

  const _IncidentSelectionSheet({required this.onSelect});

  @override
  State<_IncidentSelectionSheet> createState() =>
      _IncidentSelectionSheetState();
}

class _IncidentSelectionSheetState extends State<_IncidentSelectionSheet> {
  String? _selectedType;
  final TextEditingController _descController = TextEditingController();

  final List<Map<String, dynamic>> _incidentTypes = [
    {
      'title': 'Fire Incident',
      'icon': Icons.local_fire_department,
      'color': Colors.orange
    },
    {'title': 'Accident', 'icon': Icons.car_crash, 'color': Colors.redAccent},
    {'title': 'Rescue', 'icon': Icons.medical_services, 'color': Colors.blue},
    {'title': 'Other', 'icon': Icons.more_horiz, 'color': Colors.grey},
  ];

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Determine bottom padding for keyboard
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(
          left: 20, right: 20, top: 24, bottom: 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Incident Type',
            style: TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 16,
            children: _incidentTypes.map((typeMap) {
              final isSelected = _selectedType == typeMap['title'];
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedType = typeMap['title'];
                  });
                  // If not 'Other', instantly select and proceed
                  if (_selectedType != 'Other') {
                    widget.onSelect(_selectedType!, null);
                  }
                },
                child: Container(
                  width: (MediaQuery.of(context).size.width - 52) /
                      2, // 2 items per row
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? typeMap['color'].withOpacity(0.2)
                        : Colors.white.withOpacity(0.05),
                    border: Border.all(
                      color: isSelected ? typeMap['color'] : Colors.transparent,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(typeMap['icon'], color: typeMap['color'], size: 36),
                      const SizedBox(height: 10),
                      Text(
                        typeMap['title'],
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          if (_selectedType == 'Other') ...[
            const SizedBox(height: 24),
            const Text(
              'Describe the incident:',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _descController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Type or use voice...',
                      hintStyle: const TextStyle(color: Colors.white30),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.mic, color: Colors.white),
                    onPressed: () {
                      // Placeholder for voice input
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Voice input coming soon!')),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  widget.onSelect('Other', _descController.text);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF07167),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Confirm & Send SOS',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
