const { query } = require("../config/database");

const getSalesSummaryRows = async ({ startDate, endDate, category, gender, ageGroup, status, groupBy, sortBy, sortDirection }) => {
  const result = await query(
    `SELECT *
     FROM public.get_sale_order_summary(
       $1::DATE, $2::DATE, $3::CHARACTER VARYING, $4::CHARACTER,
       $5::CHARACTER VARYING, $6::CHARACTER VARYING, $7::CHARACTER VARYING,
       $8::CHARACTER VARYING, $9::CHARACTER VARYING
     )`,
    [startDate, endDate, category, gender, ageGroup, status, groupBy, sortBy, sortDirection]
  );
  return result.rows;
};

module.exports = { getSalesSummaryRows };
