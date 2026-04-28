# Rapid-Fire-Rescue-Response-Platform
# 🚒 Fire Incident Emergency Response System

A complete emergency response platform with 3 Flutter apps and a Node.js backend.

---

## 📁 Project Structure

```
fire-incident-localization-system/
├── backend/               ← Node.js + Express + MongoDB + Socket.IO
├── user_app/              ← Flutter: Citizen emergency alert app
├── station_dashboard_app/ ← Flutter: Fire station dashboard (responsive)
└── vehicle_app/           ← Flutter: Rescue vehicle driver app
```

---

## ⚡ Quick Start

### Step 1 — Firebase Setup (One Time)

1. Go to [console.firebase.google.com](https://console.firebase.google.com)  
2. **Create a new project** → Enable **Phone Authentication**
3. Add an **Android app** → Download `google-services.json` → Place in `user_app/android/app/`  
   *(Also add Firebase to `vehicle_app` for push notifications)*
4. **Project Settings → Service Accounts → Generate New Private Key**  
   → Save as `backend/firebase-service-account.json`

---

### Step 2 — MongoDB Atlas Setup

1. Go to [cloud.mongodb.com](https://cloud.mongodb.com) → Create free cluster
2. **Database Access** → Add a user with read/write permissions
3. **Network Access** → Allow all IPs `0.0.0.0/0` (for dev)
4. **Connect → Connect your app** → Copy the connection string
5. Paste it into `backend/.env` replacing `MONGODB_URI`

---

### Step 3 — Mapbox Token

1. Go to [mapbox.com](https://mapbox.com) → Sign up → **Account → Tokens**
2. Copy your **Default Public Token**
3. Replace `pk.YOUR_MAPBOX_ACCESS_TOKEN_HERE` in:
   - `vehicle_app/lib/services/mapbox_service.dart`
   - `vehicle_app/lib/screens/map_nav_screen.dart`
   - `station_dashboard_app/lib/widgets/map_view.dart` *(if using Mapbox map there)*

---

### Step 4 — Backend

```powershell
cd backend
npm install
# Edit .env with your MongoDB URI
npm run dev
```

**Seed the database** (creates 4 stations + 8 vehicles):
```powershell
curl -X POST http://localhost:3000/api/seed
```

This returns all credentials. Sample output:
```json
{
  "success": true,
  "message": "🌱 Database seeded successfully",
  "stations": [{"username": "Pala", "password": "Pala123"}, ...],
  "vehicleCredentials": [{"username": "kl-01-fr-001", "password": "vehicle123"}, ...]
}
```

---

### Step 5 — Flutter Apps

For each app (`user_app`, `station_dashboard_app`, `vehicle_app`):

```powershell
cd user_app        # or station_dashboard_app / vehicle_app
flutter pub get
flutter run
```

> **Network config**: By default apps use `http://10.0.2.2:3000` (Android emulator).  
> For a **physical device**, replace with your machine's IP:  
> `http://192.168.x.x:3000` in each app's `lib/services/api_service.dart`

---

## 🔑 Test Credentials (after seeding)

| App | Username | Password |
|-----|----------|----------|
| Station Dashboard | `LocationName` (e.g. `Pala`, `ErnakulamClubRoad`) | First 4 letters + `123` (e.g. `Pala123`, `Erna123`) |
| Vehicle App | Vehicle Reg No (e.g. `kl-01-fr-001`) | `vehicle123` |
| Vehicle App | Vehicle Reg No (e.g. `kl-01-fr-002`) | `vehicle123` |
| User App | Any phone number | Dev Login Bypass |

---

## 🔄 System Flow

```
1. Citizen opens User App → presses EMERGENCY button
2. 5-second countdown (swipe left to cancel)
3. GPS captured → POST /api/send-alert
4. Backend runs Haversine → finds nearest station
5. incident created → Socket.IO emits to station room
6. Station Dashboard receives alert with SOUND 🔔
7. Dashboard operator selects vehicle → POST /api/assign-vehicle
8. Vehicle App receives Socket.IO event → shows mission
9. Driver taps "On The Way" → "Reached" → "Resolved"
10. Each status update syncs to dashboard in real time
```

---

## 🌐 API Reference

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| POST | `/api/auth/verify-token` | None | Firebase token → JWT |
| POST | `/api/auth/station-login` | None | Station login |
| POST | `/api/auth/vehicle-login` | None | Vehicle login |
| POST | `/api/send-alert` | User JWT | Send emergency alert |
| GET | `/api/incidents/:stationId` | Station JWT | Get station incidents |
| GET | `/api/incidents/detail/:id` | JWT | Get incident details |
| POST | `/api/assign-vehicle` | Station JWT | Assign vehicle |
| POST | `/api/update-status` | Vehicle JWT | Update incident status |
| GET | `/api/vehicles/:stationId` | Station JWT | List vehicles |
| PUT | `/api/vehicles/:id/password` | Station JWT | Reset vehicle password |
| GET | `/api/vehicle/active-mission` | Vehicle JWT | Get active mission |
| POST | `/api/seed` | None | **DEV ONLY** — seed DB |

---

## 📡 Socket.IO Events

| Event | Direction | Payload |
|-------|-----------|---------|
| `join-station` | Client→Server | `{ stationId }` |
| `join-vehicle` | Client→Server | `{ vehicleId }` |
| `new-incident` | Server→Station | `{ incident }` |
| `vehicle-assigned` | Server→Vehicle | `{ incident }` |
| `status-updated` | Server→Station | `{ incidentId, status }` |
| `password-changed` | Server→Vehicle | `{ message }` |

---

## 🚀 Deployment Checklist

- [ ] Remove `/api/seed` route (or protect with admin key)
- [ ] Set `NODE_ENV=production`
- [ ] Use HTTPS (reverse proxy with Nginx + SSL)
- [ ] Lock CORS to specific domains
- [ ] Add rate limiting (express-rate-limit)
- [ ] Move Mapbox token to env variable (not hardcoded in Flutter)
- [ ] Replace MongoDB `0.0.0.0/0` with specific IPs
- [ ] Add Firebase App Check

---

## 🛠️ Tech Stack

| Layer | Technology |
|-------|-----------|
| Backend | Node.js, Express, Mongoose |
| Database | MongoDB Atlas |
| Auth (citizen) | Firebase Phone OTP |
| Auth (station/vehicle) | JWT + bcrypt |
| Real-time | Socket.IO |
| Maps | Mapbox GL + Directions API |
| State Management | Provider (station app) |
| Apps | Flutter 3.x |
