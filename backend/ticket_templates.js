const QRCode = require('qrcode');
const PDFDocument = require('pdfkit');
function rupiah(value) {
  return 'Rp' + Number(value || 0)
    .toLocaleString('id-ID');
}

// =======================================================
// HELPER FORMAT TANGGAL
// =======================================================

function formatDate(value) {
  if (!value) return '-';

  const date = new Date(`${value}T00:00:00+07:00`);

  if (Number.isNaN(date.getTime())) {
    return String(value);
  }

  return new Intl.DateTimeFormat('id-ID', {
    day: 'numeric',
    month: 'long',
    year: 'numeric',
    timeZone: 'Asia/Jakarta',
  }).format(date);
}

// =======================================================
// MENCEGAH INJEKSI HTML PADA EMAIL
// =======================================================

function escapeHtml(value) {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function cleanText(value, maxLength = 150) {
  return String(value ?? '')
    .replace(/[\r\n\t]/g, ' ')
    .trim()
    .slice(0, maxLength);
}

async function createTicketQr(ticket) {
  return await QRCode.toBuffer(
    ticket.qrPayload,
    {
      type: 'png',

      width: 400,

      margin: 4,

      errorCorrectionLevel: 'M',

      color: {
        dark: '#000000',
        light: '#FFFFFF',
      },
    }
  );
}

// =======================================================
// MEMBUAT PDF E-TIKET
// =======================================================

function createTicketPdf(ticket, qrBuffer) {
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({
      size: 'A4',

      margin: 40,

      info: {
        Title:
          `E-Tiket ${ticket.bookingCode}`,

        Author: 'TranexGo',

        Subject:
          'E-Tiket pengujian TranexGo',
      },
    });

    const chunks = [];

    doc.on('data', (chunk) => {
      chunks.push(chunk);
    });

    doc.on('end', () => {
      resolve(Buffer.concat(chunks));
    });

    doc.on('error', reject);

    const navy = '#17365D';
    const ink = '#172B4D';
    const muted = '#64748B';

    // HEADER

    doc
      .rect(40, 40, 515, 100)
      .fill(navy);

    doc
      .fillColor('#FFFFFF')
      .font('Helvetica-Bold')
      .fontSize(28)
      .text('TranexGo', 58, 58);

    doc
      .font('Helvetica')
      .fontSize(10)
      .text(
        'Perjalanan Lebih Mudah, '
          + 'Hidup Lebih Dekat',
        58,
        96
      );

    // KODE BOOKING

    doc
      .fillColor(muted)
      .fontSize(10)
      .text(
        'KODE PEMESANAN DEMO',
        40,
        160
      );

    doc
      .fillColor(navy)
      .font('Helvetica-Bold')
      .fontSize(22)
      .text(
        ticket.bookingCode,
        40,
        178
      );

    // RUTE PERJALANAN

    doc
      .fontSize(19)
      .fillColor(ink)
      .text(
        `${ticket.origin} - `
          + `${ticket.destination}`,
        40,
        220,
        {
          width: 515,
        }
      );

    doc
      .moveTo(40, 258)
      .lineTo(555, 258)
      .strokeColor('#E2E8F0')
      .stroke();

    function detail(label, value, y) {
      doc
        .font('Helvetica')
        .fontSize(11)
        .fillColor(muted)
        .text(label, 40, y, {
          width: 165,
        });

      doc
        .font('Helvetica-Bold')
        .fillColor(ink)
        .text(
          String(value || '-'),
          210,
          y,
          {
            width: 345,
            lineBreak: false,
            ellipsis: true,
          }
        );
    }

    detail(
      'Nama pemesan',
      ticket.contactName,
      270
    );

    detail(
      'Email pemesan',
      ticket.contactEmail,
      289
    );

    detail(
      'Tanggal perjalanan',
      formatDate(ticket.travelDate),
      308
    );

    detail(
      'Keberangkatan',
      `${ticket.departureTime} WIB`,
      327
    );

    detail(
      'Jumlah penumpang',
      `${ticket.passengerCount} orang`,
      346
    );

    detail(
      'Nomor kursi',
      ticket.seatNumbers.join(', '),
      365
    );

    detail(
      'Harga per tiket',
      rupiah(ticket.ticketPrice),
      384
    );

    detail(
      'Subtotal tiket',
      rupiah(ticket.subtotal),
      403
    );

    detail(
      'Biaya layanan',
      rupiah(ticket.serviceFee),
      422
    );

    detail(
      'Metode pembayaran',
      ticket.paymentMethod,
      441
    );

    detail(
      'Total pembayaran demo',
      rupiah(ticket.totalAmount),
      460
    );

    detail('Plat bus', ticket.plateNumber || '-', 479);

    // QR CODE

    doc
      .font('Helvetica-Bold')
      .fontSize(13)
      .fillColor(navy)
      .text(
        'QR E-TIKET DEMO',
        40,
        520,
        {
          width: 515,
          align: 'center',
        }
      );

    doc.image(
      qrBuffer,
      222,
      540,
      {
        width: 150,
        height: 150,
      }
    );

    doc
      .fontSize(12)
      .fillColor(ink)
      .text(
        ticket.bookingCode,
        40,
        696,
        {
          width: 515,
          align: 'center',
        }
      );

    // PERINGATAN SIMULASI

    doc
      .roundedRect(
        40,
        730,
        515,
        54,
        8
      )
      .fill('#FFF7E8');

    doc
      .font('Helvetica-Bold')
      .fontSize(10)
      .fillColor('#805719')
      .text(
        'MODE SIMULASI',
        52,
        741
      );

    doc
      .font('Helvetica')
      .fontSize(9)
      .text(
        'Dokumen ini bukan bukti pembayaran '
          + 'atau tiket perjalanan yang sah.',
        52,
        757,
        {
          width: 490,
        }
      );

    doc.end();
  });
}

// =======================================================
// TEMPLATE HTML EMAIL TRANEXGO
// =======================================================

function createEmailHtml(ticket) {
  const e = escapeHtml;

  return `
  <!DOCTYPE html>
  <html lang="id">

  <head>
    <meta charset="UTF-8">

    <meta
      name="viewport"
      content="width=device-width, initial-scale=1"
    >
  </head>

  <body style="
    margin:0;
    padding:20px 10px;
    background:#F8FAFC;
    font-family:Arial,sans-serif;
    color:#172B4D;
  ">

    <div style="
      max-width:520px;
      margin:auto;
      background:#FFFFFF;
      border:1px solid #E2E8F0;
      border-radius:18px;
      overflow:hidden;
    ">

      <div style="
        background:#17365D;
        color:#FFFFFF;
        padding:28px 20px;
        text-align:center;
      ">

        <h1 style="
          margin:0;
          font-size:30px;
        ">
          TranexGo
        </h1>

        <p style="
          font-size:12px;
          margin-bottom:0;
          color:#DBEAFE;
        ">
          Perjalanan Lebih Mudah,
          Hidup Lebih Dekat
        </p>

      </div>

      <div style="padding:24px;">

        <div style="
          background:#E8F8EF;
          border:1px solid #B8E8CC;
          padding:18px;
          border-radius:12px;
          text-align:center;
        ">

          <h2 style="
            color:#176C40;
            margin:0;
            font-size:22px;
          ">
            Pembayaran Demo Berhasil!
          </h2>

          <p style="
            color:#176C40;
            font-size:12px;
          ">
            E-tiket pengujian Anda telah dibuat.
          </p>

        </div>

        <p style="margin-top:22px;">
          Halo <b>${e(ticket.contactName)}</b>,
        </p>

        <p style="
          font-size:14px;
          line-height:1.6;
        ">
          Terima kasih telah menggunakan
          TranexGo. Berikut detail e-tiket
          dari simulasi pemesanan Anda.
        </p>

        <div style="
          background:#EFF6FF;
          border-radius:12px;
          padding:18px;
          margin-top:20px;
        ">

          <small style="color:#64748B;">
            KODE PEMESANAN
          </small>

          <h2 style="
            color:#17365D;
            margin:8px 0 18px;
            font-size:23px;
          ">
            ${e(ticket.bookingCode)}
          </h2>

          <table style="
            width:100%;
            border-collapse:collapse;
          ">

            <tr>

              <td style="width:45%;">
                <small style="color:#64748B;">
                  ASAL
                </small>

                <h3 style="
                  color:#17365D;
                  margin:6px 0;
                ">
                  ${e(ticket.origin)}
                </h3>
              </td>

              <td style="
                text-align:center;
                color:#2878B8;
                font-size:22px;
              ">
                &rarr;
              </td>

              <td style="
                width:45%;
                text-align:right;
              ">

                <small style="color:#64748B;">
                  TUJUAN
                </small>

                <h3 style="
                  color:#17365D;
                  margin:6px 0;
                ">
                  ${e(ticket.destination)}
                </h3>

              </td>

            </tr>

          </table>

        </div>

        <h3 style="
          color:#17365D;
          margin-top:26px;
        ">
          Detail Perjalanan
        </h3>

        <table style="
          width:100%;
          border-collapse:collapse;
          font-size:13px;
          line-height:1.5;
        ">

          <tr>
            <td style="
              color:#64748B;
              padding:8px 0;
            ">
              Nama pemesan
            </td>

            <td style="
              text-align:right;
              font-weight:bold;
            ">
              ${e(ticket.contactName)}
            </td>
          </tr>

          <tr>
            <td style="
              color:#64748B;
              padding:8px 0;
            ">
              Tanggal perjalanan
            </td>

            <td style="
              text-align:right;
              font-weight:bold;
            ">
              ${e(formatDate(ticket.travelDate))}
            </td>
          </tr>

          <tr>
            <td style="
              color:#64748B;
              padding:8px 0;
            ">
              Jam keberangkatan
            </td>

            <td style="
              text-align:right;
              font-weight:bold;
            ">
              ${e(ticket.departureTime)} WIB
            </td>
          </tr>

          <tr>
            <td style="
              color:#64748B;
              padding:8px 0;
            ">
              Jumlah penumpang
            </td>

            <td style="
              text-align:right;
              font-weight:bold;
            ">
              ${ticket.passengerCount} orang
            </td>
          </tr>

          <tr>
            <td style="
              color:#64748B;
              padding:8px 0;
            ">
              Nomor kursi
            </td>

            <td style="
              text-align:right;
              font-weight:bold;
            ">
              ${e(ticket.seatNumbers.join(', '))}
            </td>
          </tr>

          <tr><td style="color:#64748B;padding:8px 0;">Plat bus</td><td style="text-align:right;font-weight:bold;">${e(ticket.plateNumber || '-')}</td></tr>
        </table>

        <hr style="
          border:0;
          border-top:1px solid #E2E8F0;
          margin:20px 0;
        ">

        <h3 style="color:#17365D;">
          Rincian Pembayaran
        </h3>

        <table style="
          width:100%;
          font-size:13px;
          border-collapse:collapse;
        ">

          <tr>
            <td style="
              color:#64748B;
              padding:8px 0;
            ">
              Harga per tiket
            </td>

            <td style="text-align:right;">
              ${rupiah(ticket.ticketPrice)}
            </td>
          </tr>

          <tr>
            <td style="
              color:#64748B;
              padding:8px 0;
            ">
              Subtotal tiket
            </td>

            <td style="text-align:right;">
              ${rupiah(ticket.subtotal)}
            </td>
          </tr>

          <tr>
            <td style="
              color:#64748B;
              padding:8px 0;
            ">
              Biaya layanan
            </td>

            <td style="text-align:right;">
              ${rupiah(ticket.serviceFee)}
            </td>
          </tr>

          <tr>
            <td style="
              color:#64748B;
              padding:8px 0;
            ">
              Metode pembayaran
            </td>

            <td style="text-align:right;">
              ${e(ticket.paymentMethod)}
            </td>
          </tr>

          <tr>
            <td style="
              border-top:1px solid #E2E8F0;
              padding:14px 0;
              font-weight:bold;
            ">
              Total pembayaran demo
            </td>

            <td style="
              text-align:right;
              border-top:1px solid #E2E8F0;
              font-weight:bold;
              font-size:20px;
              color:#17365D;
            ">
              ${rupiah(ticket.totalAmount)}
            </td>
          </tr>

        </table>

        <div style="
          text-align:center;
          border:1px solid #E2E8F0;
          border-radius:14px;
          padding:22px;
          margin:20px 0;
        ">

          <h3 style="
            color:#17365D;
            margin-top:0;
          ">
            QR E-TIKET
          </h3>

          <img
            src="cid:tranex-qr"
            width="210"
            height="210"
            alt="QR Code E-Tiket TranexGo"
            style="display:block;margin:auto;"
          >

          <p style="
            color:#17365D;
            font-weight:bold;
            font-size:15px;
          ">
            ${e(ticket.bookingCode)}
          </p>

          <p style="
            color:#64748B;
            font-size:12px;
          ">
            Pindai untuk membaca kode tiket demo.
          </p>

        </div>

        <div style="
          background:#EFF6FF;
          padding:14px;
          border-radius:10px;
          color:#17365D;
          font-size:13px;
          line-height:1.6;
        ">

          <b>Lampiran E-Tiket</b>

          <p style="margin-bottom:0;">
            E-tiket dalam format PDF dan gambar
            QR Code tersedia pada lampiran email.
          </p>

        </div>

        <div style="
          background:#FFF7E8;
          color:#805719;
          padding:15px;
          border-radius:10px;
          margin-top:18px;
          font-size:12px;
          line-height:1.6;
        ">

          <b>MODE SIMULASI</b>

          <br>

          Email ini dikirim untuk pengujian
          aplikasi TranexGo. Tidak ada transaksi
          uang sungguhan dan tiket ini bukan
          tiket perjalanan yang sah.

        </div>

      </div>

      <div style="
        background:#17365D;
        padding:20px;
        color:#FFFFFF;
        text-align:center;
        font-size:12px;
        line-height:1.6;
      ">

        <b>TranexGo</b>

        <br>

        Terima kasih telah memilih TranexGo.

        <br>

        Email ini dibuat secara otomatis.

      </div>

    </div>

  </body>

  </html>
  `;
}


module.exports = {createTicketQr, createTicketPdf, createEmailHtml};
