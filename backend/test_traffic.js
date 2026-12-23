
const path = require('path');

require('dotenv').config({
  path: path.join(__dirname, '.env'),
});

// ======================================================
// KONFIGURASI TOMTOM
// ======================================================

const API_KEY = process.env.TOMTOM_API_KEY?.trim();

// Wilayah pemantauan awal:
// Padang, Pariaman, Tiku, dan Lubuk Basung.

const BBOX = '99.80,-1.10,100.50,-0.15';

// ======================================================
// KATEGORI INSIDEN LALU LINTAS
// ======================================================

const categories = {
  0: 'Kondisi tidak diketahui',
  1: 'Kecelakaan lalu lintas',
  2: 'Kabut',
  3: 'Kondisi jalan berbahaya',
  4: 'Hujan',
  5: 'Jalan licin',
  6: 'Kemacetan',
  7: 'Penutupan lajur',
  8: 'Penutupan jalan',
  9: 'Perbaikan jalan',
  10: 'Angin kencang',
  11: 'Banjir',
  14: 'Kendaraan mogok',
};

// ======================================================
// TEST TRAFFIC INCIDENTS API
// ======================================================

async function testTrafficIncidents() {
  console.log('');
  console.log('======================================');
  console.log(' TRANEXGO - TRAFFIC INCIDENTS TEST');
  console.log('======================================');

  const url = new URL(
    'https://api.tomtom.com/traffic/services/5/incidentDetails'
  );

  url.searchParams.set('key', API_KEY);
  url.searchParams.set('bbox', BBOX);

  url.searchParams.set(
    'fields',
    '{incidents{type,geometry{type,coordinates},properties{id,iconCategory,magnitudeOfDelay,events{description,code},startTime,endTime,from,to,length,delay}}}'
  );

  url.searchParams.set('language', 'en-GB');

  url.searchParams.set(
    'timeValidityFilter',
    'present'
  );

  const response = await fetch(url, {
    signal: AbortSignal.timeout(20000),
  });

  if (!response.ok) {
    throw new Error(
      `Traffic Incidents API HTTP ${response.status}`
    );
  }

  const data = await response.json();

  if (!Array.isArray(data.incidents)) {
    throw new Error('Format respons TomTom tidak valid.');
  }

  const incidents = data.incidents;

  console.log('TRAFFIC INCIDENTS API CONNECTED');
  console.log('Wilayah: Sumatera Barat');
  console.log('Jumlah insiden:', incidents.length);

  if (incidents.length === 0) {
    console.log('');
    console.log(
      'Tidak ada insiden yang dikembalikan API.'
    );

    console.log(
      'Hal ini tidak berarti seluruh jalan pasti lancar.'
    );

    return;
  }

  for (let i = 0; i < incidents.length; i++) {
    const incident = incidents[i];

    const p = incident.properties || {};

    const category =
      categories[p.iconCategory] ||
      'Gangguan lalu lintas';

    const delayMinutes =
      typeof p.delay === 'number'
        ? Math.round(p.delay / 60)
        : null;

    console.log('');
    console.log('--------------------------------------');
    console.log(`INSIDEN ${i + 1}`);
    console.log('--------------------------------------');

    console.log('ID:', p.id || '-');

    console.log('Kategori:', category);

    console.log('Dari:', p.from || '-');

    console.log('Menuju:', p.to || '-');

    console.log(
      'Deskripsi:',
      p.events?.map(e => e.description)
        .filter(Boolean)
        .join(', ') || '-'
    );

    console.log(
      'Keterlambatan:',
      delayMinutes === null
        ? 'Tidak tersedia'
        : `${delayMinutes} menit`
    );

    console.log(
      'Panjang gangguan:',
      typeof p.length === 'number'
        ? `${(p.length / 1000).toFixed(2)} km`
        : 'Tidak tersedia'
    );

    console.log(
      'Waktu mulai:',
      p.startTime || '-'
    );

    console.log(
      'Waktu selesai:',
      p.endTime || '-'
    );
  }
}

// ======================================================
// TEST TRAFFIC FLOW API
// ======================================================

async function testTrafficFlow() {
  console.log('');
  console.log('======================================');
  console.log(' TRANEXGO - TRAFFIC FLOW TEST');
  console.log('======================================');

  // Koordinat perkiraan titik pengujian.
  // Format: latitude,longitude.
  // Belum merupakan koordinat halte resmi.

  const locations = [
    {
      name: 'Padang',
      point: '-0.9471,100.4172',
    },
    {
      name: 'Pariaman',
      point: '-0.6260,100.1190',
    },
    {
      name: 'Tiku',
      point: '-0.3970,99.9400',
    },
    {
      name: 'Lubuk Basung',
      point: '-0.3200,100.0500',
    },
  ];

  let successCount = 0;

  for (const location of locations) {
    try {
      const url = new URL(
        'https://api.tomtom.com/traffic/services/4/flowSegmentData/absolute/10/json'
      );

      url.searchParams.set('key', API_KEY);

      url.searchParams.set(
        'point',
        location.point
      );

      url.searchParams.set('unit', 'KMPH');

      const response = await fetch(url, {
        signal: AbortSignal.timeout(20000),
      });

      if (!response.ok) {
        throw new Error(
          `HTTP ${response.status}`
        );
      }

      const data = await response.json();

      const flow = data.flowSegmentData;

      if (!flow) {
        console.log(
          `${location.name}: Data tidak tersedia.`
        );

        continue;
      }

      const currentSpeed = flow.currentSpeed;

      const freeFlowSpeed = flow.freeFlowSpeed;

      const currentTravelTime =
        flow.currentTravelTime;

      const freeFlowTravelTime =
        flow.freeFlowTravelTime;

      const confidence = flow.confidence;

      const validSpeed =
        Number.isFinite(currentSpeed) &&
        Number.isFinite(freeFlowSpeed) &&
        currentSpeed >= 0 &&
        freeFlowSpeed > 0;

      const ratio = validSpeed
        ? currentSpeed / freeFlowSpeed
        : null;

      let condition = 'Data tidak cukup';

      if (flow.roadClosure === true) {
        condition = 'Jalan ditutup';
      } else if (ratio !== null) {
        if (ratio >= 0.80) {
          condition = 'Lancar';
        } else if (ratio >= 0.50) {
          condition = 'Padat';
        } else {
          condition = 'Macet';
        }
      }

      const delay =
        Number.isFinite(currentTravelTime) &&
        Number.isFinite(freeFlowTravelTime)
          ? Math.max(
              0,
              currentTravelTime - freeFlowTravelTime
            )
          : null;

      console.log('');
      console.log('--------------------------------------');
      console.log('LOKASI:', location.name);
      console.log('--------------------------------------');

      console.log(
        'Kecepatan saat ini:',
        Number.isFinite(currentSpeed)
          ? `${currentSpeed} km/jam`
          : '-'
      );

      console.log(
        'Kecepatan normal:',
        Number.isFinite(freeFlowSpeed)
          ? `${freeFlowSpeed} km/jam`
          : '-'
      );

      console.log(
        'Keterlambatan segmen:',
        delay === null ? '-' : `${delay} detik`
      );

      console.log(
        'Confidence:',
        Number.isFinite(confidence)
          ? `${(confidence * 100).toFixed(1)}%`
          : '-'
      );

      console.log(
        'Kondisi jalan:',
        condition
      );

      console.log(
        'Jalan ditutup:',
        flow.roadClosure === true
          ? 'Ya'
          : flow.roadClosure === false
            ? 'Tidak'
            : 'Tidak diketahui'
      );

      successCount++;

    } catch (error) {
      console.log('');

      console.error(
        `${location.name}: Gagal mengambil data.`
      );

      console.error('Error:', error.message);
    }
  }

  console.log('');
  console.log(
    `Titik dengan respons data: ${successCount}/${locations.length}`
  );

  return successCount;
}

// ======================================================
// MENJALANKAN PENGUJIAN
// ======================================================

async function main() {
  console.log('');
  console.log('======================================');
  console.log('       TRANEXGO TRAFFIC API');
  console.log('======================================');

  if (
    !API_KEY ||
    API_KEY === 'MASUKKAN_API_KEY_ANDA'
  ) {
    console.error(
      'TOMTOM_API_KEY belum diisi pada file .env'
    );

    process.exitCode = 1;
    return;
  }

  console.log('API Key tersedia.');

  console.log(
    'Waktu pengujian:',
    new Date().toLocaleString('id-ID', {
      timeZone: 'Asia/Jakarta',
    }),
    'WIB'
  );

  let incidentsSuccess = false;
  let flowSuccess = 0;

  try {
    await testTrafficIncidents();
    incidentsSuccess = true;
  } catch (error) {
    console.error('');
    console.error(
      'Traffic Incidents gagal:',
      error.message
    );
  }

  try {
    flowSuccess = await testTrafficFlow();
  } catch (error) {
    console.error('');
    console.error(
      'Traffic Flow gagal:',
      error.message
    );
  }

  console.log('');
  console.log('======================================');
  console.log(' HASIL PENGUJIAN');
  console.log('======================================');

  console.log(
    'Traffic Incidents:',
    incidentsSuccess ? 'CONNECTED' : 'FAILED'
  );

  console.log(
    'Traffic Flow:',
    flowSuccess > 0
      ? `CONNECTED (${flowSuccess}/4 titik)`
      : 'FAILED'
  );

  if (!incidentsSuccess || flowSuccess === 0) {
    process.exitCode = 1;
  }

  console.log('======================================');
}

main();
