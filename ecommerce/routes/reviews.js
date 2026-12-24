const express = require("express");
const router = express.Router();
const reviewController = require("../controllers/reviewController");
const { verifyToken } = require("../middleware/auth");

router.use(verifyToken);
router.post("/create", reviewController.createReview);
router.get("/retrieve/all", reviewController.getMyReviews);
router.put("/update/:id", reviewController.updateReview);
router.delete("/delete/:id", reviewController.deleteReview);

module.exports = router;
