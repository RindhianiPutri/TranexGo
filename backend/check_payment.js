
const path = require('path');

require('dotenv').config({
  path: path.join(__dirname, '.env'),
});

const midtransClient = require('midtrans-client');

const serverKey = (
  process.env.MIDTRANS_SERVER_KEY || ''
).trim();

const clientKey = (
  process.env.MIDTRANS_CLIENT_KEY || ''
).trim();

if (!serverKey || !clientKey) {
  console.error('Midtrans Access Keys belum lengkap.');
  process.exit(1);
}

const coreApi = new midtransClient.CoreApi({
  isProduction: false,
  serverKey: serverKey,
  clientKey: clientKey,
});

const orderId = process.argv[2];

if (!orderId) {
  console.error('Masukkan Order ID transaksi.');
  console.error('Contoh:');
  console.error('node check_payment.js TRX-TEST-123456');
  process.exit(1);
}

async function checkPayment() {
  try {
    const result = await coreApi.transaction.status(
      orderId
    );

    console.log('====================================');
    console.log(' TRANEXGO - STATUS PEMBAYARAN');
    console.log('====================================');

    console.log('Order ID:', result.order_id);

    console.log(
      'Transaction ID:',
      result.transaction_id
    );

    console.log(
      'Nominal: Rp' +
      Number(result.gross_amount)
        .toLocaleString('id-ID')
    );

    console.log(
      'Metode pembayaran:',
      result.payment_type
    );

    console.log(
      'Status transaksi:',
      result.transaction_status
    );

    console.log(
      'Fraud status:',
      result.fraud_status || '-'
    );

    const status = result.transaction_status;

    if (
      status === 'settlement' ||
      (
        status === 'capture' &&
        result.fraud_status === 'accept'
      )
    ) {
      console.log('====================================');
      console.log('PEMBAYARAN BERHASIL');
      console.log('Menunggu konfirmasi Admin.');
      console.log('E-Tiket belum dikirim.');
    } else if (status === 'pending') {
      console.log('MENUNGGU PEMBAYARAN');
    } else if (
      ['deny', 'cancel', 'expire', 'failure']
        .includes(status)
    ) {
      console.log('PEMBAYARAN GAGAL ATAU DIBATALKAN');
    } else {
      console.log('Status:', status);
    }

    console.log('====================================');

  } catch (error) {
    console.error('Gagal memeriksa pembayaran.');
    console.error('Error:', error.message);
    process.exitCode = 1;
  }
}

checkPayment();
