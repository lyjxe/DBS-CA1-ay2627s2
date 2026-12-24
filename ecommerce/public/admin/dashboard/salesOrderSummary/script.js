let currentSummaryRows = [];
let currentSummary = null;

document.addEventListener("DOMContentLoaded", () => {
  const token = localStorage.getItem("token");
  if (!token || Number(localStorage.getItem("role")) !== 1) {
    window.location.href = "/auth/login";
    return;
  }

  document.getElementById("navUsername").textContent = localStorage.getItem("username") || "Admin";
  const today = new Date();
  document.getElementById("endDate").value = formatDate(today);
  document.getElementById("startDate").value = "";
  clearTable();
});

function formatDate(date) {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

async function loadSummary() {
  const startDate = document.getElementById("startDate").value;
  const endDate = document.getElementById("endDate").value;
  if (startDate && endDate && startDate > endDate) {
    showMessage(document.getElementById("message"), "Start date must be on or before end date.", "error");
    return;
  }

  const params = new URLSearchParams({
    startDate,
    endDate,
    category: document.getElementById("productCategory").value,
    gender: document.getElementById("genderFilter").value,
    ageGroup: document.getElementById("ageGroupFilter").value,
    status: document.getElementById("statusFilter").value,
    groupBy: document.getElementById("groupBy").value,
    sortBy: document.getElementById("sortBy").value,
    sortDirection: document.getElementById("sortDirection").value,
  });
  const button = document.querySelector(".btn-search");
  button.disabled = true;
  button.textContent = "Loading…";
  document.getElementById("message").className = "message hidden";

  try {
    const response = await fetch(`/api/admin/sales-summary?${params.toString()}`, {
      headers: { Authorization: `Bearer ${localStorage.getItem("token")}` },
    });
    const data = await response.json().catch(() => ({}));
    if (!response.ok || !data.success) {
      throw new Error(data.message || "Could not load the sales summary.");
    }
    currentSummaryRows = data.rows;
    currentSummary = data.summary;
    renderTable(currentSummaryRows);
    updateStatCards(currentSummary);
  } catch (error) {
    showMessage(document.getElementById("message"), error.message, "error");
  } finally {
    button.disabled = false;
    button.textContent = "Search";
  }
}

function renderTable(rows) {
  const tbody = document.getElementById("summaryTableBody");
  const count = document.getElementById("resultCount");
  tbody.replaceChildren();
  if (rows.length === 0) {
    count.textContent = "0 groups";
    const tr = document.createElement("tr");
    const td = document.createElement("td");
    td.colSpan = 7;
    td.className = "table-placeholder";
    td.textContent = "No sales match these filters.";
    tr.appendChild(td);
    tbody.appendChild(tr);
    return;
  }

  count.textContent = `${rows.length} group${rows.length === 1 ? "" : "s"}`;
  const currency = new Intl.NumberFormat("en-SG", { style: "currency", currency: "SGD" });
  rows.forEach((row) => {
    const tr = document.createElement("tr");
    const values = [
      row.groupName,
      row.orderCount,
      row.memberCount,
      Number(row.quantitySold).toLocaleString(),
      currency.format(Number(row.totalSpending)),
      currency.format(Number(row.averageOrderValue)),
      new Date(row.latestOrderDate).toLocaleDateString(),
    ];
    values.forEach((value) => {
      const td = document.createElement("td");
      td.textContent = String(value);
      tr.appendChild(td);
    });
    tbody.appendChild(tr);
  });
}

function updateStatCards(summary) {
  const currency = new Intl.NumberFormat("en-SG", { style: "currency", currency: "SGD" });
  document.getElementById("statTotalOrders").textContent = Number(summary.totalOrders).toLocaleString();
  document.getElementById("statTotalRevenue").textContent = currency.format(Number(summary.totalRevenue));
  document.getElementById("statTotalCustomers").textContent = Number(summary.totalCustomers).toLocaleString();
  document.getElementById("statAvgOrder").textContent = currency.format(Number(summary.averageOrderValue));
}

function clearTable() {
  currentSummaryRows = [];
  currentSummary = null;
  document.getElementById("resultCount").textContent = "No data loaded";
  document.getElementById("summaryTableBody").innerHTML = `
    <tr>
      <td colspan="7" class="table-placeholder">
        <div class="placeholder-content">
          <div class="placeholder-icon">📊</div>
          <p>Set the filters and click <strong>Search</strong> to load summarized data.</p>
        </div>
      </td>
    </tr>`;
  ["statTotalOrders", "statTotalRevenue", "statTotalCustomers", "statAvgOrder"]
    .forEach((id) => { document.getElementById(id).textContent = "–"; });
}

function resetFilters() {
  const today = new Date();
  document.getElementById("startDate").value = "";
  document.getElementById("endDate").value = formatDate(today);
  document.getElementById("productCategory").value = "";
  document.getElementById("genderFilter").value = "";
  document.getElementById("ageGroupFilter").value = "";
  document.getElementById("statusFilter").value = "";
  document.getElementById("groupBy").value = "product_type";
  document.getElementById("sortBy").value = "total_spending";
  document.getElementById("sortDirection").value = "DESC";
  clearTable();
  document.getElementById("message").className = "message hidden";
}

function exportCSV() {
  if (!currentSummaryRows.length || !currentSummary) {
    showMessage(document.getElementById("message"), "Load a summary before exporting.", "error");
    return;
  }
  const headers = ["Group dimension", "Group", "Order count", "Customer count", "Quantity sold", "Total spending", "Average order value", "Latest order date"];
  const values = currentSummaryRows.map((row) => [
    row.groupDimension,
    row.groupName,
    row.orderCount,
    row.memberCount,
    row.quantitySold,
    Number(row.totalSpending).toFixed(2),
    Number(row.averageOrderValue).toFixed(2),
    row.latestOrderDate,
  ]);
  const escapeCell = (value) => `"${String(value ?? "").replace(/"/g, '""')}"`;
  const csv = [headers, ...values].map((line) => line.map(escapeCell).join(",")).join("\r\n");
  const url = URL.createObjectURL(new Blob(["\uFEFF", csv], { type: "text/csv;charset=utf-8" }));
  const link = document.createElement("a");
  link.href = url;
  link.download = "sales-order-summary.csv";
  document.body.appendChild(link);
  link.click();
  link.remove();
  URL.revokeObjectURL(url);
}

function showMessage(element, message, type) {
  element.textContent = message;
  element.className = `message ${type}`;
}

function logout() {
  localStorage.clear();
  window.location.href = "/auth/login";
}
