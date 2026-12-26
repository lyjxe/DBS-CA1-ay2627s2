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
      commentList.className = "comment-list";
      commentList.id = `reviewComments${review.id}`;
      article.appendChild(commentList);
      await loadReviewComments(review.id, commentList, review.memberId);

      if (String(review.memberId) !== localStorage.getItem("memberId")) {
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
            await loadReviewComments(review.id, commentList, review.memberId);
          } catch (err) {
            showError(err.message);
          } finally {
            button.disabled = false;
          }
        });
        article.appendChild(form);
      } else {
        article.appendChild(document.createTextNode("As the review author, reply to another member's comment."));
      }
      section.appendChild(article);
    }
  } catch (err) {
    section.replaceChildren(document.createTextNode(err.message));
  }
}

async function loadReviewComments(reviewId, list, reviewAuthorId) {
  await loadCommentTree(reviewId, list, reviewAuthorId);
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
  grid.replaceChildren();

  if (products.length === 0) {
    const emptyState = document.createElement("div");
    emptyState.className = "no-results";
    const icon = document.createElement("div");
    icon.className = "no-results-icon";
    icon.textContent = "🔍";
    const title = document.createElement("h3");
    title.textContent = "No products found";
    const guidance = document.createElement("p");
    guidance.textContent = "Try adjusting your search or filter.";
    emptyState.append(icon, title, guidance);
    grid.appendChild(emptyState);
    return;
  }

  products.forEach((p) => {
    const stockClass = p.stockQuantity === 0 ? "out" : p.stockQuantity < 20 ? "low" : "";
    const stockLabel = p.stockQuantity === 0 ? "Out of Stock" : `${p.stockQuantity} in stock`;
    const card = document.createElement("div");
    card.className = "product-card";

    const imageWrapper = document.createElement("div");
    imageWrapper.className = "product-image-wrapper";
    const imagePlaceholder = document.createElement("div");
    imagePlaceholder.className = "product-image-placeholder";
    imagePlaceholder.textContent = "🍶";
    const typeBadge = document.createElement("span");
    typeBadge.className = "product-type-badge";
    typeBadge.textContent = p.productType || "Bottle";
    imageWrapper.append(imagePlaceholder, typeBadge);

    const body = document.createElement("div");
    body.className = "product-body";
    const name = document.createElement("div");
    name.className = "product-name";
    name.textContent = p.name;
    const description = document.createElement("div");
    description.className = "product-description";
    description.textContent = p.description || "No description available.";
    const country = document.createElement("div");
    country.className = "product-country";
    country.textContent = `🌏 Made in ${p.country || "N/A"}`;

    const meta = document.createElement("div");
    meta.className = "product-meta";
    const price = document.createElement("span");
    price.className = "product-price";
    price.textContent = `S$${parseFloat(p.unitPrice).toFixed(2)}`;
    const stock = document.createElement("span");
    stock.className = `product-stock ${stockClass}`.trim();
    stock.textContent = stockLabel;
    meta.append(price, stock);

    const writeReview = document.createElement("button");
    writeReview.type = "button";
    writeReview.className = "btn-review";
    writeReview.textContent = "✍️ Write a Review";
    writeReview.addEventListener("click", () => goToReview(p.id, p.name));
    const showReviews = document.createElement("button");
    showReviews.type = "button";
    showReviews.className = "btn-review";
    showReviews.textContent = "Reviews & Comments";
    showReviews.addEventListener("click", () => toggleProductReviews(p.id));
    const reviews = document.createElement("section");
    reviews.className = "product-reviews";
    reviews.id = `productReviews${p.id}`;
    reviews.hidden = true;

    body.append(name, description, country, meta, writeReview, showReviews, reviews);
    card.append(imageWrapper, body);
    grid.appendChild(card);
  });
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
  localStorage.setItem("selectedProductName", productName);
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
