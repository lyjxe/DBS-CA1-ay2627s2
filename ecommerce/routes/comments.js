const express = require("express");
const router = express.Router();
const commentController = require("../controllers/commentController");
const { verifyToken } = require("../middleware/auth");

router.use(verifyToken);
router.post("/create", commentController.createComment);
router.get("/review/:reviewId", commentController.getComments);
router.delete("/delete/:id", commentController.deleteComment);

module.exports = router;
