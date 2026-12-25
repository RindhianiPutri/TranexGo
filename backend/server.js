
const path = require('path');

require('dotenv').config({
  path: path.join(__dirname, '.env'),
});

const express = require('express');
const cors = require('cors');
const { rateLimit } = require('express-rate-limit');

const {
  initializeApp,
  cert,
} = require('firebase-admin/app');

const {
  getFirestore,
  FieldValue,
  FieldPath,
} = require('firebase-admin/firestore');

const {
  getAuth,
} = require('firebase-admin/auth');

const midtrans = require('midtrans-client');
const nodemailer = require('nodemailer');
const crypto = require('crypto');

const {
  createTicketQr,
  createTicketPdf,
  createEmailHtml,
} = require('./ticket_templates');

const app = express();

// ======================================================
// 1. KONFIGURASI ENVIRONMENT
// ======================================================

const projectId = 'tranex-lbe';
const env = process.env;

const SEAT_CAPACITY = 18;
const SERVICE_FEE = 2000;

if (env.MIDTRANS_IS_PRODUCTION?.trim() !== 'false') {
  throw new Error(
    'MIDTRANS_IS_PRODUCTION wajib bernilai false.'
  );
}

if (!env.MIDTRANS_SERVER_KEY?.trim()) {
  throw new Error(
    'MIDTRANS_SERVER_KEY belum diisi.'
  );
}

if (!env.MIDTRANS_CLIENT_KEY?.trim()) {
  throw new Error(
    'MIDTRANS_CLIENT_KEY belum diisi.'
  );
}

// ======================================================
// 2. KONFIGURASI FIREBASE ADMIN SDK
// ======================================================

// Railway menggunakan Environment Variables.
// Lokal dapat menggunakan serviceAccountKey.json.

let credential;

try {
  credential = env.FIREBASE_SERVICE_ACCOUNT_JSON?.trim()
    ? JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON)
    : require(path.join(__dirname, 'serviceAccountKey.json'));
} catch {
  throw new Error(
    'Kredensial Firebase belum valid. Isi FIREBASE_SERVICE_ACCOUNT_JSON di Railway atau file lokal serviceAccountKey.json.'
  );
}

if (!credential.client_email || !credential.private_key) {
  throw new Error('Kredensial Firebase tidak lengkap.');
}

if (credential.project_id !== projectId) {
  throw new Error('Service account bukan project tranex-lbe.');
}

initializeApp({
  credential: cert(credential),
  projectId: projectId,
});

const db = getFirestore();

const stamp = () => FieldValue.serverTimestamp();

// ======================================================
// 3. KONFIGURASI MIDTRANS SANDBOX
// ======================================================

const opts = {
  isProduction: false,
  serverKey: env.MIDTRANS_SERVER_KEY.trim(),
  clientKey: env.MIDTRANS_CLIENT_KEY.trim(),
};

const snap = new midtrans.Snap(opts);
const core = new midtrans.CoreApi(opts);

// ======================================================
// 4. KONFIGURASI EMAIL
// BREVO HTTPS UNTUK RAILWAY
// SMTP GMAIL UNTUK LOKAL
// ======================================================

const emailProvider = (
  env.EMAIL_PROVIDER ||
  (
    env.RAILWAY_ENVIRONMENT ||
    env.RAILWAY_ENVIRONMENT_ID
      ? 'brevo'
      : 'smtp'
  )
).trim().toLowerCase();

if (
  !['brevo', 'smtp', 'disabled'].includes(emailProvider)
) {
  throw new Error(
    'EMAIL_PROVIDER harus brevo, smtp, atau disabled.'
  );
}

const senderEmail = (
  env.EMAIL_SENDER_ADDRESS || ''
).trim();

const brevoReady =
  emailProvider === 'brevo' &&
  Boolean(
    env.BREVO_API_KEY?.trim() &&
    senderEmail
  );

const smtpReady =
  emailProvider === 'smtp' &&
  Boolean(
    env.SMTP_EMAIL?.trim() &&
    env.SMTP_PASSWORD?.trim()
  );

const mail = smtpReady
  ? nodemailer.createTransport({
      service: 'gmail',
      auth: {
        user: env.SMTP_EMAIL.trim(),
        pass: env.SMTP_PASSWORD.replace(/\s/g, ''),
      },
      connectionTimeout: 15000,
      socketTimeout: 30000,
    })
  : null;

const emailReady = () =>
  Boolean(brevoReady || mail);

// ======================================================
// HELPER PENGIRIMAN EMAIL E-TIKET
// ======================================================

async function sendTicketEmail({
  ticket,
  recipient,
  name,
  qr,
  pdf,
}) {
  const subject =
    '[SANDBOX] E-Tiket TranexGo - ' +
    ticket.bookingCode;

  const text =
    'Booking ' +
    ticket.bookingCode +
    ' dikonfirmasi otomatis. ' +
    'Mode Sandbox, bukan tiket sah. ' +
    'PDF dan QR terlampir.';

  const html = createEmailHtml(ticket);

  const qrName =
    ticket.bookingCode + '-QR.png';

  const pdfName =
    'E-Tiket-' +
    ticket.bookingCode +
    '.pdf';

  // BREVO HTTPS API

  if (brevoReady) {
    const htmlContent = html.replace(
      /<img\b[^>]*src="cid:tranex-qr"[^>]*>/gi,
      '<p>QR Code tersedia sebagai lampiran PNG dan PDF e-tiket.</p>'
    );

    const response = await fetch(
      'https://api.brevo.com/v3/smtp/email',
      {
        method: 'POST',
        redirect: 'error',

        headers: {
          'api-key': env.BREVO_API_KEY.trim(),
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },

        signal: AbortSignal.timeout(20000),

        body: JSON.stringify({
          sender: {
            name:
              env.EMAIL_SENDER_NAME ||
              'TranexGo',
            email: senderEmail,
          },

          to: [
            {
              email: recipient,
              name,
            },
          ],

          subject,

          htmlContent,

          textContent: text,

          attachment: [
            {
              name: qrName,
              content: qr.toString('base64'),
            },
            {
              name: pdfName,
              content: pdf.toString('base64'),
            },
          ],
        }),
      }
    );

    if (!response.ok) {
      throw new Error(
        'Brevo HTTP ' + response.status
      );
    }

    const result = await response.json();

    if (!result.messageId) {
      throw new Error(
        'Brevo tidak mengembalikan messageId.'
      );
    }

    return {
      messageId: result.messageId,
    };
  }

  // SMTP LOKAL

  if (!mail) {
    throw new Error(
      'Layanan email belum dikonfigurasi.'
    );
  }

  const info = await mail.sendMail({
    from: {
      name: 'TranexGo',
      address: env.SMTP_EMAIL.trim(),
    },

    to: {
      address: recipient,
      name,
    },

    subject,
    text,
    html,

    attachments: [
      {
        filename: 'qr.png',
        content: qr,
        cid: 'tranex-qr',
      },
      {
        filename: qrName,
        content: qr,
      },
      {
        filename: pdfName,
        content: pdf,
      },
    ],
  });

  if (
    !info.accepted?.some(
      (address) =>
        String(address).toLowerCase() ===
        recipient.toLowerCase()
    )
  ) {
    throw new Error('SMTP rejected');
  }

  return info;
}

// ======================================================
// 5. MIDDLEWARE
// ======================================================

app.disable('x-powered-by');

if (
  env.RAILWAY_ENVIRONMENT_ID ||
  env.RAILWAY_ENVIRONMENT
) {
  app.set('trust proxy', 1);
}

const allowedOrigins = new Set([
  'https://tranex-lbe.web.app',
  'https://tranex-lbe.firebaseapp.com',

  ...(env.CORS_ORIGINS || '')
    .split(',')
    .map((value) => value.trim())
    .filter(Boolean),
]);

app.use(
  cors({
    origin: (origin, callback) => {
      const allowed =
        !origin ||
        allowedOrigins.has(origin) ||
        /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/
          .test(origin);

      callback(null, allowed);
    },

    allowedHeaders: [
      'Authorization',
      'Content-Type',
    ],
  })
);

app.use(
  express.json({
    limit: '16kb',
  })
);

app.use(
  '/api',

  rateLimit({
    windowMs: 60000,
    limit: 60,

    message: {
      success: false,
      message: 'Terlalu banyak permintaan.',
    },
  })
);

// ======================================================
// 6. HELPER RESPONSE
// ======================================================

const fail = (code, message) => {
  throw Object.assign(
    new Error(message),
    {
      httpCode: code,
    }
  );
};

const ok = (res, data = {}) => {
  return res.json({
    success: true,
    ...data,
  });
};

// ======================================================
// 7. AUTENTIKASI FIREBASE
// ======================================================

async function auth(req, res, next) {
  try {
    const token = /^Bearer (.+)$/.exec(
      req.get('Authorization') || ''
    );

    if (!token) {
      return fail(
        401,
        'Login diperlukan.'
      );
    }

    let user;

    try {
      user = await getAuth().verifyIdToken(
        token[1],
        true
      );
    } catch {
      return fail(
        401,
        'Token login tidak valid.'
      );
    }

    const profile = (
      await db
        .collection('users')
        .doc(user.uid)
        .get()
    ).data();

    if (
      !profile ||
      !['admin', 'user'].includes(profile.role) ||
      profile.accountStatus === 'blocked'
    ) {
      return fail(
        403,
        'Akun tidak diizinkan.'
      );
    }

    req.user = user;
    req.profile = profile;

    next();

  } catch (error) {
    next(error);
  }
}

// ======================================================
// 8. VALIDASI ROLE ADMIN
// ======================================================

function adminOnly(req, res, next) {
  if (req.profile.role !== 'admin') {
    return next(
      Object.assign(
        new Error('Khusus Admin.'),
        {
          httpCode: 403,
        }
      )
    );
  }

  next();
}

// ======================================================
// 9. REFERENSI BOOKING FIRESTORE
// ======================================================

function ref(req) {
  if (
    !/^[A-Za-z0-9_-]{1,100}$/
      .test(req.params.id)
  ) {
    fail(
      400,
      'ID tidak valid.'
    );
  }

  return db
    .collection('bookings')
    .doc(req.params.id);
}

function owned(data, req) {
  if (!data) {
    fail(
      404,
      'Booking tidak ditemukan.'
    );
  }

  if (
    data.userId !== req.user.uid ||
    req.profile.role !== 'user'
  ) {
    fail(
      403,
      'Bukan booking Anda.'
    );
  }
}

// ======================================================
// 10. KONFIGURASI RUTE TRANEXGO
// ======================================================

const cities = [
  'Padang',
  'Pariaman',
  'Tiku',
  'Lubuk Basung',
];

const normalizeTime = (value) =>
  String(value || '').replace('.', ':');

// ======================================================
// 11. VALIDASI RUTE, JADWAL DAN TARIF
// ======================================================

async function route(data) {
  const a = cities.indexOf(data.origin);
  const b = cities.indexOf(data.destination);

  if (
    a < 0 ||
    b < 0 ||
    a === b
  ) {
    fail(
      400,
      'Rute tidak valid.'
    );
  }

  const date = String(
    data.travelDate || ''
  );

  const dt = new Date(
    date + 'T00:00:00Z'
  );

  if (
    !/^\d{4}-\d{2}-\d{2}$/.test(date) ||
    Number.isNaN(dt.getTime()) ||
    dt.toISOString().slice(0, 10) !== date
  ) {
    fail(
      400,
      'Tanggal tidak valid.'
    );
  }

  const departure = normalizeTime(
    data.departureTime
  );

  const time = new Date(
    `${date}T${departure}:00+07:00`
  );

  if (
    !/^([01]\d|2[0-3]):[0-5]\d$/
      .test(departure) ||
    Number.isNaN(time.getTime()) ||
    time.getTime() <= Date.now()
  ) {
    fail(
      400,
      'Jadwal sudah lewat atau tidak valid.'
    );
  }

  const forward = a < b;

  const start = forward
    ? cities[0]
    : cities[3];

  const end = forward
    ? cities[3]
    : cities[0];

  const trips = await db
    .collection('trips')
    .get();

  const matches = trips.docs.filter(
    (doc) => {
      const trip = doc.data();

      return (
        trip.status === 'aktif' &&
        trip.origin === start &&
        trip.destination === end &&

        normalizeTime(
          trip.stopTimes?.[data.origin] ??
          (
            data.origin === start
              ? trip.departureTime
              : null
          )
        ) === departure &&

        trip.stopTimes?.[data.destination] &&

        normalizeTime(
          trip.stopTimes[data.destination]
        ) > departure
      );
    }
  );

  if (matches.length !== 1) {
    fail(
      409,
      'Jadwal tidak ditemukan atau duplikat. ' +
      'Periksa trip aktif pada Admin.'
    );
  }

  const key =
    `${cities[Math.min(a, b)]}|` +
    `${cities[Math.max(a, b)]}`;

  const fareDocument = await db
    .collection('trips')
    .doc('route_fares')
    .get();

  const price =
    fareDocument.data()?.prices?.[key];

  if (
    !Number.isSafeInteger(price) ||
    price <= 0
  ) {
    fail(
      409,
      'Tarif Admin belum tersimpan.'
    );
  }

  const trip = matches[0];

  const tripKey =
    `${date}_` +
    `${forward ? 'PDG' : 'LB'}_` +
    normalizeTime(
      trip.data().departureTime
    ).replace(':', '');

  return {
    tripKey,
    price,
    tripId: trip.id,
  };
}

// ======================================================
// 12. RESERVASI KURSI DAN PENUGASAN ARMADA
// ======================================================

const lockRef = (key) =>
  db.collection('payment_seat_locks')
    .doc(key);

const directions = {
  PDG: ['Padang', 'Lubuk Basung'],
  LB: ['Lubuk Basung', 'Padang'],
};

const routeName = (dir) =>
  directions[dir].join(' - ');

const plateKey = (plate) =>
  String(plate || '')
    .trim()
    .toUpperCase()
    .replace(/\s+/g, '');

function activeBus(bus) {
  if (
    !bus ||
    bus.status !== 'aktif' ||
    bus.capacity !== SEAT_CAPACITY ||
    typeof bus.plateNumber !== 'string' ||
    typeof bus.isDemo !== 'boolean'
  ) {
    return false;
  }

  const key = plateKey(bus.plateNumber);

  if (/^DEMO-[0-9]+$/.test(key)) {
    return (
      bus.isDemo === true &&
      env.MIDTRANS_IS_PRODUCTION === 'false'
    );
  }

  return (
    /^[A-Z]{1,2}[0-9]{1,4}[A-Z]{0,3}$/
      .test(key) &&
    (
      !bus.isDemo ||
      env.MIDTRANS_IS_PRODUCTION === 'false'
    )
  );
}

// ======================================================
// PENENTUAN PLAT BUS OTOMATIS
// ======================================================

async function assignedBus(tx, tripKey) {
  const m =
    /^(\d{4}-\d{2}-\d{2})_(PDG|LB)_(\d{4})$/
      .exec(tripKey || '');

  if (!m) {
    fail(
      409,
      'Identitas jadwal tidak valid.'
    );
  }

  const [, date, direction, hhmm] = m;

  const dayRef = db
    .collection('daily_fleet_assignments')
    .doc(date);

  const day = (
    await tx.get(dayRef)
  ).data();

  let mapping = day?.mapping;
  let newMapping = false;

  if (!mapping) {
    const fleet = await tx.get(
      db.collection('fleet')
    );

    const trips = await tx.get(
      db.collection('trips')
        .where('status', '==', 'aktif')
    );

    const old = await tx.get(
      db.collection('bookings')
        .where('travelDate', '==', date)
    );

    const buses = fleet.docs
      .map((doc) => ({
        ...doc.data(),
        id: doc.id,
      }))
      .filter(activeBus)
      .sort(
        (a, b) =>
          plateKey(a.plateNumber)
            .localeCompare(
              plateKey(b.plateNumber)
            ) ||
          a.id.localeCompare(b.id)
      );

    if (
      new Set(
        buses.map(
          (b) => plateKey(b.plateNumber)
        )
      ).size !== buses.length
    ) {
      fail(
        409,
        'Plat armada aktif duplikat.'
      );
    }

    const schedule = [];

    for (
      const dir of Object.keys(directions)
    ) {
      const [from, to] = directions[dir];

      const rows = trips.docs
        .map((doc) => doc.data())
        .filter(
          (t) =>
            t.origin === from &&
            t.destination === to
        )
        .sort(
          (a, b) =>
            normalizeTime(a.departureTime)
              .localeCompare(
                normalizeTime(b.departureTime)
              )
        );

      const available = buses.filter(
        (bus) =>
          bus.route === routeName(dir)
      ).length;

      if (rows.length > 4) {
        fail(
          409,
          routeName(dir) +
          ': ada ' +
          rows.length +
          ' jadwal aktif. Maksimal 4. ' +
          'Periksa menu Perjalanan.'
        );
      }

      if (available < rows.length) {
        fail(
          409,
          routeName(dir) +
          ': hanya ' +
          available +
          ' armada siap untuk ' +
          rows.length +
          ' jadwal aktif. Buka Admin > Armada > Sinkronisasi Armada. ' +
          'Pastikan status aktif, kapasitas 18, rute, plat dan isDemo valid.'
        );
      }

      const keys = new Set();

      for (const trip of rows) {
        const start = normalizeTime(
          trip.departureTime
        );

        if (
          !/^([01]\d|2[0-3]):[0-5]\d$/
            .test(start)
        ) {
          fail(
            409,
            'Jam keberangkatan tidak valid.'
          );
        }

        const key =
          dir + '_' + start.replace(':', '');

        if (keys.has(key)) {
          fail(
            409,
            'Jadwal aktif duplikat: ' + key
          );
        }

        keys.add(key);

        schedule.push({
          key,
          dir,
          trip,
        });
      }
    }

    mapping = {};

    const used = new Set();

    // Mempertahankan plat yang telah ditentukan
    // pada booking lama.

    for (const doc of old.docs) {
      const d = doc.data();

      if (
        ![
          'menunggu_pembayaran',
          'menunggu_konfirmasi',
          'dikonfirmasi',
          'selesai',
        ].includes(d.status) ||
        !plateKey(d.plateNumber)
      ) {
        continue;
      }

      const ai = cities.indexOf(d.origin);
      const bi = cities.indexOf(d.destination);

      if (
        ai < 0 ||
        bi < 0 ||
        ai === bi
      ) {
        fail(
          409,
          'Rute booking lama tidak valid.'
        );
      }

      const dir =
        ai < bi ? 'PDG' : 'LB';

      const matches = schedule.filter(
        (row) =>
          row.dir === dir &&
          (
            d.tripKey
              ? d.tripKey === date + '_' + row.key
              : normalizeTime(
                  row.trip.stopTimes?.[d.origin] ??
                  (
                    d.origin === row.trip.origin
                      ? row.trip.departureTime
                      : null
                  )
                ) === normalizeTime(d.departureTime)
          )
      );

      if (matches.length !== 1) {
        fail(
          409,
          'Jadwal booking lama dengan plat tidak ditemukan. ' +
          'Periksa penugasan tanggal ' +
          date +
          '.'
        );
      }

      const row = matches[0];

      const bus = buses.find(
        (bus) =>
          bus.route === routeName(dir) &&
          plateKey(bus.plateNumber) ===
            plateKey(d.plateNumber)
      );

      if (!bus) {
        fail(
          409,
          'Plat booking lama tidak cocok dengan armada aktif. ' +
          'Periksa data tanggal ' +
          date +
          '.'
        );
      }

      if (
        mapping[row.key]?.fleetId === bus.id
      ) {
        continue;
      }

      if (
        mapping[row.key] ||
        used.has(bus.id)
      ) {
        fail(
          409,
          'Penugasan plat booking lama bertentangan. ' +
          'Periksa tanggal ' +
          date +
          '.'
        );
      }

      mapping[row.key] = {
        fleetId: bus.id,
        plateNumber: bus.plateNumber,
      };

      used.add(bus.id);
    }

    // Menentukan plat secara otomatis.

    for (const row of schedule) {
      if (mapping[row.key]) {
        continue;
      }

      const bus = buses.find(
        (bus) =>
          bus.route === routeName(row.dir) &&
          !used.has(bus.id)
      );

      if (!bus) {
        fail(
          409,
          'Tidak ada bus aktif untuk ' +
          row.key
        );
      }

      mapping[row.key] = {
        fleetId: bus.id,
        plateNumber: bus.plateNumber,
      };

      used.add(bus.id);
    }

    newMapping = true;
  }

  const bus =
    mapping[direction + '_' + hhmm];

  if (
    !bus?.fleetId ||
    !bus.plateNumber
  ) {
    fail(
      409,
      'Armada jadwal belum tersedia. ' +
      'Jadwal tanggal ini mungkin sudah berubah.'
    );
  }

  const current = (
    await tx.get(
      db.collection('fleet')
        .doc(bus.fleetId)
    )
  ).data();

  if (
    !activeBus(current) ||
    plateKey(current.plateNumber) !==
      plateKey(bus.plateNumber) ||
    current.route !== routeName(direction)
  ) {
    fail(
      409,
      'Armada jadwal berubah atau nonaktif. ' +
      'Perlu penanganan operasional.'
    );
  }

  if (newMapping) {
    tx.set(dayRef, {
      mapping,
      createdAt: stamp(),
    });
  }

  return bus;
}

// ======================================================
// MEMBACA NOMOR KURSI
// ======================================================

function seatList(data) {
  return Array.isArray(data.selectedSeats)
    ? data.selectedSeats.map(Number)
    : [];
}

// ======================================================
// MEMBACA KURSI DARI PEMESANAN LAMA
// ======================================================

async function legacySeats(data, routeData) {
  const trip = (
    await db
      .collection('trips')
      .doc(routeData.tripId)
      .get()
  ).data();

  const rows = await db
    .collection('bookings')
    .where(
      'travelDate',
      '==',
      data.travelDate
    )
    .get();

  const taken = new Set();

  for (const doc of rows.docs) {
    const booking = doc.data();

    if (
      booking.tripKey ||

      ![
        'dikonfirmasi',
        'selesai',
        'menunggu_konfirmasi',
      ].includes(booking.status)
    ) {
      continue;
    }

    const a = cities.indexOf(booking.origin);
    const b = cities.indexOf(booking.destination);

    if (
      a < 0 ||
      b < 0 ||
      a === b ||

      (
        (a < b) !==
        (trip.origin === cities[0])
      ) ||

      normalizeTime(booking.departureTime) !==
        normalizeTime(
          trip.stopTimes?.[booking.origin] ??
          (
            booking.origin === trip.origin
              ? trip.departureTime
              : null
          )
        )
    ) {
      continue;
    }

    const seats = seatList(booking);

    const fallback = (
      booking.passengers || []
    ).map(
      (passenger) =>
        Number(
          passenger.seat ||
          passenger.seatNumber ||
          passenger.seatNo ||
          passenger.kursi
        )
    );

    for (
      const number of
      seats.length ? seats : fallback
    ) {
      if (
        Number.isInteger(number) &&
        number >= 1 &&
        number <= SEAT_CAPACITY
      ) {
        taken.add(number);
      }
    }
  }

  return taken;
}

// ======================================================
// 13. API HALAMAN UTAMA
// ======================================================

app.get('/', (req, res) => {
  return ok(res, {
    mode: 'sandbox',
  });
});

// ======================================================
// 14. API HEALTH CHECK
// ======================================================

app.get('/api/health', (req, res) => {
  return ok(res, {
    status: 'online',
    mode: 'sandbox',
    project: projectId,
  });
});

// ======================================================
// 15. API CEK KETERSEDIAAN KURSI
// ======================================================

app.post(
  '/api/bookings/:id/seats',

  auth,

  async (req, res) => {
    const bookingRef = ref(req);

    const data = (
      await bookingRef.get()
    ).data();

    owned(data, req);

    const routeData = await route(data);

    const locks = (
      await lockRef(
        routeData.tripKey
      ).get()
    ).data()?.seats || {};

    const taken = await legacySeats(
      data,
      routeData
    );

    for (
      const [number, id] of
      Object.entries(locks)
    ) {
      if (id !== bookingRef.id) {
        taken.add(Number(number));
      }
    }

    return ok(res, {
      seats: [...taken],
    });
  }
);

// ======================================================
// 16. API CHECKOUT MIDTRANS
// ======================================================

app.post(
  '/api/bookings/:id/checkout',

  auth,

  async (req, res) => {
    const bookingRef = ref(req);

    const initial = (
      await bookingRef.get()
    ).data();

    owned(initial, req);

    // Menggunakan transaksi yang sudah tersedia.

    if (
      initial.paymentUrl &&
      initial.status === 'menunggu_pembayaran'
    ) {
      return ok(res, {
        paymentUrl: initial.paymentUrl,
        paymentStatus: initial.paymentStatus,
      });
    }

    // Mencegah pembayaran dua kali.

    if (initial.paymentStatus === 'paid') {
      return ok(res, {
        paymentStatus: 'paid',
        status: initial.status,
      });
    }

    if (initial.midtransOrderId) {
      fail(
        409,
        'Transaksi sudah disiapkan. ' +
        'Cek status; bila URL hilang ' +
        'hubungi Admin. Jangan buat transaksi baru.'
      );
    }

    if (
      initial.status !==
      'menunggu_pemilihan_kursi'
    ) {
      fail(
        409,
        'Status booking tidak dapat dibayar.'
      );
    }

    const routeData = await route(initial);

    const legacy = await legacySeats(
      initial,
      routeData
    );

    const count = initial.passengerCount;
    const seats = req.body.seats;

    // VALIDASI MAKSIMAL 18 KURSI.

    if (
      !Number.isInteger(count) ||
      count < 1 ||
      count > SEAT_CAPACITY ||
      !Array.isArray(seats) ||
      seats.length !== count ||
      new Set(seats).size !== count ||

      seats.some(
        (number) =>
          !Number.isInteger(number) ||
          number < 1 ||
          number > SEAT_CAPACITY
      )
    ) {
      fail(
        400,
        'Kursi tidak valid.'
      );
    }

    // Biaya layanan Rp2.000 per penumpang.

    const total =
      (routeData.price + SERVICE_FEE) *
      count;

    if (req.body.expectedTotal !== total) {
      fail(
        409,
        'Tarif berubah. ' +
        'Kembali dan cari perjalanan lagi.'
      );
    }

    const booker = initial.booker || {};

    if (
      !/^[^@\s,;<>]+@[^@\s,;<>]+\.[^@\s,;<>]+$/
        .test(booker.email || '') ||

      !booker.name ||

      !Array.isArray(initial.passengers) ||

      initial.passengers.length !== count
    ) {
      fail(
        400,
        'Data pemesan tidak valid.'
      );
    }

    // Email harus sama dengan email akun login.

    if (
      String(booker.email).toLowerCase() !==
      String(req.user.email || '').toLowerCase()
    ) {
      fail(
        400,
        'Email pemesan harus sama dengan email akun login.'
      );
    }

    if (!req.user.email_verified) {
      fail(
        403,
        'Verifikasi email akun terlebih dahulu, lalu login ulang.'
      );
    }

    const orderId =
      `TRX-${bookingRef.id}`;

    const seatsRef = lockRef(
      routeData.tripKey
    );

    // Reservasi kursi menggunakan transaksi Firestore.

    await db.runTransaction(
      async (tx) => {
        const fresh = (
          await tx.get(bookingRef)
        ).data();

        owned(fresh, req);

        const locks = (
          await tx.get(seatsRef)
        ).data()?.seats || {};

        if (
          fresh.midtransOrderId ||
          fresh.status !==
            'menunggu_pemilihan_kursi'
        ) {
          fail(
            409,
            'Booking sudah diproses.'
          );
        }

        if (
          seats.some(
            (number) =>
              legacy.has(number) ||

              (
                locks[number] &&
                locks[number] !== bookingRef.id
              )
          )
        ) {
          fail(
            409,
            'Kursi sudah terisi. ' +
            'Kembali dan pilih kursi lain.'
          );
        }

        const bus = await assignedBus(
          tx,
          routeData.tripKey
        );

        // Menahan kursi yang dipilih.

        for (const number of seats) {
          locks[number] = bookingRef.id;
        }

        tx.set(seatsRef, {
          seats: locks,
        });

        tx.update(bookingRef, {
          fleetId: bus.fleetId,
          plateNumber: bus.plateNumber,
          tripStatus: 'terjadwal',

          tripKey: routeData.tripKey,
          tripId: routeData.tripId,

          selectedSeats: seats,

          passengers:
            initial.passengers.map(
              (passenger, index) => ({
                ...passenger,
                seat: seats[index],
              })
            ),

          bookingCode:
            `TRX-${bookingRef.id.toUpperCase()}`,

          ticketPrice: routeData.price,

          totalFare:
            routeData.price * count,

          serviceFee:
            SERVICE_FEE * count,

          totalAmount: total,

          midtransOrderId: orderId,

          paymentMode: 'sandbox',

          paymentStatus: 'creating',

          status: 'menunggu_pembayaran',

          emailStatus: 'waiting_payment',

          recipientEmail: booker.email,

          updatedAt: stamp(),
        });
      }
    );

    // MEMBUAT TRANSAKSI MIDTRANS SNAP.

    try {
      const result =
        await snap.createTransaction({
          transaction_details: {
            order_id: orderId,
            gross_amount: total,
          },

          item_details: [
            {
              id: 'TICKET',
              price: routeData.price,
              quantity: count,
              name: 'Tiket TranexGo',
            },

            {
              id: 'SERVICE',
              price: SERVICE_FEE,
              quantity: count,
              name: 'Biaya layanan',
            },
          ],

          customer_details: {
            first_name: String(
              booker.name
            ).slice(0, 100),

            email: booker.email,
          },

          credit_card: {
            secure: true,
          },
        });

      const url = new URL(
        result.redirect_url
      );

      // Memastikan URL pembayaran adalah Sandbox.

      if (
        url.protocol !== 'https:' ||
        url.hostname !==
          'app.sandbox.midtrans.com'
      ) {
        throw new Error(
          'URL Sandbox invalid'
        );
      }

      await db.runTransaction(
        async (tx) => {
          const fresh = (
            await tx.get(bookingRef)
          ).data();

          if (
            fresh.status === 'menunggu_pembayaran' &&
            fresh.paymentStatus === 'creating'
          ) {
            tx.update(bookingRef, {
              paymentUrl: result.redirect_url,
              paymentStatus: 'pending',
              updatedAt: stamp(),
            });
          } else {
            tx.update(bookingRef, {
              paymentUrl: result.redirect_url,
            });
          }
        }
      );

      return ok(res, {
        paymentUrl: result.redirect_url,
        paymentStatus: 'pending',
      });

    } catch (error) {
      console.error(
        'Checkout gagal; order',
        orderId
      );

      fail(
        502,
        'Pembuatan transaksi belum dapat dipastikan. ' +
        'Cek status / hubungi Admin. ' +
        'Kursi ditahan untuk mencegah transaksi ganda.'
      );
    }
  }
);

// ======================================================
// 17. VERIFIKASI PEMBAYARAN MIDTRANS
// ======================================================

async function check(bookingRef) {
  const data = (
    await bookingRef.get()
  ).data();

  if (
    !data?.midtransOrderId ||
    data.paymentMode !== 'sandbox'
  ) {
    fail(
      409,
      'Belum ada transaksi Midtrans.'
    );
  }

  let result;

  try {
    result =
      await core.transaction.status(
        data.midtransOrderId
      );

  } catch (error) {
    if (
      Number(
        error.httpStatusCode ||
        error.ApiResponse?.status_code
      ) === 404
    ) {
      return {
        paymentStatus: data.paymentStatus,

        message:
          'Transaksi belum tercatat di Midtrans. ' +
          'Buka halaman pembayaran dahulu.',
      };
    }

    throw error;
  }

  // Validasi nominal dan ID transaksi.

  if (
    result.order_id !== data.midtransOrderId ||

    Number(result.gross_amount) !==
      data.totalAmount ||

    (
      result.currency &&
      result.currency !== 'IDR'
    )
  ) {
    fail(
      409,
      'Nominal atau ID transaksi tidak cocok.'
    );
  }

  const status =
    result.transaction_status;

  // Pembayaran berhasil.

  const paid =
    (
      status === 'settlement' &&

      (
        !result.fraud_status ||
        result.fraud_status === 'accept'
      )
    ) ||

    (
      status === 'capture' &&
      result.fraud_status === 'accept'
    );

  // Pembayaran gagal.

  const failed = [
    'deny',
    'cancel',
    'expire',
    'failure',
  ].includes(status);

  await db.runTransaction(
    async (tx) => {
      const fresh = (
        await tx.get(bookingRef)
      ).data();

      if (
        !fresh ||
        fresh.midtransOrderId !== data.midtransOrderId
      ) {
        fail(
          409,
          'Transaksi berubah.'
        );
      }

      if (
        [
          'dikonfirmasi',
          'selesai',
          'dibatalkan',
        ].includes(fresh.status)
      ) {
        return;
      }

      if (
        ![
          'menunggu_pembayaran',
          'menunggu_konfirmasi',
        ].includes(fresh.status)
      ) {
        return;
      }

      if (!fresh.tripKey) {
        fail(
          409,
          'Identitas reservasi belum tersedia.'
        );
      }

      const seatsRef = lockRef(
        fresh.tripKey
      );

      const locks = (
        await tx.get(seatsRef)
      ).data()?.seats || {};

      if (paid) {
        const seats = seatList(fresh);

        if (
          !Number.isInteger(fresh.passengerCount) ||

          fresh.passengerCount < 1 ||

          fresh.passengerCount > SEAT_CAPACITY ||

          seats.length !== fresh.passengerCount ||

          new Set(seats).size !== seats.length ||

          seats.some(
            (n) =>
              !Number.isInteger(n) ||
              n < 1 ||
              n > SEAT_CAPACITY ||
              locks[n] !== bookingRef.id
          )
        ) {
          fail(
            409,
            'Reservasi kursi tidak valid. ' +
            'Pembayaran perlu rekonsiliasi.'
          );
        }

        // Menetapkan plat bus secara otomatis.

        const bus =
          fresh.fleetId && fresh.plateNumber

            ? {
                fleetId: fresh.fleetId,
                plateNumber: fresh.plateNumber,
              }

            : await assignedBus(
                tx,
                fresh.tripKey
              );

        // Konfirmasi tiket otomatis.

        tx.update(bookingRef, {
          ...bus,

          paymentStatus: 'paid',

          status: 'dikonfirmasi',

          bookingStatus: 'selesai',

          tripStatus:
            fresh.tripStatus ||
            'terjadwal',

          confirmedBy: 'system',

          confirmedAt: stamp(),

          paidAt:
            fresh.paidAt ||
            stamp(),

          qrPayload:
            fresh.qrPayload ||
            `TRANEXGO:SANDBOX:${bookingRef.id}:${crypto.randomBytes(16).toString('hex')}`,

          emailStatus:
            ['sent', 'sending', 'failed']
              .includes(fresh.emailStatus)
              ? fresh.emailStatus
              : 'pending',

          midtransStatus: status,

          paymentMethod:
            result.payment_type || '-',

          midtransTransactionId:
            result.transaction_id || null,

          updatedAt: stamp(),
        });

      } else if (
        fresh.paymentStatus !== 'paid'
      ) {
        // Melepaskan kursi jika pembayaran gagal.

        if (failed) {
          for (const n of seatList(fresh)) {
            if (locks[n] === bookingRef.id) {
              delete locks[n];
            }
          }

          tx.set(
            seatsRef,
            {
              seats: locks,
            },
            {
              merge: false,
            }
          );
        }

        tx.update(bookingRef, {
          paymentStatus:
            failed
              ? 'failed'
              : 'pending',

          status:
            failed
              ? 'dibatalkan'
              : 'menunggu_pembayaran',

          ...(
            failed
              ? { emailStatus: 'not_applicable' }
              : {}
          ),

          midtransStatus: status,

          paymentMethod:
            result.payment_type || '-',

          midtransTransactionId:
            result.transaction_id || null,

          updatedAt: stamp(),
        });
      }
    }
  );

  const fresh = (
    await bookingRef.get()
  ).data();

  return {
    paymentStatus: fresh.paymentStatus,

    status: fresh.status,

    bookingStatus:
      fresh.bookingStatus || null,

    gatewayPaid: paid,

    message:
      fresh.paymentStatus === 'paid' &&
      fresh.status === 'dikonfirmasi'

        ? 'Pembayaran berhasil. E-Tiket tersedia.'

        : `Status Midtrans: ${status}`,
  };
}

// ======================================================
// 18. API CEK STATUS PEMBAYARAN
// ======================================================

app.post(
  '/api/bookings/:id/check',

  auth,

  async (req, res) => {
    const bookingRef = ref(req);

    owned(
      (await bookingRef.get()).data(),
      req
    );

    const result = await check(
      bookingRef
    );

    if (
      result.paymentStatus === 'paid' &&
      result.status === 'dikonfirmasi'
    ) {
      void send(bookingRef).catch(
        (e) => {
          console.error(
            'Email worker:',
            bookingRef.id,
            e.code || e.message
          );
        }
      );
    }

    return ok(res, result);
  }
);

// ======================================================
// 19. PENGIRIMAN EMAIL E-TIKET
// ======================================================

async function send(
  bookingRef,
  retryFailed = false
) {
  // Backend tetap berjalan walaupun email belum aktif.

  if (!emailReady()) {
    if (retryFailed) {
      fail(
        503,
        'Layanan email belum dikonfigurasi.'
      );
    }

    return (
      await bookingRef.get()
    ).data()?.emailStatus || 'pending';
  }

  const data = await db.runTransaction(
    async (tx) => {
      const booking = (
        await tx.get(bookingRef)
      ).data();

      if (
        !['dikonfirmasi', 'selesai']
          .includes(booking?.status) ||

        booking.paymentStatus !== 'paid' ||

        booking.paymentMode !== 'sandbox' ||

        !booking.qrPayload
      ) {
        fail(
          409,
          'Tiket belum dikonfirmasi.'
        );
      }

      // Mencegah pengiriman email ganda.

      if (
        booking.emailStatus === 'sent' ||

        booking.emailStatus === 'sending' ||

        (
          booking.emailStatus === 'failed' &&
          !retryFailed
        )
      ) {
        return null;
      }

      tx.update(bookingRef, {
        emailStatus: 'sending',
        emailAttemptAt: stamp(),
      });

      return booking;
    }
  );

  if (!data) {
    return (
      await bookingRef.get()
    ).data().emailStatus;
  }

  const ticket = {
    ...data,

    contactName:
      data.booker?.name || 'Pelanggan',

    contactEmail:
      data.recipientEmail,

    contactPhone:
      data.booker?.phone || '-',

    seatNumbers:
      data.selectedSeats,

    subtotal:
      data.totalFare,
  };

  let info;

  try {
    if (
      typeof data.recipientEmail !== 'string' ||

      !/^[^@\s,;<>]+@[^@\s,;<>]+\.[^@\s,;<>]+$/
        .test(data.recipientEmail)
    ) {
      throw new Error(
        'Email penerima tidak valid.'
      );
    }

    // Membuat QR Code tiket.

    const qr = await createTicketQr(
      ticket
    );

    // Membuat PDF e-tiket.

    const pdf = await createTicketPdf(
      ticket,
      qr
    );

    // Mengirimkan PDF dan QR Code.

    info = await sendTicketEmail({
      ticket,

      recipient:
        data.recipientEmail,

      name:
        data.booker?.name ||
        'Pelanggan',

      qr,

      pdf,
    });

  } catch (error) {
    console.error(
      'Email gagal',

      bookingRef.id,

      error.code ||
      (
        String(error.message)
          .match(/^Brevo HTTP \d+$/)

          ? error.message

          : 'email_error'
      )
    );

    await bookingRef.update({
      emailStatus: 'failed',
    });

    return 'failed';
  }

  // Menyimpan status pengiriman.

  await bookingRef.update({
    emailStatus: 'sent',

    emailSentAt: stamp(),

    emailMessageId:
      info.messageId,
  });

  return 'sent';
}

// ======================================================
// 20. WORKER PEMBAYARAN OTOMATIS
// ======================================================

let workerRunning = false;

const cursors = {};

async function scanBatch(
  key,
  query,
  handler
) {
  let q = query
    .orderBy(FieldPath.documentId())
    .limit(10);

  if (cursors[key]) {
    q = q.startAfter(
      cursors[key]
    );
  }

  const batch = await q.get();

  cursors[key] =
    batch.size === 10
      ? batch.docs[batch.docs.length - 1]
      : null;

  for (const doc of batch.docs) {
    try {
      await handler(
        doc.ref,
        doc.data()
      );

    } catch (e) {
      console.error(
        'Worker:',
        doc.id,
        e.httpCode || e.code || 'error',
        e.message
      );
    }
  }
}

async function paymentWorker() {
  if (workerRunning) {
    return;
  }

  workerRunning = true;

  try {
    await scanBatch(
      'payment',

      db.collection('bookings').where(
        'status',
        'in',
        [
          'menunggu_pembayaran',
          'menunggu_konfirmasi',
        ]
      ),

      async (ref, data) => {
        if (
          data.paymentMode !== 'sandbox' ||
          !data.midtransOrderId
        ) {
          return;
        }

        const result = await check(ref);

        if (
          result.paymentStatus === 'paid' &&
          result.status === 'dikonfirmasi'
        ) {
          await send(ref);
        }
      }
    );

    // Email hanya diproses jika provider sudah siap.

    if (emailReady()) {
      await scanBatch(
        'email',

        db.collection('bookings').where(
          'emailStatus',
          '==',
          'pending'
        ),

        async (ref, data) => {
          if (
            data.paymentMode === 'sandbox' &&

            data.paymentStatus === 'paid' &&

            [
              'dikonfirmasi',
              'selesai',
            ].includes(data.status) &&

            data.qrPayload
          ) {
            await send(ref);
          }
        }
      );
    }

  } catch (e) {
    console.error(
      'Worker error:',
      e.code || e.message
    );

  } finally {
    workerRunning = false;
  }
}

// ======================================================
// 21. API KIRIM ULANG EMAIL YANG GAGAL
// ======================================================

app.post(
  '/api/admin/bookings/:id/resend-email',

  auth,

  adminOnly,

  async (req, res) => {
    const bookingRef = ref(req);

    const emailStatus = await send(
      bookingRef,
      true
    );

    return ok(res, {
      emailStatus,
    });
  }
);

// ======================================================
// 22. API TIDAK DITEMUKAN
// ======================================================

app.use((req, res) => {
  return res.status(404).json({
    success: false,

    message:
      'Endpoint tidak ditemukan.',
  });
});

// ======================================================
// 23. ERROR HANDLING
// ======================================================

app.use(
  (error, req, res, next) => {
    console.error(
      'API error:',

      error.httpCode ||
      error.code ||
      'internal'
    );

    if (res.headersSent) {
      return next(error);
    }

    return res
      .status(error.httpCode || 500)
      .json({
        success: false,

        message:
          error.httpCode

            ? error.message

            : 'Backend gagal memproses. ' +
              'Periksa terminal.',
      });
  }
);

// ======================================================
// 24. MENJALANKAN BACKEND TRANEXGO
// ======================================================

const PORT = Number(
  env.PORT || 3000
);

app.listen(
  PORT,

  '0.0.0.0',

  async () => {
    console.log('');

    console.log(
      '======================================'
    );

    console.log(
      ' TRANEXGO BACKEND SANDBOX ONLINE'
    );

    console.log(
      '======================================'
    );

    console.log(
      'Server listening on 0.0.0.0:' +
      PORT
    );

    console.log(
      'Project Firebase:',
      projectId
    );

    console.log(
      'Kapasitas bus:',
      SEAT_CAPACITY,
      'kursi'
    );

    console.log(
      'Biaya layanan: Rp' +
      SERVICE_FEE
    );

    console.log(
      'Payment Gateway: Midtrans Sandbox'
    );

    // ==================================================
    // PEMERIKSAAN FIREBASE
    // ==================================================

    try {
      await db
        .collection('trips')
        .doc('route_fares')
        .get();

      console.log(
        'Firebase CONNECTED'
      );

    } catch (error) {
      console.error(
        'Firebase FAILED:',

        error.code ||
        'connection_error'
      );
    }

    // ==================================================
    // WORKER PEMBAYARAN OTOMATIS
    // ==================================================

    void paymentWorker();

    setInterval(
      paymentWorker,
      60000
    );

    console.log(
      'Worker pembayaran otomatis aktif ' +
      '(60 detik per putaran).'
    );

    // ==================================================
    // API BMKG DAN TOMTOM
    // ==================================================

    try {
      require('./live_information')
        .start(db);

    } catch (error) {
      console.error(
        'Worker informasi gagal dimulai:',

        error.code ||
        'configuration_error'
      );
    }

    // ==================================================
    // PEMERIKSAAN EMAIL
    // ==================================================

    if (brevoReady) {
      console.log(
        'Brevo HTTPS dikonfigurasi ' +
        '(pengiriman aktual belum diuji).'
      );

    } else if (mail) {
      try {
        await mail.verify();

        console.log(
          'SMTP Gmail CONNECTED'
        );

      } catch (error) {
        console.error(
          'SMTP Gmail FAILED:',

          error.code ||
          'connection_error'
        );
      }

    } else {
      console.warn(
        'Email belum dikonfigurasi; ' +
        'tiket tetap tersedia di aplikasi.'
      );
    }

    console.log(
      '======================================'
    );
  }
);
