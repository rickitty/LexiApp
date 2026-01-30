import jwt from "jsonwebtoken";

export function authenticateToken(req, res, next) {
  try {
    const auth = req.headers.authorization || "";
    const token = auth.startsWith("Bearer ") ? auth.slice(7) : null;

    if (!token) {
      return res.status(401).json({ ok: false, message: "No token" });
    }

    const payload = jwt.verify(token, process.env.JWT_SECRET || "dev");
    req.user = payload; // { sub, email, username }
    next();
  } catch (e) {
    return res.status(401).json({ ok: false, message: "Invalid token" });
  }
}
