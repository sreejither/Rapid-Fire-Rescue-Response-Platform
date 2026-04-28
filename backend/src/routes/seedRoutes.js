const express = require('express');
const FireStation = require('../models/FireStation');
const Vehicle = require('../models/Vehicle');

const router = express.Router();

// ─────────────────────────────────────────────
// POST /api/seed
// DEV ONLY: Seeds sample fire stations and vehicles
// Remove or protect this route before deploying to production!
// ─────────────────────────────────────────────
router.post('/seed', async (req, res) => {
  try {
    // Clear existing data
    await FireStation.deleteMany({});
    await Vehicle.deleteMany({});

    const path = require('path');
    const fs = require('fs');
    const geocodedDataPath = path.join(__dirname, '../../geocoded_stations.json');
    const geocodedStations = JSON.parse(fs.readFileSync(geocodedDataPath, 'utf-8'));

    const stationsData = geocodedStations.map((station) => {
      const username = station.name.replace(/\s+/g, '');
      let prefix = username.substring(0, 4);
      prefix = prefix.charAt(0).toUpperCase() + prefix.slice(1).toLowerCase();
      const password = `${prefix}123`;
      
      return {
        name: `${station.name} Fire & Rescue`,
        username: username,
        password: password,
        latitude: station.lat,
        longitude: station.lng,
        engineCount: 3 + Math.floor(Math.random() * 5),
        personnelCount: 15 + Math.floor(Math.random() * 25),
        equipment: ['Fire Hose', 'SCBA Set', 'First Aid Kit'],
        isActive: true,
      };
    });

    const stations = await FireStation.create(stationsData);

    // Create vehicles for each station
    const vehicleData = [];
    const vehicleCredentials = [];

    for (let i = 0; i < stations.length; i++) {
      const station = stations[i];
      for (let v = 1; v <= 2; v++) {
        const vehicleNumber = `KL-${String(i + 1).padStart(2, '0')}-FR-${String(v).padStart(3, '0')}`;
        const username = vehicleNumber.toLowerCase(); // Use reg no as username
        const password = `vehicle123`;
        vehicleCredentials.push({ username, password, station: station.name });
        vehicleData.push({
          stationId: station._id,
          vehicleNumber: vehicleNumber,
          driverName: `Driver ${String.fromCharCode(65 + i * 2 + v - 1)}`,
          username: username,
          password: password,
          status: 'AVAILABLE',
        });
      }
    }

    await Vehicle.create(vehicleData);

    return res.json({
      success: true,
      message: '🌱 Database seeded successfully',
      stations: stations.map((s) => ({ id: s._id, name: s.name, username: s.username })),
      vehicleCredentials,
      note: '⚠️  All station passwords: station123 | All vehicle passwords: vehicle123',
    });
  } catch (err) {
    console.error('seed error:', err.message);
    return res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
