const commentModel = require("../models/commentModel");

const parsePositiveId = (value) => {
  const id = Number(value);
  return Number.isInteger(id) && id > 0 ? id : null;
};

const createComment = async (req, res) => {
  const reviewId = parsePositiveId(req.body.reviewId);
  const parentCommentId = req.body.parentCommentId == null
    ? null
    : parsePositiveId(req.body.parentCommentId);
  const commentText = typeof req.body.commentText === "string"
    ? req.body.commentText.trim()
    : "";

  if (!reviewId) {
    return res.status(400).json({ success: false, message: "A valid review ID is required." });
  }
  if (req.body.parentCommentId != null && !parentCommentId) {
    return res.status(400).json({ success: false, message: "A valid parent comment ID is required." });
  }
  if (!commentText) {
    return res.status(400).json({ success: false, message: "Comment text is required." });
  }

  try {
    const comment = await commentModel.createComment(
      reviewId,
      req.user.id,
      parentCommentId,
      commentText
    );
    if (!comment) {
      return res.status(400).json({
        success: false,
        message: "The comment is not allowed. Review authors may only reply to another member's comment; replies must belong to the same review.",
      });
    }
    return res.status(201).json({ success: true, comment });
  } catch (err) {
    console.error(err);
    if (err.code === "23503") {
      return res.status(404).json({ success: false, message: "Review or parent comment not found." });
    }
    return res.status(500).json({ success: false, message: "Could not create comment." });
  }
};

const getComments = async (req, res) => {
  const reviewId = parsePositiveId(req.params.reviewId);
  if (!reviewId) {
    return res.status(400).json({ success: false, message: "A valid review ID is required." });
  }

  try {
    const comments = await commentModel.getComments(reviewId);
    return res.json({ success: true, comments });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ success: false, message: "Could not retrieve comments." });
  }
};

const deleteComment = async (req, res) => {
  const commentId = parsePositiveId(req.params.id);
  if (!commentId) {
    return res.status(400).json({ success: false, message: "A valid comment ID is required." });
  }

  try {
    const deleted = await commentModel.deleteComment(commentId, req.user.id);
    if (!deleted) {
      return res.status(404).json({ success: false, message: "Comment not found." });
    }
    return res.json({ success: true, message: "Comment deleted." });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ success: false, message: "Could not delete comment." });
  }
};

module.exports = { createComment, getComments, deleteComment };
