const fs = require('fs');
const https = require('https');

const stationNames = [
  "Thiruvananthapuram", "Chacka", "Vizhinjam", "Parassala", "Neyyattinkara", "Kattakada", "Nedumangad", "Attingal", "Varkala", "Poovar", "Vithura", "Venjaramoodu", "Kallambalam", "Kazhakoottam",
  "Kadappakada", "Chamakada", "Paravoor", "Kundara", "Punaloor", "Kadakkal", "Sasthamkotta", "Karunagappally", "Kottarakkara", "Pathanapuram", "Chavara",
  "Kottayam", "Kanjirappally", "Pala", "Kaduthuruthy", "Pampady", "Changanaserry", "Erattupetta", "Vaikkom",
  "Pathanamthitta", "Thiruvalla", "Adoor", "Ranni", "Seethathode", "Konni",
  "Alappuzha", "Kayamkulam", "Mavelikkara", "Haripad", "Chengannur", "Cherthala", "Thakazhi", "Aroor",
  "Ernakulam Club Road", "Mattancherry", "Thrikkakara", "Thrippunithura", "Piravam", "Angamali", "North Paravoor", "Aluva", "Koothattukulam", "Muvattupuzha", "Kalloorkad", "Perumbavoor", "Pattimattom", "Eloor", "Kothamangalam", "Mulanthuruthy", "Vypin",
  "Idukki", "Kattapana", "Munnar", "Thodupuzha", "Peerumede", "Moolamattom", "Adimali", "Nedumkandam",
  "Thrissur", "Chalakkudy", "Irinjalakkuda", "Mala", "Kodungalloor", "Kunnamkulam", "Wadakkanchery", "Puthukkad", "Nattika", "Guruvayoor",
  "Palakkad", "Kanjikode", "Mannarkkad", "Chittur", "Alathur", "Shornur", "Kollamkode", "Kongad", "Pattambi", "Vadakkancheri",
  "Malappuram", "Perinthalmanna", "Manjeri", "Nilambur", "Tirur", "Ponnani", "Kondotty", "Thiruvali",
  "Meenchanda", "Kozhikode Beach", "Vellimadukunnu", "Perambra", "Nadapuram", "Vadakara", "Mukkom", "Narikuni", "Koilandy",
  "Kalpetta", "Sultan Bathery", "Mananthavady",
  "Iritty", "Mattannur", "Koothuparambu", "Thalasserry", "Thaliparambu", "Peravoor", "Payyannur", "Peringom", "Panoor",
  "Kasaragod", "Kanhangad", "Uppala", "Nileshwaram", "Kuttikol"
];

function delay(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

async function geocode(name) {
  return new Promise((resolve) => {
    // Add "Kerala Fire Station" to get better results
    let query = `${name} Kerala`;
    if (name === "Ernakulam Club Road") query = "Club Road Ernakulam Kerala";
    if (name === "Kozhikode Beach") query = "Beach Kozhikode Kerala";

    const url = `https://nominatim.openstreetmap.org/search?q=${encodeURIComponent(query)}&format=json&limit=1`;

    https.get(url, {
      headers: { 'User-Agent': 'NodeJS Geocoding Script (Test)' }
    }, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        try {
          const results = JSON.parse(data);
          if (results.length > 0) {
            resolve({ lat: parseFloat(results[0].lat), lon: parseFloat(results[0].lon) });
          } else {
            // fallback: just geocode "Kerala" to get something valid inside the state if specific town fails
            console.log(`Failed to find: ${name}, returning default center`);
            resolve({ lat: 10.8505, lon: 76.2711 }); // center of kerala
          }
        } catch (e) {
          console.log(`Parse error for ${name}`, e);
          resolve({ lat: 10.8505, lon: 76.2711 });
        }
      });
    }).on('error', (e) => {
      console.log(`Req error for ${name}`, e.message);
      resolve({ lat: 10.8505, lon: 76.2711 });
    });
  });
}

async function run() {
  const finalData = [];
  for (let i = 0; i < stationNames.length; i++) {
    const name = stationNames[i];
    console.log(`Geocoding ${i + 1}/${stationNames.length}: ${name}...`);
    const coords = await geocode(name);

    finalData.push({
      name: name,
      lat: coords.lat,
      lng: coords.lon
    });

    // Respect Nominatim rate limit (1 req/sec)
    await delay(1000);
  }

  fs.writeFileSync('geocoded_stations.json', JSON.stringify(finalData, null, 2));
  console.log('Done! Saved to geocoded_stations.json');
}

run();
