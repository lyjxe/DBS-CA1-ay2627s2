let allProducts = [];

document.addEventListener("DOMContentLoaded", () => {
  const username = localStorage.getItem("username") || "User";
  document.getElementById("navUsername").textContent = username;

  const token = localStorage.getItem("token");
  if (!token) {
    window.location.href = "/auth/login";
    return;
  }
  loadProducts();
});

const authenticatedRequest = async (url, options = {}) => {
  const token = localStorage.getItem("token");
  if (!token) {
    window.location.href = "/auth/login";
    throw new Error("Please sign in to continue.");
  }
  const response = await fetch(url, {
    ...options,
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
      ...(options.headers || {}),
    },
  });
  const data = await response.json().catch(() => ({}));
  if (!response.ok || !data.success) {
    throw new Error(data.message || "The request could not be completed.");
  }
  return data;
};

function toggleProductReviews(productId) {
  const section = document.getElementById(`productReviews${productId}`);
  if (!section) return;
  if (!section.hidden) {
    section.hidden = true;
    return;
  }
  section.hidden = false;
  if (section.dataset.loaded === "true") return;
  loadProductReviews(productId, section);
}

async function loadProductReviews(productId, section) {
  section.replaceChildren(document.createTextNode("Loading reviews…"));
  try {
    const data = await authenticatedRequest(`/api/product/retrieve/${productId}`);
    section.replaceChildren();
    section.dataset.loaded = "true";
    if (data.reviews.length === 0) {
      section.appendChild(document.createTextNode("No reviews yet. Be the first to write one."));
      return;
    }
    for (const review of data.reviews) {
      const article = document.createElement("article");
      article.className = "product-review";
      const title = document.createElement("strong");
      title.textContent = `${review.rating} / 5 stars · ${review.memberUsername}`;
      const text = document.createElement("p");
      text.textContent = review.reviewText;
      article.append(title, text);

      const commentList = document.createElement("ul");
      commentList.id = `reviewComments${review.id}`;
      article.appendChild(commentList);
      await loadReviewComments(review.id, commentList);

      const form = document.createElement("form");
      const input = document.createElement("textarea");
      input.id = `commentInput${review.id}`;
      input.required = true;
      input.maxLength = 2000;
      input.placeholder = "Add a comment";
      const button = document.createElement("button");
      button.type = "submit";
      button.textContent = "Comment";
      form.append(input, button);
      form.addEventListener("submit", async (event) => {
        event.preventDefault();
        button.disabled = true;
        try {
          await authenticatedRequest("/api/comment/create", {
            method: "POST",
            body: JSON.stringify({ reviewId: review.id, commentText: input.value }),
          });
          input.value = "";
          await loadReviewComments(review.id, commentList);
        } catch (err) {
          showError(err.message);
        } finally {
          button.disabled = false;
        }
      });
      article.appendChild(form);
      section.appendChild(article);
    }
  } catch (err) {
    section.replaceChildren(document.createTextNode(err.message));
  }
}

async function loadReviewComments(reviewId, list) {
  const data = await authenticatedRequest(`/api/comment/review/${reviewId}`);
  list.replaceChildren();
  if (data.comments.length === 0) {
    const empty = document.createElement("li");
    empty.textContent = "No comments yet.";
    list.appendChild(empty);
    return;
  }
  data.comments.forEach((comment) => {
    const item = document.createElement("li");
    item.appendChild(document.createTextNode(`Member ${comment.memberId}: ${comment.commentText} `));
    if (String(comment.memberId) === localStorage.getItem("memberId")) {
      const button = document.createElement("button");
      button.type = "button";
      button.textContent = "Delete";
      button.addEventListener("click", async () => {
        try {
          await authenticatedRequest(`/api/comment/delete/${comment.id}`, { method: "DELETE" });
          await loadReviewComments(reviewId, list);
        } catch (err) {
          showError(err.message);
        }
      });
      item.appendChild(button);
    }
    list.appendChild(item);
  });
}

async function loadProducts() {
  const token = localStorage.getItem("token");
  try {
    const res = await fetch("/api/product/retrieve/all", {
      headers: { Authorization: `Bearer ${token}` },
    });
    const data = await res.json();
    if (data.success) {
      allProducts = data.products;
      renderProducts(allProducts);
    } else {
      showError(data.message);
    }
  } catch (err) {
    showError("Failed to load products. Please try again.");
  }
}

function renderProducts(products) {
  const grid = document.getElementById("productGrid");
  const countEl = document.getElementById("productCount");

  countEl.textContent = `Showing ${products.length} product${products.length !== 1 ? "s" : ""}`;

  if (products.length === 0) {
    grid.innerHTML = `
      <div class="no-results">
        <div class="no-results-icon">🔍</div>
        <h3>No products found</h3>
        <p>Try adjusting your search or filter.</p>
      </div>`;
    return;
  }

  grid.innerHTML = products.map((p) => {
    const stockClass = p.stockQuantity === 0 ? "out" : p.stockQuantity < 20 ? "low" : "";
    const stockLabel = p.stockQuantity === 0 ? "Out of Stock" : `${p.stockQuantity} in stock`;
    return `
      <div class="product-card">
        <div class="product-image-wrapper">
          <div class="product-image-placeholder">🍶</div>
          <span class="product-type-badge">${p.productType || "Bottle"}</span>
        </div>
        <div class="product-body">
          <div class="product-name">${p.name}</div>
          <div class="product-description">${p.description || "No description available."}</div>
          <div class="product-country">🌏 Made in ${p.country || "N/A"}</div>
          <div class="product-meta">
            <span class="product-price">S$${parseFloat(p.unitPrice).toFixed(2)}</span>
            <span class="product-stock ${stockClass}">${stockLabel}</span>
          </div>
          <button class="btn-review" onclick="goToReview(${p.id}, '${encodeURIComponent(p.name)}')">
            ✍️ Write a Review
          </button>
          <button class="btn-review" type="button" onclick="toggleProductReviews(${p.id})">Reviews &amp; Comments</button>
          <section class="product-reviews" id="productReviews${p.id}" hidden></section>
        </div>
      </div>`;
  }).join("");
}

function filterProducts() {
  const search = document.getElementById("searchInput").value.toLowerCase();
  const category = document.getElementById("categoryFilter").value;
  const sort = document.getElementById("sortFilter").value;

  let filtered = allProducts.filter((p) => {
    const matchSearch =
      p.name.toLowerCase().includes(search) ||
      (p.description && p.description.toLowerCase().includes(search));
    const matchCategory = !category || p.productType === category;
    return matchSearch && matchCategory;
  });

  if (sort === "price-asc") filtered.sort((a, b) => a.unitPrice - b.unitPrice);
  else if (sort === "price-desc") filtered.sort((a, b) => b.unitPrice - a.unitPrice);
  else if (sort === "name-asc") filtered.sort((a, b) => a.name.localeCompare(b.name));

  renderProducts(filtered);
}

function goToReview(productId, productName) {
  localStorage.setItem("selectedProductId", productId);
  localStorage.setItem("selectedProductName", decodeURIComponent(productName));
  window.location.href = "/review/create";
}

function logout() {
  localStorage.clear();
  window.location.href = "/auth/login";
}

function showError(msg) {
  const el = document.getElementById("message");
  el.textContent = msg;
  el.className = "message error";
}
