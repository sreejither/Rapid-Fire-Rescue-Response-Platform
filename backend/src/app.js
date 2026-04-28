const express = require('express');
const cors = require('cors');
const rateLimit = require('express-rate-limit');

const authRoutes = require('./routes/authRoutes');
const alertRoutes = require('./routes/alertRoutes');
const incidentRoutes = require('./routes/incidentRoutes');
const vehicleRoutes = require('./routes/vehicleRoutes');
const seedRoutes = require('./routes/seedRoutes');

const app = express();

// Rate limiting
const limiter = rateLimit({
  windowMs: 10 * 60 * 1000, // 10 minutes
  max: 100, // Limit each IP to 100 requests per window
  message: { success: false, message: 'Too many requests from this IP, please try again later.' }
});

// Middleware
const allowedOrigins = process.env.ALLOWED_ORIGINS ? process.env.ALLOWED_ORIGINS.split(',') : [];
app.use(cors({
  origin: process.env.NODE_ENV === 'production' ? allowedOrigins : '*',
}));

app.use(express.json());
app.use(limiter);

// Health check
app.get('/health', (req, res) => {
  res.json({ status: 'OK', message: 'Fire Incident API is running' });
});

// Routes
app.use('/api/auth', authRoutes);
app.use('/api', alertRoutes);
app.use('/api', incidentRoutes);
app.use('/api', vehicleRoutes);

// Protect seed route with Admin Key
app.use('/api', (req, res, next) => {
  if (req.path === '/seed' && process.env.NODE_ENV === 'production') {
    if (req.headers['x-admin-key'] !== process.env.ADMIN_KEY) {
      return res.status(403).json({ success: false, message: 'Forbidden: Invalid Admin Key' });
    }
  }
  next();
}, seedRoutes);

// 404 handler
app.use((req, res) => {
  res.status(404).json({ success: false, message: 'Route not found' });
});

// Global error handler
app.use((err, req, res, next) => {
  console.error('❌ Server Error:', err.message);
  res.status(500).json({ success: false, message: 'Internal server error' });
});

module.exports = app;
