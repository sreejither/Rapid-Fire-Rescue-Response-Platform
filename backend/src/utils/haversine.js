/**
 * Haversine Formula
 * Calculates the great-circle distance between two points on Earth.
 * @param {number} lat1 - Latitude of point 1 (degrees)
 * @param {number} lon1 - Longitude of point 1 (degrees)
 * @param {number} lat2 - Latitude of point 2 (degrees)
 * @param {number} lon2 - Longitude of point 2 (degrees)
 * @returns {number} Distance in kilometers
 */
function haversine(lat1, lon1, lat2, lon2) {
  const R = 6371; // Earth's radius in km

  const toRad = (deg) => (deg * Math.PI) / 180;

  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);

  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) *
      Math.cos(toRad(lat2)) *
      Math.sin(dLon / 2) *
      Math.sin(dLon / 2);

  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return R * c; // Distance in km
}

/**
 * Find the nearest fire station to a given location.
 * @param {number} userLat - User's latitude
 * @param {number} userLon - User's longitude
 * @param {Array} stations - Array of FireStation documents
 * @returns {{ station: Object, distanceKm: number } | null}
 */
function findNearestStation(userLat, userLon, stations) {
  if (!stations || stations.length === 0) return null;

  let nearest = null;
  let minDistance = Infinity;

  for (const station of stations) {
    const dist = haversine(userLat, userLon, station.latitude, station.longitude);
    if (dist < minDistance) {
      minDistance = dist;
      nearest = station;
    }
  }

  return { station: nearest, distanceKm: minDistance.toFixed(2) };
}

module.exports = { haversine, findNearestStation };
