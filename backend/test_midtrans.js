
const path = require('path');

require('dotenv').config({
  path: path.join(__dirname, '.env'),
});

const midtransClient = require('midtrans-client');

// ==========================================
// KONFIGURASI MIDTRANS
// ==========================================

const serverKey = (
  process.env.MIDTRANS_SERVER_KEY || ''
).trim();

const clientKey = (
  process.env.MIDTRANS_CLIENT_KEY || ''
).trim();

// VALIDASI ACCESS KEYS

if (!serverKey || !clientKey) {
  console.error(
    'ERROR: Midtrans Access Keys belum tersedia.'
  );

  console.error(
    'Periksa MIDTRANS_SERVER_KEY dan '
    + 'MIDTRANS_CLIENT_KEY pada file .env.'
  );

  process.exit(1);
}

// MIDTRANS SANDBOX
// false = pengujian tanpa uang asli

const snap = new midtransClient.Snap({
  isProduction: false,
  serverKey: serverKey,
  clientKey: clientKey,
});

// ==========================================
// PENGUJIAN TRANSAKSI
// ==========================================

async function testMidtrans() {
  try {
    console.log('====================================');
    console.log(' TRANEXGO MIDTRANS TEST');
    console.log('====================================');

    console.log('Environment: SANDBOX');
    console.log('Server Key: TERSEDIA');
    console.log('Client Key: TERSEDIA');

    // MEMBUAT ORDER ID UNIK

    const orderId = `TRX-TEST-${Date.now()}`;

    // DATA PEMESANAN PENGUJIAN

    const ticketPrice = 30000;
    const serviceFee = 2000;
    const passengerCount = 1;

    const totalAmount =
      (ticketPrice + serviceFee) * passengerCount;

    // PARAMETER TRANSAKSI MIDTRANS

    const parameter = {
      transaction_details: {
        order_id: orderId,
        gross_amount: totalAmount,
      },

      item_details: [
        {
          id: 'TICKET-001',
          price: ticketPrice,
          quantity: passengerCount,
          name: 'Tiket Padang - Lubuk Basung',
        },
        {
          id: 'SERVICE-001',
          price: serviceFee,
          quantity: passengerCount,
          name: 'Biaya Layanan TranexGo',
        },
      ],

      customer_details: {
        first_name: 'Rindhiani',
        email: 'rindhianip@gmail.com',
      },

      credit_card: {
        secure: true,
      },
    };

    // MEMBUAT TRANSAKSI MIDTRANS

    console.log('');
    console.log('Membuat transaksi pembayaran...');

    const transaction =
      await snap.createTransaction(parameter);

    // HASIL TRANSAKSI

    console.log('');
    console.log('====================================');
    console.log(' MIDTRANS BERHASIL TERHUBUNG');
    console.log('====================================');

    console.log('Order ID:', orderId);

    console.log('Rute: Padang - Lubuk Basung');

    console.log('Jumlah penumpang:', passengerCount);

    console.log(
      'Harga tiket: Rp' +
      ticketPrice.toLocaleString('id-ID')
    );

    console.log(
      'Biaya layanan: Rp' +
      serviceFee.toLocaleString('id-ID')
    );

    console.log(
      'Total pembayaran: Rp' +
      totalAmount.toLocaleString('id-ID')
    );

    console.log('');
    console.log('PAYMENT URL:');
    console.log(transaction.redirect_url);

    console.log('');
    console.log('====================================');

    console.log(
      'Buka Payment URL di Google Chrome.'
    );

    console.log(
      'Gunakan simulator pembayaran Midtrans.'
    );

    console.log(
      'Jangan menggunakan uang asli.'
    );

    console.log('====================================');

  } catch (error) {
    console.error('');
    console.error('====================================');
    console.error(' MIDTRANS GAGAL TERHUBUNG');
    console.error('====================================');

    console.error('Error:', error.message);

    console.error(
      'Periksa Access Keys, Permissions, '
      + 'dan koneksi internet.'
    );

    console.error('====================================');

    process.exitCode = 1;
  }
}

// MENJALANKAN PENGUJIAN

testMidtrans();
