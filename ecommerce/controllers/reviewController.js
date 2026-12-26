const reviewModel = require("../models/reviewModel");

const parsePositiveId = (value) => {
  const id = Number(value);
  return Number.isInteger(id) && id > 0 ? id : null;
};

const validateReview = (rating, reviewText) => {
  const parsedRating = Number(rating);
  if (!Number.isInteger(parsedRating) || parsedRating < 1 || parsedRating > 5) {
    return { error: "Rating must be a whole number from 1 to 5." };
  }
  if (typeof reviewText !== "string" || !reviewText.trim()) {
    return { error: "Review text is required." };
  }
  return { rating: parsedRating, reviewText: reviewText.trim() };
};

const createReview = async (req, res) => {
  const productId = parsePositiveId(req.body.productId);
  const review = validateReview(req.body.rating, req.body.reviewText);
  if (!productId) {
    return res.status(400).json({ success: false, message: "A valid product ID is required." });
  }
  if (review.error) {
    return res.status(400).json({ success: false, message: review.error });
  }

  try {
    const created = await reviewModel.createReview(
      req.user.id,
      productId,
      review.rating,
      review.reviewText
    );
    if (!created) {
      return res.status(400).json({
        success: false,
        message: "You can review a product only after you have a completed order for it.",
      });
    }
    return res.status(201).json({ success: true, review: created });
  } catch (err) {
    console.error(err);
    if (err.code === "23503") {
      return res.status(404).json({ success: false, message: "Member or product not found." });
    }
    return res.status(500).json({ success: false, message: "Could not create review." });
  }
};

const getMyReviews = async (req, res) => {
  try {
    const reviews = await reviewModel.getReviews(req.user.id);
    return res.json({ success: true, reviews });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ success: false, message: "Could not retrieve reviews." });
  }
};

const updateReview = async (req, res) => {
  const reviewId = parsePositiveId(req.params.id);
  const review = validateReview(req.body.rating, req.body.reviewText);
  if (!reviewId) {
    return res.status(400).json({ success: false, message: "A valid review ID is required." });
  }
  if (review.error) {
    return res.status(400).json({ success: false, message: review.error });
  }

  try {
    const updated = await reviewModel.updateReview(
      reviewId,
      req.user.id,
      review.rating,
      review.reviewText
    );
    if (!updated) {
      return res.status(404).json({ success: false, message: "Review not found." });
    }
    return res.json({ success: true, review: updated });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ success: false, message: "Could not update review." });
  }
};

const deleteReview = async (req, res) => {
  const reviewId = parsePositiveId(req.params.id);
  if (!reviewId) {
    return res.status(400).json({ success: false, message: "A valid review ID is required." });
  }

  try {
    const deleted = await reviewModel.deleteReview(reviewId, req.user.id);
    if (!deleted) {
      return res.status(404).json({ success: false, message: "Review not found." });
    }
    return res.json({ success: true, message: "Review and its comments deleted." });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ success: false, message: "Could not delete review." });
  }
};

module.exports = { createReview, getMyReviews, updateReview, deleteReview };
