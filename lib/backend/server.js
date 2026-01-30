import express from "express";
import mongoose from "mongoose";
import cors from "cors";
import dotenv from "dotenv";
import bcrypt from "bcrypt";
import jwt from "jsonwebtoken";
import multer from "multer";
import mammoth from "mammoth";
import { load } from "cheerio";
import "dotenv/config";
import User from "./models/User.js";
import ReadingItem from "./models/ReadingItem.js";
import { authenticateToken } from "./middleware/auth.js";
import { sendResetCodeEmail, verifySmtp } from "./mailer.js";

dotenv.config();

const router = express.Router();

function gen4() {
  return Math.floor(1000 + Math.random() * 9000).toString();
}

import { PDFParse } from "pdf-parse";



dotenv.config();

function parseSaveQuery(req, user) {
  if (req.query.save === "1") return true;
  if (req.query.save === "0") return false;
  return user?.settings?.autoSave ?? true;
}

function makeTitleFromText(text) {
  const t = (text || "").trim();
  if (!t) return "Untitled";
  return t.length > 24 ? t.slice(0, 24) + "..." : t;
}

function isValidHttpUrl(u) {
  try {
    const url = new URL(u);
    return url.protocol === "http:" || url.protocol === "https:";
  } catch (_) {
    return false;
  }
}

function normalizeWebUrl(raw) {
  let u = (raw || "").trim();
  if (!u) return null;

  if (!/^https?:\/\//i.test(u)) u = "https://" + u;

  if (!isValidHttpUrl(u)) return null;

  const url = new URL(u);

  if (url.hostname.includes("archiveofourown.org") && url.pathname.startsWith("/works/")) {
    url.searchParams.set("view_adult", "true");
  }

  return url.toString();
}

async function fetchHtml(url, { tries = 2, timeoutMs = 15000 } = {}) {
  let lastErr;

  for (let i = 0; i < tries; i++) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), timeoutMs);

    try {
      const headers = {
        "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) LexiApp",
        "Accept": "text/html,application/xhtml+xml",
        "Accept-Language": "en-US,en;q=0.9,ru;q=0.8",
      };

      try {
        const host = new URL(url).hostname;
        if (host.includes("archiveofourown.org")) {
          headers["Cookie"] = "view_adult=true";
        }
      } catch (_) { }

      const resp = await fetch(url, {
        signal: controller.signal,
        redirect: "follow",
        headers,
      });

      const html = await resp.text();
      return { resp, html };
    } catch (e) {
      lastErr = e;
      await new Promise((r) => setTimeout(r, 600));
    } finally {
      clearTimeout(timer);
    }
  }

  throw lastErr;
}

function extractReadableText(html) {
  const $ = load(html);

  $("script,style,noscript,svg,iframe").remove();

  const title =
    ($("meta[property='og:title']").attr("content") ||
      $("title").text() ||
      "").trim();

  const candidates = [
    $("#workskin"),
    $("article"),
    $("main"),
    $("body"),
  ];

  let best = "";
  for (const el of candidates) {
    const t = (el.text() || "").replace(/\s+/g, " ").trim();
    if (t.length > best.length) best = t;
  }

  return {
    title: title || makeTitleFromText(best),
    text: best,
  };
}
const app = express();
app.use(cors());
app.use(express.json());

const {
  MONGO_URI = "mongodb://localhost:27017/",
  PORT = "3000",
  JWT_SECRET = "dev",
} = process.env;

mongoose
  .connect(MONGO_URI, { dbName: "career_compas" })
  .then(() => console.log("MongoDB тіркелді"))
  .catch((e) => console.error("MongoDB қате:", e.message));

function normalizeEmail(v) {
  return (v || "").trim().toLowerCase();
}


app.post("/api/auth/register", async (req, res) => {
  try {
    const { email, username, password } = req.body;

    if (!email || !username || !password) {
      return res
        .status(400)
        .json({ ok: false, message: "Жолдарды толтырылмаған" });
    }

    const exists = await User.findOne({ email: normalizeEmail(email) });
    if (exists) {
      return res
        .status(409)
        .json({ ok: false, message: "Бұл пошта қолданылған" });
    }

    const hash = await bcrypt.hash(password, 10);
    const user = await User.create({
      email: normalizeEmail(email),
      username: username.trim(),
      password: hash,
    });

    return res.status(201).json({
      ok: true,
      user: { id: user._id, email: user.email, username: user.username },
    });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, message: "Сервермен қате" });
  }
});

app.post("/api/auth/login", async (req, res) => {
  try {
    const { emailOrUsername, password } = req.body;

    if (!emailOrUsername || !password) {
      return res
        .status(400)
        .json({ ok: false, message: "Жолдар толтырылмаған" });
    }

    const key = (emailOrUsername || "").trim();
    const user = await User.findOne({
      $or: [
        { email: normalizeEmail(key) },
        { username: key },
      ],
    });

    if (!user) {
      return res.status(401).json({ ok: false, message: "Қолданушы табылмады" });
    }

    const match = await bcrypt.compare(password, user.password);
    if (!match) {
      return res.status(401).json({ ok: false, message: "Қате деректер" });
    }

    const token = jwt.sign(
      { sub: user._id, email: user.email, username: user.username },
      JWT_SECRET,
      { expiresIn: "7d" }
    );

    return res.json({
      ok: true,
      token,
      user: { id: user._id, email: user.email, username: user.username },
    });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, message: "Сервермен қате" });
  }
});

app.post("/api/auth/forgot", async (req, res) => {
  try {
    const email = normalizeEmail(req.body.email);
    if (!email) return res.status(400).json({ ok: false, message: "Email қате" });

    const user = await User.findOne({ email });
    if (!user) {
      return res.json({
        ok: true,
        message: "Егер тіркелген болсаңыз поштаңызға код келеді",
      });
    }

    const code = (1000 + Math.floor(Math.random() * 9000)).toString();
    const ttlMin = 10;

    user.resetCode = code;
    user.resetExpires = new Date(Date.now() + ttlMin * 60 * 1000);
    await user.save();

    try {
      await sendResetCodeEmail({ to: email, code });
    } catch (mailErr) {
      console.error("MAIL ERROR:", mailErr);
      return res.status(500).json({ ok: false, message: "Пошта жіберілмеді. Кейінірек қайталаңыз." });
    }

    return res.json({
      ok: true,
      message: "Код поштаға жіберілді",
      devCode: process.env.NODE_ENV === "production" ? undefined : code,
    });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ ok: false, message: "Сервермен қате" });
  }
});


app.post("/api/reading/web", authenticateToken, async (req, res) => {
  try {
    const userId = req.user.sub;

    const user = await User.findById(userId).lean();
    if (!user) return res.status(401).json({ ok: false, message: "Unauthorized" });

    const url = normalizeWebUrl(req.body.url);
    if (!url) return res.status(400).json({ ok: false, message: "URL қате" });

    let resp, html;
    try {
      ({ resp, html } = await fetchHtml(url, { tries: 2, timeoutMs: 15000 }));
    } catch (e) {
      return res.status(502).json({ ok: false, message: "Сайт ашылмады (timeout/network)" });
    }

    if (!resp.ok) {
      const status = resp.status;
      const msg =
        status === 403 ? "403: Сайт қорғайды (bot protection)" :
          status === 429 ? "429: Көп сұраныс. 10-20 сек күтіңіз" :
            `HTTP ${status}`;
      return res.status(status).json({ ok: false, message: msg });
    }

    const { title, text } = extractReadableText(html);

    if (!text || text.trim().length === 0) {
      return res.status(400).json({ ok: false, message: "Мәтін табылмады" });
    }

    const shouldSave = parseSaveQuery(req, user);

    if (!shouldSave) {
      return res.status(200).json({ ok: true, saved: false, title, text });
    }

    const doc = await ReadingItem.create({
      type: "web",
      title,
      text,
      userId,
      username: req.user.username,
    });

    return res.status(201).json({ ok: true, saved: true, id: doc._id, title, text });
  } catch (e) {
    console.error("WEB ERROR:", e); // ✅ чтобы видеть точную причину 500
    return res.status(500).json({ ok: false, message: "Web parse error" });
  }
});


app.post("/api/auth/verify", async (req, res) => {
  try {
    const email = normalizeEmail(req.body.email);
    const code = (req.body.code || "").trim();

    if (!email || !code) {
      return res
        .status(400)
        .json({ ok: false, message: "Жолдар толтырылмаған" });
    }

    const user = await User.findOne({ email });
    if (!user || !user.resetCode || !user.resetExpires) {
      return res.status(400).json({ ok: false, message: "Код жарамсыз" });
    }

    const now = Date.now();
    if (
      user.resetCode !== code ||
      now > new Date(user.resetExpires).getTime()
    ) {
      return res
        .status(400)
        .json({ ok: false, message: "Қате немесе мерзімі өтіп кеткен код" });
    }

    return res.json({ ok: true });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ ok: false, message: "Сервермен қате" });
  }
});

app.post("/api/auth/reset", async (req, res) => {
  try {
    const email = normalizeEmail(req.body.email);
    const code = (req.body.code || "").trim();
    const newPassword = req.body.newPassword || "";

    if (!email || !code || !newPassword) {
      return res
        .status(400)
        .json({ ok: false, message: "Жолдар толтырылмаған" });
    }
    if (newPassword.length < 8) {
      return res
        .status(400)
        .json({ ok: false, message: "Құпия сөз 8 таңбадан кем" });
    }

    const user = await User.findOne({ email });
    if (
      !user ||
      user.resetCode !== code ||
      Date.now() > new Date(user.resetExpires).getTime()
    ) {
      return res.status(400).json({ ok: false, message: "Код жарамсыз" });
    }

    const hash = await bcrypt.hash(newPassword, 10);
    user.password = hash;
    user.resetCode = null;
    user.resetExpires = null;
    await user.save();

    return res.json({ ok: true, message: "Құпия сөз жаңартылды" });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ ok: false, message: "Сервермен қате" });
  }
});


const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 15 * 1024 * 1024 },
});


app.post("/api/reading/text", authenticateToken, async (req, res) => {
  try {
    const userId = req.user.sub;

    const user = await User.findById(userId).lean();
    if (!user) return res.status(401).json({ ok: false, message: "Unauthorized" });

    const text = (req.body.text || "").trim();
    if (!text) return res.status(400).json({ ok: false, message: "Мәтін еңгізілмеген" });

    const title = req.body.title?.toString().trim() || makeTitleFromText(text);
    const shouldSave = parseSaveQuery(req, user);

    if (!shouldSave) {
      return res.status(200).json({ ok: true, saved: false, title, text });
    }

    const doc = await ReadingItem.create({
      type: "text",
      title,
      text,
      userId,
      username: req.user.username,
    });

    return res.status(201).json({ ok: true, saved: true, id: doc._id, title });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, message: "Ошибка сохранения" });
  }
});


app.get("/api/reading/recent", authenticateToken, async (req, res) => {
  try {
    const items = await ReadingItem.find({ userId: req.user.sub })
      .sort({ createdAt: -1 })
      .limit(50)
      .lean();

    return res.json({ ok: true, items });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, message: "Ошибка при получении" });
  }
});
app.put("/api/me/settings", authenticateToken, async (req, res) => {
  try {
    const userId = req.user.sub;

    const fontSize = req.body.fontSize;
    const theme = req.body.theme;
    const ttsRate = req.body.ttsRate;
    const autoSave = req.body.autoSave;

    const update = {};
    if (["small", "medium", "large"].includes(fontSize)) update["settings.fontSize"] = fontSize;
    if (["light", "dark"].includes(theme)) update["settings.theme"] = theme;
    if (typeof ttsRate === "number" && ttsRate >= 0.6 && ttsRate <= 1.6) update["settings.ttsRate"] = ttsRate;
    if (typeof autoSave === "boolean") update["settings.autoSave"] = autoSave;

    const user = await User.findByIdAndUpdate(
      userId,
      { $set: update },
      { new: true }
    ).lean();

    if (!user) return res.status(404).json({ ok: false, message: "User not found" });

    return res.json({ ok: true, settings: user.settings });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, message: "Server error" });
  }
});
app.get("/api/me", authenticateToken, async (req, res) => {
  try {
    const userId = req.user.sub;

    const user = await User.findById(userId).lean();
    if (!user) return res.status(401).json({ ok: false, message: "Unauthorized" });

    const [texts, files, scans, web] = await Promise.all([
      ReadingItem.countDocuments({ userId, type: "text" }),
      ReadingItem.countDocuments({ userId, type: "file" }),
      ReadingItem.countDocuments({ userId, type: "scan" }),
      ReadingItem.countDocuments({ userId, type: "web" }),
    ]);

    return res.json({
      ok: true,
      user: { id: user._id, email: user.email, username: user.username },
      settings: user.settings ?? { fontSize: "medium", theme: "light", ttsRate: 1.0, autoSave: true },
      stats: { texts, files, scans, web, total: texts + files + scans + web },
    });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, message: "Server error" });
  }
});

app.put("/api/me/profile", authenticateToken, async (req, res) => {
  try {
    const userId = req.user.sub;
    const username = (req.body.username || "").trim();

    if (!username || username.length < 3) {
      return res.status(400).json({ ok: false, message: "Username тым қысқа" });
    }

    const exists = await User.findOne({ username, _id: { $ne: userId } }).lean();
    if (exists) {
      return res.status(409).json({ ok: false, message: "Бұл username бос емес" });
    }

    const user = await User.findByIdAndUpdate(
      userId,
      { $set: { username } },
      { new: true }
    ).lean();

    return res.json({
      ok: true,
      user: { id: user._id, email: user.email, username: user.username },
    });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, message: "Server error" });
  }
});

app.post(
  "/api/reading/upload",
  authenticateToken,
  upload.single("file"),
  async (req, res) => {
    try {
      const userId = req.user.sub;

      const user = await User.findById(userId).lean();
      if (!user) return res.status(401).json({ ok: false, message: "Unauthorized" });

      if (!req.file) {
        return res.status(400).json({ ok: false, message: "Файл таңдалмаған" });
      }

      const { originalname, mimetype, buffer } = req.file;
      const lower = (originalname || "").toLowerCase();

      let extracted = "";

      if (mimetype === "application/pdf" || lower.endsWith(".pdf")) {
        const parser = new PDFParse({ data: buffer });

        try {
          const result = await parser.getText();
          extracted = (result?.text || "").trim();
        } finally {
          await parser.destroy().catch(() => { });
        }
      }


      else if (
        mimetype === "application/vnd.openxmlformats-officedocument.wordprocessingml.document" ||
        lower.endsWith(".docx")
      ) {
        const result = await mammoth.extractRawText({ buffer });
        extracted = (result?.value || "").trim();
      } else {
        return res.status(415).json({ ok: false, message: "Тек PDF немесе DOCX" });
      }

      if (!extracted) {
        return res.status(400).json({ ok: false, message: "Файлдан мәтін табылмады" });
      }

      const title = originalname || "File";
      const shouldSave = parseSaveQuery(req, user);

      if (!shouldSave) {
        return res.status(200).json({
          ok: true,
          saved: false,
          title,
          text: extracted,
        });
      }

      const doc = await ReadingItem.create({
        type: "file",
        title,
        text: extracted,
        filename: originalname,
        mime: mimetype,
        userId,
        username: user.username,
      });

      return res.status(201).json({
        ok: true,
        saved: true,
        id: doc._id,
        title,
        text: extracted,
      });
    } catch (e) {
      console.error("UPLOAD ERROR:", e);
      return res.status(500).json({ ok: false, message: "Файл өңдеу кезінде қате" });
    }
  }
);

app.use((err, req, res, next) => {
  if (err && err.name === "MulterError") {
    const msg = err.code === "LIMIT_FILE_SIZE"
      ? "Файл тым үлкен (max 15MB)"
      : `Upload error: ${err.code}`;
    return res.status(400).json({ ok: false, message: msg });
  }
  if (err) {
    console.error("UNHANDLED ERROR:", err);
    return res.status(500).json({ ok: false, message: "Server error" });
  }
  next();
});



app.post("/api/reading/scan", authenticateToken, async (req, res) => {
  try {
    const userId = req.user.sub;

    const user = await User.findById(userId).lean();
    if (!user) return res.status(401).json({ ok: false, message: "Unauthorized" });

    const text = (req.body.text || "").trim();
    if (!text) return res.status(400).json({ ok: false, message: "Мәтін табылмады" });

    const title = req.body.title?.toString().trim() || "Сканер";
    const shouldSave = parseSaveQuery(req, user);

    if (!shouldSave) {
      return res.status(200).json({ ok: true, saved: false, title, text });
    }

    const doc = await ReadingItem.create({
      type: "scan",
      title,
      text,
      userId,
      username: req.user.username,
    });

    return res.status(201).json({ ok: true, saved: true, id: doc._id, title });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, message: "Ошибка сохранения" });
  }
});

verifySmtp()
  .then(() => console.log("SMTP OK ✅"))
  .catch((e) => console.error("SMTP FAIL ❌", e?.message || e));


app.listen(PORT, () => console.log(`http://localhost:${PORT} портында жүруде`));

