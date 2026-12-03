const { query } = require("../config/database");

const createReview = async (memberId, productId, rating, reviewText) => {
  const result = await query(
    `INSERT INTO public.review (member_id, product_id, rating, review_text)
     VALUES ($1, $2, $3, $4)
     RETURNING *`,
    [memberId, productId, rating, reviewText]
  );

  return result.rows[0];
};

const getReviews = async (productId) => {
  const result = await query(
    `SELECT r.id, r.rating, r.review_text, r.updated_at,
            r.member_id, r.product_id,
            m.username AS member_username
     FROM public.review r
     JOIN public.member m ON r.member_id = m.id
     WHERE r.product_id = $1
     ORDER BY r.updated_at DESC`,
    [productId]
  );

  return result.rows;
};

const updateReview = async (id, memberId, rating, reviewText) => {
  const result = await query(
    `UPDATE public.review
     SET rating = $1,
         review_text = $2,
         updated_at = CURRENT_TIMESTAMP
     WHERE id = $3 AND member_id = $4
     RETURNING *`,
    [rating, reviewText, id, memberId]
  );

  return result.rows[0];
};

const deleteReview = async (id, memberId) => {
  const result = await query(
    `DELETE FROM public.review
     WHERE id = $1 AND member_id = $2
     RETURNING *`,
    [id, memberId]
  );

  return result.rows[0];
};

module.exports = {
  createReview,
  getReviews,
  updateReview,
  deleteReview,
};
