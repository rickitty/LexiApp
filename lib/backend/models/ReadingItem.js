import mongoose from "mongoose";

const ReadingItemSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, required: true, index: true },
    username: { type: String },
    type: { type: String, enum: ["text", "file", "scan", "web"], required: true },

    title: { type: String, default: "Untitled" },
    text: { type: String, default: "" },

    filename: { type: String },
    mime: { type: String },

    url: { type: String },
  },
  { timestamps: true }
);

export default mongoose.model("ReadingItem", ReadingItemSchema);
