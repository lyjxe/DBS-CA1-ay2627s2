const { query } = require("../config/database");

const createComment = async (reviewId, memberId, parentCommentId, commentText) => {
  const result = await query(
    "SELECT * FROM public.create_comment($1, $2, $3, $4)",
    [reviewId, memberId, parentCommentId, commentText]
  );

  return result.rows[0] ?? null;
};

const getComments = async (reviewId) => {
  const result = await query(
    "SELECT * FROM public.get_comments($1)",
    [reviewId]
  );

  return result.rows;
};

const deleteComment = async (commentId, memberId) => {
  const result = await query(
    "SELECT * FROM public.delete_comment($1, $2)",
    [commentId, memberId]
  );

  return result.rows[0] ?? null;
};

module.exports = {
  createComment,
  getComments,
  deleteComment,
};
