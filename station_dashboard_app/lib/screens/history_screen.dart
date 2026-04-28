import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/incident_provider.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<IncidentProvider>(
      builder: (context, provider, _) {
        // Filter only resolved incidents and sort by date descending
        final resolvedIncidents = provider.incidents
            .where((i) => i['status'] == 'RESOLVED')
            .toList()
          ..sort((a, b) {
            final dateA = DateTime.parse(a['createdAt']);
            final dateB = DateTime.parse(b['createdAt']);
            return dateB.compareTo(dateA); // Newest first
          });

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  const Text('Incident History',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: provider.fetchIncidents,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Refresh'),
                    style: TextButton.styleFrom(foregroundColor: Colors.white54),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white10, height: 1),
            Expanded(
              child: resolvedIncidents.isEmpty
                  ? const Center(child: Text('No resolved cases found', style: TextStyle(color: Colors.white38, fontSize: 15)))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      itemCount: resolvedIncidents.length,
                      itemBuilder: (context, index) {
                        final incident = resolvedIncidents[index];
                        final timeString = incident['createdAt'] != null
                            ? DateFormat('MMM dd, yyyy - hh:mm a').format(DateTime.parse(incident['createdAt']).toLocal())
                            : 'Unknown Date';
                        
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A22),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withOpacity(0.07)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    incident['type'] == 'Fire' ? Icons.local_fire_department : Icons.warning_amber_rounded,
                                    color: Colors.grey,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    incident['type'] ?? 'Emergency',
                                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                                  ),
                                  const Spacer(),
                                  Text(
                                    timeString,
                                    style: const TextStyle(color: Colors.white38, fontSize: 12),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                incident['description']?.isNotEmpty == true ? incident['description'] : 'No description provided.',
                                style: const TextStyle(color: Colors.white70, fontSize: 13),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  const Icon(Icons.check_circle, color: Color(0xFF66BB6A), size: 16),
                                  const SizedBox(width: 6),
                                  const Text('RESOLVED', style: TextStyle(color: Color(0xFF66BB6A), fontSize: 12, fontWeight: FontWeight.w700)),
                                  const Spacer(),
                                  if (incident['assignedVehicleId'] != null)
                                    Text(
                                      'Handled by: ${incident['assignedVehicleId']['vehicleNumber'] ?? 'Unknown'}',
                                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                                    )
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
