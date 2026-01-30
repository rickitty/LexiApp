import nodemailer from "nodemailer";

const port = Number(process.env.SMTP_PORT || 587);
const secure = process.env.SMTP_SECURE
  ? String(process.env.SMTP_SECURE) === "true"
  : port === 465; 

const transporter = nodemailer.createTransport({
  host: process.env.SMTP_HOST,
  port,
  secure,
  auth: {
    user: process.env.SMTP_USER,
    pass: process.env.SMTP_PASS, 
  },
});

export async function verifySmtp() {
  return transporter.verify();
}

export async function sendResetCodeEmail({ to, code }) {
  const from = process.env.MAIL_FROM || process.env.SMTP_USER;

  await transporter.sendMail({
    from,
    to,
    subject: "Lexi: Reset code",
    html: `
      <div style="font-family:Arial">
        <h3>Lexi — Reset password</h3>
        <p>Код:</p>
        <div style="font-size:26px;font-weight:700;letter-spacing:4px">${code}</div>
        <p style="color:#666">Код 10 минут жарамды</p>
      </div>
    `,
  });
}
