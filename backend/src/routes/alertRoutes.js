const express = require('express');
const FireStation = require('../models/FireStation');
const Incident = require('../models/Incident');
const { findNearestStation } = require('../utils/haversine');
const { emitNewIncident } = require('../socket/socketHandler');
const { verifyToken } = require('../middleware/auth');

const router = express.Router();

// ─────────────────────────────────────────────
// POST /api/send-alert
// User sends emergency alert — finds nearest station and creates incident
// Body: { userId, latitude, longitude }
// ─────────────────────────────────────────────
router.post('/send-alert', verifyToken, async (req, res) => {
  try {
    const { latitude, longitude, type, description } = req.body;
    const userId = req.user.id;

    if (!latitude || !longitude) {
      return res.status(400).json({ success: false, message: 'latitude and longitude required' });
    }

    // Fetch all active fire stations
    const stations = await FireStation.find({ isActive: true });
    if (stations.length === 0) {
      return res.status(503).json({ success: false, message: 'No active fire stations available' });
    }

    // Find nearest using Haversine
    const { station, distanceKm } = findNearestStation(latitude, longitude, stations);

    // Create incident
    const incident = await Incident.create({
      userId,
      latitude,
      longitude,
      type: type || 'Emergency',
      description: description || '',
      status: 'NEW',
      assignedStationId: station._id,
    });

    // Populate station details for socket payload
    const populatedIncident = await Incident.findById(incident._id)
      .populate('assignedStationId', 'name latitude longitude')
      .lean();

    // Real-time alert to the assigned station
    const io = req.app.get('io');
    emitNewIncident(io, station._id.toString(), populatedIncident);

    console.log(`🚨 New incident ${incident._id} → Station: ${station.name} (${distanceKm} km)`);

    return res.status(201).json({
      success: true,
      message: 'Alert sent successfully',
      incidentId: incident._id,
      assignedStation: {
        id: station._id,
        name: station.name,
        distanceKm,
      },
    });
  } catch (err) {
    console.error('send-alert error:', err.message);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

module.exports = router;
