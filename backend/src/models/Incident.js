const mongoose = require('mongoose');

const INCIDENT_STATUSES = ['NEW', 'ASSIGNED', 'ON_THE_WAY', 'REACHED', 'RESOLVED'];

const incidentSchema = new mongoose.Schema(
  {
    userId: {
      type: String, // Firebase UID or MongoDB User _id
      required: true,
    },
    latitude: {
      type: Number,
      required: true,
    },
    longitude: {
      type: Number,
      required: true,
    },
    address: {
      type: String,
      default: 'Unknown location',
    },
    type: {
      type: String,
      default: 'Emergency',
    },
    description: {
      type: String,
      default: '',
    },
    resolutionNotes: {
      type: String,
      default: '',
    },
    status: {
      type: String,
      enum: INCIDENT_STATUSES,
      default: 'NEW',
    },
    assignedStationId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'FireStation',
      default: null,
    },
    assignedVehicleId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Vehicle',
      default: null,
    },
    resolvedAt: {
      type: Date,
      default: null,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Incident', incidentSchema);
