const { query } = require("../config/database");

const createReview = async (memberId, productId, rating, reviewText) => {
  const result = await query(
    "SELECT * FROM public.create_review($1, $2, $3, $4)",
    [memberId, productId, rating, reviewText]
  );

  return result.rows[0] ?? null;
};

const getReviews = async (memberId) => {
  const result = await query(
    "SELECT * FROM public.get_reviews($1)",
    [memberId]
  );

  return result.rows;
};

const updateReview = async (id, memberId, rating, reviewText) => {
  const result = await query(
    "SELECT * FROM public.update_review($1, $2, $3, $4)",
    [id, memberId, rating, reviewText]
  );

  return result.rows[0] ?? null;
};

const deleteReview = async (id, memberId) => {
  const result = await query(
    "SELECT * FROM public.delete_review($1, $2)",
    [id, memberId]
  );

  return result.rows[0] ?? null;
};

module.exports = {
  createReview,
  getReviews,
  updateReview,
  deleteReview,
};
