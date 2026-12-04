
const express = require("express");
const cors = require("cors");
const { createClient } = require("@supabase/supabase-js");
require("dotenv").config();

const app = express();

app.use(cors());
app.use(express.json());
app.use(express.static("public"));
const supabase = createClient(
  process.env.SUPABASE_URL,
  process.env.SUPABASE_ANON_KEY
);

app.get("/", (req, res) => {
  res.json({
    message: "Welcome to JC TRADES ACADEMY API",
    status: "Running"
  });
});

app.get("/courses", async (req, res) => {
  const { data, error } = await supabase
    .from("courses")
    .select("*");

  if (error) {
    return res.status(500).json({ error: error.message });
  }

  res.json(data);
});

app.get("/lessons/:courseId", async (req, res) => {
  const { data, error } = await supabase
    .from("lessons")
    .select("*")
    .eq("course_id", req.params.courseId)
    .order("lesson_number", { ascending: true });

  if (error) {
    return res.status(500).json({ error: error.message });
  }

  res.json(data);
});

const PORT = process.env.PORT || 3000;

app.listen(PORT, () => {
  console.log(`JC TRADES ACADEMY running on port ${PORT}`);
});
