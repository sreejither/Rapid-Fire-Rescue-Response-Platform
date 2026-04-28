require('dotenv').config();
const http = require('http');
const { Server } = require('socket.io');
const app = require('./src/app');
const connectDB = require('./src/config/db');
const { initSocketHandler } = require('./src/socket/socketHandler');

const PORT = process.env.PORT || 3000;

// Connect to MongoDB Atlas
connectDB();

// Create HTTP server
const server = http.createServer(app);

// Attach Socket.IO
const allowedOrigins = process.env.ALLOWED_ORIGINS ? process.env.ALLOWED_ORIGINS.split(',') : [];
const io = new Server(server, {
  cors: {
    origin: process.env.NODE_ENV === 'production' ? allowedOrigins : '*',
    methods: ['GET', 'POST'],
  },
});

// Make io accessible from routes via app
app.set('io', io);

// Initialize socket event handlers
initSocketHandler(io);

server.listen(PORT, () => {
  console.log(`🚒 Fire Incident Backend running on port ${PORT}`);
});
