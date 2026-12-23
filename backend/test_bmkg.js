
const path = require('path');

require('dotenv').config({
  path: path.join(__dirname, '.env'),
});

// ======================================================
// 1. KONFIGURASI API BMKG
// ======================================================

const FORECAST_URL =
  process.env.BMKG_FORECAST_URL ||
  'https://www.bmkg.go.id/publik/cuaca';

const ALERT_URL =
  process.env.BMKG_ALERT_URL ||
  'https://www.bmkg.go.id/alerts/nowcast/id';

// ======================================================
// 2. WILAYAH PEMANTAUAN TRANEXGO
// ======================================================

const locations = [
  {
    name: 'Padang',
    area: 'Air Tawar Barat',
    code: '13.71.04.1002',
  },
  {
    name: 'Pariaman',
    area: 'Pasir',
    code: '13.77.01.1004',
  },
  {
    name: 'Tiku',
    area: 'Tiku Selatan',
    code: '13.06.01.2001',
  },
  {
    name: 'Lubuk Basung',
    area: 'Lubuk Basung',
    code: '13.06.02.2001',
  },
];

// ======================================================
// 3. FORMAT WAKTU WIB
// ======================================================

function formatTime(value) {
  const date = new Date(value);

  if (Number.isNaN(date.getTime())) {
    return '-';
  }

  return date.toLocaleString('id-ID', {
    timeZone: 'Asia/Jakarta',
  }) + ' WIB';
}

function parseUtc(value) {
  if (!value) return NaN;

  let text = String(value)
    .trim()
    .replace(' ', 'T');

  if (!/(Z|[+-]\d{2}:?\d{2})$/i.test(text)) {
    text += 'Z';
  }

  return Date.parse(text);
}

// ======================================================
// 4. KLASIFIKASI CUACA TRANEXGO
// ======================================================

function classifyWeather(weather) {
  const code = Number(weather.weather);

  if ([17, 65, 95, 96, 99].includes(code)) {
    return {
      severity: 'warning',
      status: 'Perlu perhatian',
      message:
        'Prakiraan hujan lebat atau petir. ' +
        'Waspadai kemungkinan gangguan perjalanan.',
    };
  }

  if ([60, 61, 63].includes(code)) {
    return {
      severity: 'info',
      status: 'Potensi hujan',
      message:
        'Diprakirakan turun hujan. ' +
        'Berhati-hati selama perjalanan.',
    };
  }

  if ([10, 45].includes(code)) {
    return {
      severity: 'warning',
      status: 'Potensi jarak pandang terbatas',
      message:
        'Waspadai kondisi jarak pandang ' +
        'selama perjalanan.',
    };
  }

  if ([0, 1, 2, 3, 4].includes(code)) {
    return {
      severity: 'normal',
      status: 'Tidak ada indikasi cuaca buruk',
      message:
        'Prakiraan tidak menunjukkan hujan ' +
        'atau petir pada waktu ini.',
    };
  }

  return {
    severity: 'unknown',
    status: 'Belum diketahui',
    message: 'Kondisi cuaca perlu diperiksa.',
  };
}

// ======================================================
// 5. MENGAMBIL DATA PRAKIRAAN CUACA
// ======================================================

async function getWeather(location) {
  const url =
    FORECAST_URL.replace(/\/$/, '') +
    '/' +
    encodeURIComponent(location.code);

  const response = await fetch(url, {
    headers: {
      Accept: 'application/json',
    },

    signal: AbortSignal.timeout(20000),
  });

  if (!response.ok) {
    throw new Error(
      `BMKG HTTP ${response.status}`
    );
  }

  const data = await response.json();

  if (!Array.isArray(data.data)) {
    throw new Error(
      'Format respons BMKG tidak valid.'
    );
  }

  // Menggabungkan prakiraan beberapa hari.

  const forecasts = data.data
    .flatMap(item => item.cuaca || [])
    .flat(Infinity)
    .filter(item =>
      item &&
      typeof item === 'object' &&
      item.utc_datetime
    )
    .map(item => ({
      ...item,
      forecastTimestamp:
        parseUtc(item.utc_datetime),
    }))
    .filter(item =>
      Number.isFinite(item.forecastTimestamp)
    )
    .sort(
      (a, b) =>
        a.forecastTimestamp -
        b.forecastTimestamp
    );

  if (forecasts.length === 0) {
    throw new Error(
      'Data prakiraan cuaca tidak tersedia.'
    );
  }

  // Mengambil prakiraan terdekat dengan waktu sekarang.

  const now = Date.now();

  const current =
    [...forecasts].reverse().find(
      item => item.forecastTimestamp <= now
    ) || forecasts[0];

  const age =
    now - current.forecastTimestamp;

  if (age > 3 * 60 * 60 * 1000) {
    throw new Error(
      'Data prakiraan terdekat sudah terlalu lama.'
    );
  }

  return {
    name: location.name,
    area: data.lokasi?.desa || location.area,
    district: data.lokasi?.kecamatan || '-',
    city: data.lokasi?.kotkab || '-',
    province: data.lokasi?.provinsi || '-',
    code: location.code,

    current,
    forecasts,

    classification:
      classifyWeather(current),
  };
}

// ======================================================
// 6. MENAMPILKAN HASIL PRAKIRAAN CUACA
// ======================================================

async function testWeather() {
  console.log('');
  console.log('======================================');
  console.log(' TRANEXGO - BMKG WEATHER TEST');
  console.log('======================================');

  let successCount = 0;

  for (const location of locations) {
    console.log('');
    console.log('--------------------------------------');
    console.log('LOKASI:', location.name);
    console.log('--------------------------------------');

    try {
      const result = await getWeather(location);

      const weather = result.current;
      const status = result.classification;

      console.log(
        'Kode wilayah:',
        result.code
      );

      console.log(
        'Desa/Kelurahan:',
        result.area
      );

      console.log(
        'Kecamatan:',
        result.district
      );

      console.log(
        'Kabupaten/Kota:',
        result.city
      );

      console.log(
        'Provinsi:',
        result.province
      );

      console.log(
        'Waktu prakiraan:',
        formatTime(weather.forecastTimestamp)
      );

      console.log(
        'Data diproduksi:',
        formatTime(parseUtc(weather.analysis_date))
      );

      console.log(
        'Cuaca:',
        weather.weather_desc || '-'
      );

      console.log(
        'Suhu:',
        weather.t ?? '-',
        '°C'
      );

      console.log(
        'Kelembapan:',
        weather.hu ?? '-',
        '%'
      );

      console.log(
        'Kecepatan angin:',
        weather.ws ?? '-',
        'km/jam'
      );

      console.log(
        'Arah angin:',
        weather.wd || '-'
      );

      console.log(
        'Jarak pandang:',
        weather.vs_text || '-'
      );

      console.log(
        'Status:',
        status.status
      );

      console.log(
        'Informasi:',
        status.message
      );

      console.log('Sumber: BMKG');

      // ================================================
      // PRAKIRAAN 12 JAM KE DEPAN
      // ================================================

      console.log('');
      console.log('Prakiraan 12 jam ke depan:');

      const now = Date.now();
      const until = now + 12 * 60 * 60 * 1000;

      const upcoming = result.forecasts.filter(
        item =>
          item.forecastTimestamp > now &&
          item.forecastTimestamp <= until
      );

      if (upcoming.length === 0) {
        console.log(
          'Belum ada data prakiraan lanjutan.'
        );
      }

      for (const item of upcoming) {
        console.log(
          '- ' +
          formatTime(item.forecastTimestamp) +
          ' | ' +
          (item.weather_desc || '-') +
          ' | ' +
          (item.t ?? '-') +
          '°C'
        );
      }

      successCount++;

      console.log('');
      console.log('BMKG CONNECTED');

    } catch (error) {
      console.error(
        'BMKG FAILED:',
        error.message
      );
    }
  }

  return successCount;
}

// ======================================================
// 7. TEST API PERINGATAN DINI BMKG
// ======================================================

async function testAlerts() {
  console.log('');
  console.log('======================================');
  console.log(' BMKG - EARLY WARNING TEST');
  console.log('======================================');

  try {
    const response = await fetch(ALERT_URL, {
      headers: {
        Accept:
          'application/rss+xml, application/xml, text/xml',
      },

      signal: AbortSignal.timeout(20000),
    });

    if (!response.ok) {
      throw new Error(
        `BMKG Alert HTTP ${response.status}`
      );
    }

    const xml = await response.text();

    if (!/<rss\b/i.test(xml)) {
      throw new Error(
        'Respons bukan RSS BMKG yang valid.'
      );
    }

    console.log('BMKG ALERT API CONNECTED');

    // Pemeriksaan awal judul item RSS.
    // Untuk produksi, gunakan XML parser
    // dan baca detail CAP setiap peringatan.

    const items = [
      ...xml.matchAll(
        /<item\b[^>]*>([\s\S]*?)<\/item>/gi
      ),
    ];

    const related = items.filter(item => {
      const title =
        item[1].match(
          /<title\b[^>]*>([\s\S]*?)<\/title>/i
        )?.[1] || '';

      return /sumatera barat|sumatra barat/i
        .test(title);
    });

    console.log(
      'Jumlah item RSS nasional:',
      items.length
    );

    console.log(
      'Item terkait Sumatera Barat:',
      related.length
    );

    if (related.length === 0) {
      console.log(
        'Tidak ditemukan item Sumatera Barat ' +
        'pada RSS saat pengujian.'
      );
    } else {
      for (const item of related) {
        const title =
          item[1].match(
            /<title\b[^>]*>([\s\S]*?)<\/title>/i
          )?.[1] || '-';

        const link =
          item[1].match(
            /<link\b[^>]*>([\s\S]*?)<\/link>/i
          )?.[1] || '-';

        console.log('');
        console.log('Judul:', title);
        console.log('Detail CAP:', link);
      }
    }

    console.log(
      'Catatan: detail kecamatan dan masa ' +
      'berlaku belum diperiksa pada tes ini.'
    );

    return true;

  } catch (error) {
    console.error(
      'BMKG ALERT FAILED:',
      error.message
    );

    return false;
  }
}

// ======================================================
// 8. MAIN PROGRAM
// ======================================================

async function main() {
  console.log('');
  console.log('======================================');
  console.log('       TRANEXGO BMKG API TEST');
  console.log('======================================');

  console.log(
    'Waktu pengujian:',
    formatTime(new Date())
  );

  console.log('API Key: Tidak diperlukan');

  const weatherSuccess =
    await testWeather();

  const alertSuccess =
    await testAlerts();

  console.log('');
  console.log('======================================');
  console.log(' HASIL PENGUJIAN API BMKG');
  console.log('======================================');

  console.log(
    'Prakiraan Cuaca:',
    weatherSuccess > 0
      ? `CONNECTED (${weatherSuccess}/4 lokasi)`
      : 'FAILED'
  );

  console.log(
    'Peringatan Dini:',
    alertSuccess
      ? 'CONNECTED'
      : 'FAILED'
  );

  console.log(
    'Sumber data: BMKG'
  );

  console.log('======================================');

  if (
    weatherSuccess !== locations.length ||
    !alertSuccess
  ) {
    process.exitCode = 1;
  }
}

main().catch(error => {
  console.error(
    'Pengujian gagal:',
    error.message
  );

  process.exitCode = 1;
});
