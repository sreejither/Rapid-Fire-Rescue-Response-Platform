/**
 * Socket.IO handler — manages all real-time events.
 *
 * Rooms:
 *   station:<stationId>  → fire station dashboard listens here
 *   vehicle:<vehicleId>  → rescue vehicle app listens here
 *
 * Events (Client → Server):
 *   join-station  { stationId }
 *   join-vehicle  { vehicleId }
 *   ping-alive    { id }          (heartbeat)
 *
 * Events (Server → Client):
 *   new-incident      { incident }              → station room
 *   vehicle-assigned  { incident, vehicleId }   → vehicle room
 *   status-updated    { incidentId, status }    → station room
 *   password-changed  {}                        → vehicle room
 */

const initSocketHandler = (io) => {
  io.on('connection', (socket) => {
    console.log(`🔌 Socket connected: ${socket.id}`);

    // Station dashboard joins its own room
    socket.on('join-station', ({ stationId }) => {
      if (!stationId) return;
      socket.join(`station:${stationId}`);
      console.log(`📡 Station ${stationId} joined room`);
    });

    // Vehicle app joins its own room
    socket.on('join-vehicle', ({ vehicleId }) => {
      if (!vehicleId) return;
      socket.join(`vehicle:${vehicleId}`);
      console.log(`🚒 Vehicle ${vehicleId} joined room`);
    });

    // Heartbeat
    socket.on('ping-alive', ({ id }) => {
      socket.emit('pong-alive', { id, serverTime: new Date().toISOString() });
    });

    socket.on('disconnect', () => {
      console.log(`❌ Socket disconnected: ${socket.id}`);
    });
  });
};

/**
 * Emit a new incident alert to a fire station's room.
 * Called from alertRoutes.js after incident creation.
 */
const emitNewIncident = (io, stationId, incident) => {
  io.to(`station:${stationId}`).emit('new-incident', { incident });
};

/**
 * Emit vehicle assignment to vehicle room.
 * Called from vehicleRoutes.js after assignment.
 */
const emitVehicleAssigned = (io, vehicleId, incident) => {
  io.to(`vehicle:${vehicleId}`).emit('vehicle-assigned', { incident });
};

/**
 * Emit status update to station room.
 * Called when vehicle updates status.
 */
const emitStatusUpdated = (io, stationId, incidentId, status) => {
  io.to(`station:${stationId}`).emit('status-updated', { incidentId, status });
};

/**
 * Notify vehicle that their password was changed.
 * Called from vehicleRoutes.js password reset endpoint.
 */
const emitPasswordChanged = (io, vehicleId) => {
  io.to(`vehicle:${vehicleId}`).emit('password-changed', {
    message: 'Your password has been changed by the station. Please log in again.',
  });
};

module.exports = {
  initSocketHandler,
  emitNewIncident,
  emitVehicleAssigned,
  emitStatusUpdated,
  emitPasswordChanged,
};
