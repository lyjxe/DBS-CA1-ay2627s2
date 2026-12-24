const salesSummaryModel = require("../models/salesSummaryModel");

const GROUP_BY = new Set(["product", "product_type", "member", "gender", "age_group"]);
const SORT_BY = new Set([
  "total_spending",
  "order_count",
  "quantity_sold",
  "average_order_value",
  "latest_order_date",
]);
const AGE_GROUPS = new Set(["under_18", "18_24", "25_34", "35_44", "45_plus"]);
const ORDER_STATUSES = new Set(["COMPLETED", "PACKING", "CANCELLED"]);

const parseDateFilter = (value) => {
  if (value == null || value === "") return { value: null };
  if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    return { error: "Dates must use YYYY-MM-DD format." };
  }
  const parsed = new Date(`${value}T00:00:00.000Z`);
  if (Number.isNaN(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== value) {
    return { error: "Enter a valid date." };
  }
  return { value };
};

const getSalesSummary = async (req, res) => {
  const start = parseDateFilter(req.query.startDate);
  const end = parseDateFilter(req.query.endDate);
  if (start.error || end.error) {
    return res.status(400).json({ success: false, message: start.error || end.error });
  }
  if (start.value && end.value && start.value > end.value) {
    return res.status(400).json({ success: false, message: "Start date must be on or before end date." });
  }

  const gender = typeof req.query.gender === "string" && req.query.gender ? req.query.gender : null;
  const ageGroup = typeof req.query.ageGroup === "string" && req.query.ageGroup ? req.query.ageGroup : null;
  const status = typeof req.query.status === "string" && req.query.status ? req.query.status : null;
  const category = typeof req.query.category === "string" && req.query.category ? req.query.category : null;
  const groupBy = typeof req.query.groupBy === "string" ? req.query.groupBy : "product_type";
  const sortBy = typeof req.query.sortBy === "string" ? req.query.sortBy : "total_spending";
  const sortDirection = typeof req.query.sortDirection === "string"
    ? req.query.sortDirection.toUpperCase()
    : "DESC";

  if (gender && !["M", "F"].includes(gender)) {
    return res.status(400).json({ success: false, message: "Gender filter must be M or F." });
  }
  if (ageGroup && !AGE_GROUPS.has(ageGroup)) {
    return res.status(400).json({ success: false, message: "Choose a valid age group." });
  }
  if (status && !ORDER_STATUSES.has(status)) {
    return res.status(400).json({ success: false, message: "Choose a valid order status." });
  }
  if (!GROUP_BY.has(groupBy) || !SORT_BY.has(sortBy) || !["ASC", "DESC"].includes(sortDirection)) {
    return res.status(400).json({ success: false, message: "Choose valid grouping and sorting options." });
  }

  try {
    const rows = await salesSummaryModel.getSalesSummaryRows({
      startDate: start.value,
      endDate: end.value,
      category,
      gender,
      ageGroup,
      status,
      groupBy,
      sortBy,
      sortDirection,
    });
    const firstRow = rows[0];
    return res.json({
      success: true,
      rows,
      summary: {
        totalOrders: firstRow?.overallOrderCount ?? 0,
        totalRevenue: firstRow?.overallTotalSpending ?? 0,
        totalCustomers: firstRow?.overallMemberCount ?? 0,
        averageOrderValue: firstRow?.overallAverageOrderValue ?? 0,
      },
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({ success: false, message: "Could not load the sales summary." });
  }
};

module.exports = { getSalesSummary };
