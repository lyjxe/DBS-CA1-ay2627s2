const express = require("express");
const router = express.Router();
const salesSummaryController = require("../controllers/salesSummaryController");
const { verifyToken, verifyAdmin } = require("../middleware/auth");

router.get("/sales-summary", verifyToken, verifyAdmin, salesSummaryController.getSalesSummary);

module.exports = router;
