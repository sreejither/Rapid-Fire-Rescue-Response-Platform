const express = require('express');
const Incident = require('../models/Incident');
const { verifyToken, requireRole } = require('../middleware/auth');

const router = express.Router();

// ─────────────────────────────────────────────
// GET /api/incidents/:stationId
// Station Dashboard: get all incidents assigned to this station
// Query params: ?status=NEW&limit=20&page=1
// ─────────────────────────────────────────────
router.get('/incidents/:stationId', verifyToken, requireRole('station'), async (req, res) => {
  try {
    const { stationId } = req.params;
    const { status, limit = 20, page = 1 } = req.query;

    // Ensure station can only see its own incidents
    if (req.user.id !== stationId) {
      return res.status(403).json({ success: false, message: 'Access denied' });
    }

    const filter = { assignedStationId: stationId };
    if (status) filter.status = status;

    const incidents = await Incident.find(filter)
      .populate('assignedVehicleId', 'vehicleNumber driverName')
      .sort({ createdAt: -1 })
      .limit(Number(limit))
      .skip((Number(page) - 1) * Number(limit))
      .lean();

    const total = await Incident.countDocuments(filter);

    return res.json({
      success: true,
      data: incidents,
      pagination: {
        total,
        page: Number(page),
        limit: Number(limit),
        totalPages: Math.ceil(total / Number(limit)),
      },
    });
  } catch (err) {
    console.error('get-incidents error:', err.message);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────
// GET /api/incidents/detail/:incidentId
// Get a single incident with full details
// ─────────────────────────────────────────────
router.get('/incidents/detail/:incidentId', verifyToken, async (req, res) => {
  try {
    const incident = await Incident.findById(req.params.incidentId)
      .populate('assignedStationId', 'name latitude longitude')
      .populate('assignedVehicleId', 'vehicleNumber driverName')
      .lean();

    if (!incident) {
      return res.status(404).json({ success: false, message: 'Incident not found' });
    }

    return res.json({ success: true, data: incident });
  } catch (err) {
    console.error('get-incident-detail error:', err.message);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

module.exports = router;
