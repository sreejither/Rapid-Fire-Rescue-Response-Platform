const express = require('express');
const jwt = require('jsonwebtoken');
const { admin } = require('../config/firebase');
const FireStation = require('../models/FireStation');
const Vehicle = require('../models/Vehicle');
const User = require('../models/User');
const { verifyToken, requireRole } = require('../middleware/auth');

const router = express.Router();

// ─────────────────────────────────────────────
// POST /api/auth/verify-token
// User App: Verify Firebase ID token → return app JWT
// ─────────────────────────────────────────────
router.post('/verify-token', async (req, res) => {
  try {
    const { idToken } = req.body;
    if (!idToken) return res.status(400).json({ success: false, message: 'idToken required' });

    // Verify with Firebase Admin
    const decoded = await admin.auth().verifyIdToken(idToken);
    const { uid, phone_number } = decoded;

    // Upsert user in MongoDB
    let user = await User.findOne({ firebaseUid: uid });
    if (!user) {
      user = await User.create({ firebaseUid: uid, phoneNumber: phone_number || 'unknown' });
    }

    // Issue our own JWT
    const token = jwt.sign(
      { id: user._id, firebaseUid: uid, role: 'user' },
      process.env.JWT_SECRET,
      { expiresIn: '30d' }
    );

    return res.json({ success: true, token, userId: user._id });
  } catch (err) {
    console.error('verify-token error:', err.message);
    return res.status(401).json({ success: false, message: 'Invalid Firebase token' });
  }
});

// ─────────────────────────────────────────────
// POST /api/auth/dev-login
// User App: Dev bypass for local testing
// ─────────────────────────────────────────────
router.post('/dev-login', async (req, res) => {
  try {
    let user = await User.findOne({ phoneNumber: '+910000000000' });
    if (!user) {
      user = await User.create({ firebaseUid: 'dev_user_123', phoneNumber: '+910000000000' });
    }
    const token = jwt.sign(
      { id: user._id, firebaseUid: user.firebaseUid, role: 'user' },
      process.env.JWT_SECRET,
      { expiresIn: '30d' }
    );
    return res.json({ success: true, token, userId: user._id });
  } catch (err) {
    console.error('dev-login error:', err.message);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────
// POST /api/auth/station-login
// Station App: username + password → JWT
// ─────────────────────────────────────────────
router.post('/station-login', async (req, res) => {
  try {
    const { username, password } = req.body;
    if (!username || !password)
      return res.status(400).json({ success: false, message: 'username and password required' });

    const station = await FireStation.findOne({ username: username.toLowerCase() });
    if (!station)
      return res.status(401).json({ success: false, message: 'Invalid credentials' });

    const isMatch = await station.comparePassword(password);
    if (!isMatch)
      return res.status(401).json({ success: false, message: 'Invalid credentials' });

    const token = jwt.sign(
      { id: station._id, name: station.name, role: 'station' },
      process.env.JWT_SECRET,
      { expiresIn: '7d' }
    );

    return res.json({
      success: true,
      token,
      station: {
        id: station._id,
        name: station.name,
        latitude: station.latitude,
        longitude: station.longitude,
      },
    });
  } catch (err) {
    console.error('station-login error:', err.message);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────
// POST /api/auth/vehicle-login
// Vehicle App: username + password → JWT
// ─────────────────────────────────────────────
router.post('/vehicle-login', async (req, res) => {
  try {
    const { username, password } = req.body;
    if (!username || !password)
      return res.status(400).json({ success: false, message: 'username and password required' });

    const vehicle = await Vehicle.findOne({ username: username.toLowerCase() }).populate(
      'stationId',
      'name latitude longitude'
    );
    if (!vehicle)
      return res.status(401).json({ success: false, message: 'Invalid credentials' });

    const isMatch = await vehicle.comparePassword(password);
    if (!isMatch)
      return res.status(401).json({ success: false, message: 'Invalid credentials' });

    const token = jwt.sign(
      { id: vehicle._id, stationId: vehicle.stationId._id, role: 'vehicle' },
      process.env.JWT_SECRET,
      { expiresIn: '7d' }
    );

    return res.json({
      success: true,
      token,
      vehicle: {
        id: vehicle._id,
        vehicleNumber: vehicle.vehicleNumber,
        driverName: vehicle.driverName,
        status: vehicle.status,
        station: vehicle.stationId,
      },
    });
  } catch (err) {
    console.error('vehicle-login error:', err.message);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────
// PUT /api/auth/station/location
// Station App: Update station location
// ─────────────────────────────────────────────
router.put('/station/location', verifyToken, requireRole('station'), async (req, res) => {
  try {
    const { latitude, longitude } = req.body;
    if (!latitude || !longitude) {
      return res.status(400).json({ success: false, message: 'Latitude and longitude are required' });
    }

    const station = await FireStation.findByIdAndUpdate(
      req.user.id,
      { latitude, longitude },
      { new: true }
    );

    if (!station) return res.status(404).json({ success: false, message: 'Station not found' });

    return res.json({ success: true, message: 'Location updated successfully', data: { latitude: station.latitude, longitude: station.longitude } });
  } catch (err) {
    console.error('station-location update error:', err.message);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

module.exports = router;
