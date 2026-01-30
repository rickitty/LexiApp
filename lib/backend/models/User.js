import mongoose from "mongoose";

const UserSchema = new mongoose.Schema(
  {
    email: { type: String, required: true, unique: true },
    username: { type: String, required: true },
    password: { type: String, required: true },

    resetCode: { type: String, default: null },
    resetExpires: { type: Date, default: null },

    settings: {
      fontSize: { type: String, enum: ["small", "medium", "large"], default: "medium" },
      theme: { type: String, enum: ["light", "dark"], default: "light" },
      ttsRate: { type: Number, default: 1.0 },
      autoSave: { type: Boolean, default: true }, 
    },
  },
  { timestamps: true }
);

export default mongoose.model("User", UserSchema);
