const express = require('express');
const bcrypt = require('bcryptjs');
const Vehicle = require('../models/Vehicle');
const Incident = require('../models/Incident');
const { verifyToken, requireRole } = require('../middleware/auth');
const {
  emitVehicleAssigned,
  emitStatusUpdated,
  emitPasswordChanged,
} = require('../socket/socketHandler');

const router = express.Router();

// ─────────────────────────────────────────────
// GET /api/vehicles/:stationId
// Station: list all vehicles for this station
// ─────────────────────────────────────────────
router.get('/vehicles/:stationId', verifyToken, requireRole('station'), async (req, res) => {
  try {
    const vehicles = await Vehicle.find({ stationId: req.params.stationId })
      .select('-password')
      .lean();
    return res.json({ success: true, data: vehicles });
  } catch (err) {
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────
// POST /api/vehicles
// Station: create a new vehicle
// ─────────────────────────────────────────────
router.post('/vehicles', verifyToken, requireRole('station'), async (req, res) => {
  try {
    const { vehicleNumber, driverName, username, password } = req.body;
    
    if (!vehicleNumber || !driverName || !username || !password) {
      return res.status(400).json({ success: false, message: 'All fields are required' });
    }

    // Check if username already exists
    const existing = await Vehicle.findOne({ username });
    if (existing) {
      return res.status(400).json({ success: false, message: 'Username already in use' });
    }

    const vehicle = await Vehicle.create({
      stationId: req.user.id,
      vehicleNumber,
      driverName,
      username,
      password,
      status: 'AVAILABLE'
    });

    return res.status(201).json({ success: true, message: 'Vehicle created', data: { id: vehicle._id, vehicleNumber, driverName, username } });
  } catch (err) {
    console.error('create vehicle error:', err.message);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────
// POST /api/assign-vehicle
// Station assigns a vehicle to an incident
// Body: { incidentId, vehicleId }
// ─────────────────────────────────────────────
router.post('/assign-vehicle', verifyToken, requireRole('station'), async (req, res) => {
  try {
    const { incidentId, vehicleId } = req.body;
    if (!incidentId || !vehicleId) {
      return res.status(400).json({ success: false, message: 'incidentId and vehicleId required' });
    }

    // Verify vehicle belongs to this station
    const vehicle = await Vehicle.findOne({ _id: vehicleId, stationId: req.user.id });
    if (!vehicle) {
      return res.status(404).json({ success: false, message: 'Vehicle not found or not yours' });
    }
    if (vehicle.status === 'BUSY') {
      return res.status(409).json({ success: false, message: 'Vehicle is already busy' });
    }

    // Update incident
    const incident = await Incident.findByIdAndUpdate(
      incidentId,
      { assignedVehicleId: vehicleId, status: 'ASSIGNED' },
      { new: true }
    )
      .populate('assignedStationId', 'name')
      .populate('assignedVehicleId', 'vehicleNumber driverName')
      .lean();

    if (!incident) {
      return res.status(404).json({ success: false, message: 'Incident not found' });
    }

    // Mark vehicle as BUSY
    vehicle.status = 'BUSY';
    await vehicle.save();

    // Notify vehicle app via Socket.IO
    const io = req.app.get('io');
    emitVehicleAssigned(io, vehicleId, incident);

    console.log(`✅ Vehicle ${vehicle.vehicleNumber} assigned to incident ${incidentId}`);

    return res.json({ success: true, message: 'Vehicle assigned', data: incident });
  } catch (err) {
    console.error('assign-vehicle error:', err.message);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────
// POST /api/update-status
// Vehicle updates incident status
// Body: { incidentId, status }
// ─────────────────────────────────────────────
router.post('/update-status', verifyToken, requireRole('vehicle'), async (req, res) => {
  try {
    const { incidentId, status, resolutionNotes } = req.body;
    const validStatuses = ['ON_THE_WAY', 'REACHED', 'RESOLVED'];

    if (!incidentId || !status) {
      return res.status(400).json({ success: false, message: 'incidentId and status required' });
    }
    if (!validStatuses.includes(status)) {
      return res.status(400).json({
        success: false,
        message: `status must be one of: ${validStatuses.join(', ')}`,
      });
    }

    const updateData = { status };
    if (status === 'RESOLVED') {
      updateData.resolvedAt = new Date();
      if (resolutionNotes) {
        updateData.resolutionNotes = resolutionNotes;
      }
    }

    const incident = await Incident.findByIdAndUpdate(incidentId, updateData, { new: true }).lean();

    if (!incident) {
      return res.status(404).json({ success: false, message: 'Incident not found' });
    }

    // If resolved, free the vehicle
    if (status === 'RESOLVED' && incident.assignedVehicleId) {
      await Vehicle.findByIdAndUpdate(incident.assignedVehicleId, { status: 'AVAILABLE' });
    }

    // Notify station dashboard via Socket.IO
    const io = req.app.get('io');
    if (incident.assignedStationId) {
      emitStatusUpdated(io, incident.assignedStationId.toString(), incidentId, status);
    }

    console.log(`📡 Incident ${incidentId} status → ${status}`);

    return res.json({ success: true, message: `Status updated to ${status}`, data: incident });
  } catch (err) {
    console.error('update-status error:', err.message);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────
// PUT /api/vehicles/:vehicleId
// Station updates a vehicle's driver name and/or password
// Body: { driverName, password }
// ─────────────────────────────────────────────
router.put(
  '/vehicles/:vehicleId',
  verifyToken,
  requireRole('station'),
  async (req, res) => {
    try {
      const { vehicleId } = req.params;
      const { driverName, password } = req.body;

      // Ensure vehicle belongs to this station
      const vehicle = await Vehicle.findOne({ _id: vehicleId, stationId: req.user.id });
      if (!vehicle) {
        return res.status(404).json({ success: false, message: 'Vehicle not found or not yours' });
      }

      if (driverName) vehicle.driverName = driverName;
      if (password && password.length >= 6) {
        vehicle.password = password; // pre-save hook will hash it
      }

      await vehicle.save();

      // If password changed, notify vehicle app to log out and re-authenticate
      if (password && password.length >= 6) {
        const io = req.app.get('io');
        emitPasswordChanged(io, vehicleId);
      }

      return res.json({ success: true, message: 'Vehicle updated successfully' });
    } catch (err) {
      console.error('update-vehicle error:', err.message);
      return res.status(500).json({ success: false, message: 'Server error' });
    }
  }
);

// ─────────────────────────────────────────────
// GET /api/vehicle/active-mission
// Vehicle: get currently assigned active incident
// ─────────────────────────────────────────────
router.get('/vehicle/active-mission', verifyToken, requireRole('vehicle'), async (req, res) => {
  try {
    const incident = await Incident.findOne({
      assignedVehicleId: req.user.id,
      status: { $in: ['ASSIGNED', 'ON_THE_WAY', 'REACHED'] },
    })
      .populate('assignedStationId', 'name latitude longitude')
      .lean();

    return res.json({ success: true, data: incident || null });
  } catch (err) {
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

module.exports = router;
