const { onRequest } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const sgMail = require("@sendgrid/mail");
const cors = require("cors")({ origin: true });

const SENDGRID_KEY = defineSecret("SENDGRID_KEY");

exports.enviarChecklistPorCorreo = onRequest(
  { region: "us-central1", secrets: [SENDGRID_KEY] },
  async (req, res) => {
    // 🔥 CORS HANDLER
    cors(req, res, async () => {
      try {
        // Aceptar solo POST
        if (req.method !== "POST") {
          return res.status(405).json({ ok: false, error: "METHOD_NOT_ALLOWED" });
        }

        const { metadata, pdfBase64 } = req.body || {};

        if (!metadata || !pdfBase64) {
          return res.status(400).json({ ok: false, error: "BAD_REQUEST" });
        }

        const meta =
          typeof metadata === "string" ? JSON.parse(metadata) : metadata;

        const operadorEmail = meta.operadorEmail;
        const operadorNombre = meta.operadorNombre;
        const supervisorNombre = meta.supervisorNombre;
        const patente = meta.patente;

        if (!operadorEmail) {
          return res.status(400).json({ ok: false, error: "NO_EMAIL" });
        }

        sgMail.setApiKey(SENDGRID_KEY.value());

        const msg = {
          to: operadorEmail,
          from: "hecturnicolas@gmail.com", // ideal sender verificado
          subject: `Checklist aprobado – ${patente}`,
          html: `
            <p>Hola <b>${operadorNombre}</b>,</p>
            <p>Tu checklist fue revisado y aprobado por <b>${supervisorNombre}</b>.</p>
            <p>Adjuntamos el PDF final.</p>
          `,
          attachments: [
            {
              content: pdfBase64,
              filename: `checklist_${patente}.pdf`,
              type: "application/pdf",
              disposition: "attachment",
            },
          ],
        };

        await sgMail.send(msg);

        return res.status(200).json({ ok: true });
      } catch (e) {
        console.error("ERROR enviarChecklistPorCorreo:", e);
        return res.status(500).json({ ok: false, error: e.toString() });
      }
    });
  }
);
